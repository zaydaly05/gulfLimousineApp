import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/features/complimentary/view_models/grant_gift_view_model.dart';

void main() {
  late List<Map<String, dynamic>> granted;
  late GrantGiftViewModel vm;

  setUp(() async {
    final db = FakeFirebaseFirestore();
    await db.collection('cars').doc('c1').set({
      'name': 'S',
      'brand': 'M',
      'price_per_day': 200,
    });
    granted = [];
    vm = GrantGiftViewModel(
      repository: CarRepository(db),
      adminUid: () => 'admin1',
      grant: (fields) async => granted.add(fields),
    );
    await pumpEventQueue();
  });
  tearDown(() => vm.dispose());

  test('a duration chip sets both dates; one day returns the same day', () {
    vm.applyDuration(1);
    expect(vm.pickupDate, isNotNull);
    expect(vm.returnDate, vm.pickupDate);
    expect(vm.days, 1);
  });

  test('records the gift at no charge, valued at the daily rate', () async {
    vm
      ..selectCar('c1')
      ..reason = 'vip'
      ..applyDuration(3);
    expect(vm.problem(), isNull);
    await vm.grantGift(name: ' Ali ', phone: '', email: '', notes: ' n ');
    final g = granted.single;
    expect(g['recipientName'], 'Ali');
    expect(g['notes'], 'n');
    expect(g['reason'], 'vip');
    expect(g['car_id'], 'c1');
    expect(g['days'], 3);
    expect(g['gifted_value'], 600);
    expect(g['amount'], 0);
    expect(g['status'], 'active');
    expect(g['createdBy'], 'admin1');
  });
}
