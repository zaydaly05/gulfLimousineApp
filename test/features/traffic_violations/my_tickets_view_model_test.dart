import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/traffic_violations/view_models/my_tickets_view_model.dart';

void main() {
  test(
    'merges tickets found by account and by email, hiding waived ones',
    () async {
      final db = FakeFirebaseFirestore();
      final t = db.collection('traffic_violations');
      await t.doc('a').set({
        'user_id': 'u1',
        'status': 'pending',
        'createdAt': Timestamp.fromDate(DateTime(2026)),
      });
      await t.doc('b').set({
        'user_email': 'm@x.com',
        'status': 'paid',
        'createdAt': Timestamp.fromDate(DateTime(2027)),
      });
      await t.doc('c').set({
        'user_id': 'u1',
        'user_email': 'm@x.com',
        'status': 'waived',
      });

      final vm = MyTicketsViewModel(
        uid: 'u1',
        byId: t.where('user_id', isEqualTo: 'u1').snapshots(),
        byEmail: t.where('user_email', isEqualTo: 'm@x.com').snapshots(),
      );
      addTearDown(vm.dispose);
      expect(vm.isLoading, isTrue);
      await pumpEventQueue();
      expect(vm.isLoading, isFalse);
      expect(vm.tickets.map((d) => d.id), ['b', 'a']);
    },
  );

  test('signed out shows nothing and is not loading', () {
    final vm = MyTicketsViewModel(uid: null);
    addTearDown(vm.dispose);
    expect(vm.isSignedIn, isFalse);
    expect(vm.isLoading, isFalse);
    expect(vm.tickets, isEmpty);
  });

  test('paying a ticket sends the method once', () async {
    final paid = <String>[];
    final vm = TicketPaymentViewModel(
      'v1',
      pay: ({required violationId, required paymentMethod}) async =>
          paid.add('$violationId $paymentMethod'),
    );
    await Future.wait([vm.pay('cash'), vm.pay('cash')]);
    expect(paid, ['v1 cash']);
  });
}
