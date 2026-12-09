import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/traffic_violations/view_models/rental_violations_view_model.dart';

void main() {
  test(
    'lists this rental\'s tickets of its kind and marks them paid',
    () async {
      final db = FakeFirebaseFirestore();
      final t = db.collection('traffic_violations');
      await t.doc('a').set({
        'rentalId': 'r1',
        'sourceType': 'booking',
        'status': 'pending',
        'amount': 100,
        'createdAt': Timestamp.fromDate(DateTime(2026)),
      });
      await t.doc('b').set({
        'rentalId': 'r1',
        'sourceType': 'booking',
        'status': 'paid',
        'amount': 40,
        'createdAt': Timestamp.fromDate(DateTime(2027)),
      });
      await t.doc('gift').set({
        'rentalId': 'r1',
        'sourceType': 'gift',
        'status': 'pending',
        'amount': 999,
      });

      final paid = <String>[];
      final vm = RentalViolationsViewModel(
        sourceType: 'booking',
        stream: t.where('rentalId', isEqualTo: 'r1').snapshots(),
        setStatus: (id, status) async => paid.add('$id:$status'),
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();

      expect(vm.tickets.map((d) => d.id), ['b', 'a']);
      expect(vm.pendingTotal, 100);
      await vm.markPaid('a');
      expect(paid, ['a:paid']);
    },
  );

  group('AddViolationViewModel', () {
    test('needs a positive amount', () {
      final vm = AddViolationViewModel(
        sourceType: 'booking',
        rentalId: 'r1',
        rental: const {},
      );
      addTearDown(vm.dispose);
      expect(vm.amountProblem('abc'), isNotNull);
      expect(vm.amountProblem('0'), isNotNull);
      expect(vm.amountProblem(' 150 '), isNull);
    });

    test(
      'saves the chosen type, status and date with trimmed amount',
      () async {
        final saved = <Map<String, Object?>>[];
        final vm = AddViolationViewModel(
          sourceType: 'gift',
          rentalId: 'r9',
          rental: const {'recipientName': 'Omar'},
          add:
              ({
                required sourceType,
                required rentalId,
                required rental,
                required amount,
                required violationDate,
                required status,
                ticketNumber = '',
                violationType = '',
                description = '',
                location = '',
              }) async => saved.add({
                'sourceType': sourceType,
                'rentalId': rentalId,
                'amount': amount,
                'date': violationDate,
                'status': status,
                'ticket': ticketNumber,
                'type': violationType,
              }),
        );
        addTearDown(vm.dispose);
        vm.violationType = 'parking';
        vm.status = 'paid';
        vm.violationDate = DateTime(2026, 5, 1);

        expect(await vm.save(amount: ' 150 ', ticketNumber: 'T1'), isTrue);
        expect(saved.single, {
          'sourceType': 'gift',
          'rentalId': 'r9',
          'amount': 150.0,
          'date': DateTime(2026, 5, 1),
          'status': 'paid',
          'ticket': 'T1',
          'type': 'parking',
        });
      },
    );
  });
}
