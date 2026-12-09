import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/complimentary/view_models/complimentary_rentals_view_model.dart';

void main() {
  final now = DateTime(2027, 6, 15);
  Timestamp at(int y, int m, int d) => Timestamp.fromDate(DateTime(y, m, d));

  late ComplimentaryRentalsViewModel vm;
  setUp(() async {
    final db = FakeFirebaseFirestore();
    final gifts = db.collection('complimentary_rentals');
    await gifts.doc('june').set({
      'recipientName': 'Ali',
      'phone': '010',
      'status': 'active',
      'startDate': at(2027, 6, 1),
      'endDate': at(2027, 6, 10),
      'total_amount': 300,
    });
    await gifts.doc('jan').set({
      'recipientName': 'Ali',
      'phone': '010',
      'status': 'completed',
      'startDate': at(2027, 1, 1),
      'total_amount': 200,
    });
    await gifts.doc('cancelled').set({
      'recipientName': 'Mona',
      'email': 'm@x.com',
      'status': 'cancelled',
      'startDate': at(2027, 6, 2),
      'total_amount': 1000,
    });
    vm = ComplimentaryRentalsViewModel(
      stream: gifts.snapshots(),
      now: () => now,
    );
    await pumpEventQueue();
  });
  tearDown(() => vm.dispose());

  test('groups by person and totals by period, leaving out cancelled', () {
    final s = vm.summary;
    expect(s.people.map((p) => p.name), ['Ali', 'Mona']);
    expect(s.monthTotal, 300);
    expect(s.allTotal, s.yearTotal);
    expect(s.visible.length, 3);
    expect(s.grantCount, 2);
  });

  test('dashboard totals this month and year and lists active gifts', () {
    final d = vm.dashboard;
    expect(d.month, 300);
    expect(d.year, 500);
    expect(d.active.map((g) => g['recipientName']), ['Ali']);
  });

  test('filters by person and period', () {
    vm.selectedPersonKey = 'p:010';
    vm.period = 'month';
    final s = vm.summary;
    expect(s.visible.map((d) => d.id), ['june']);
    expect(s.selectedKey, 'p:010');
  });

  test('an active gift past its end date is overdue', () {
    final june = vm.summary.visible.firstWhere((d) => d.id == 'june');
    expect(vm.isOverdue(june.data()), isTrue);
  });
}
