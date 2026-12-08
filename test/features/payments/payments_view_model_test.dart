import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/payment_repository.dart';
import 'package:gulflimousine_travel/features/payments/models/payment.dart';
import 'package:gulflimousine_travel/features/payments/view_models/payments_view_model.dart';

void main() {
  group('Payment', () {
    test('reads amount, status, method and references', () {
      final p = Payment('p1', {
        'amount': 1200,
        'status': 'awaiting_verification',
        'method': 'instapay',
        'user_email': 'a@b.c',
        'reference': 'TX9',
        'payer_phone': '010',
        'booking_id': 'b1',
        'payment_date': Timestamp.fromDate(DateTime(2026, 3, 4, 15, 30)),
      });
      expect(p.amount, 1200);
      expect(p.status, 'awaiting_verification');
      expect(p.needsVerification, isTrue);
      expect(p.method, 'instapay');
      expect(p.email, 'a@b.c');
      expect(p.reference, 'TX9');
      expect(p.payerPhone, '010');
      expect(p.bookingId, 'b1');
      expect(p.paidAt, DateTime(2026, 3, 4, 15, 30));
    });

    test('missing fields are empty, not errors', () {
      final p = Payment('p', const {});
      expect(p.amount, isNull);
      expect(p.status, isEmpty);
      expect(p.needsVerification, isFalse);
      expect(p.paidAt, isNull);
      expect(p.bookingId, isEmpty);
    });
  });

  group('PaymentsViewModel', () {
    late FakeFirebaseFirestore db;
    setUp(() async {
      db = FakeFirebaseFirestore();
      for (var i = 1; i <= 3; i++) {
        await db.collection('payments').doc('p$i').set({
          'payment_date': Timestamp.fromDate(DateTime(2026, 1, i)),
          'booking_id': 'b$i',
        });
      }
    });

    test('pages newest payments first', () async {
      final vm = PaymentsViewModel(
        repository: PaymentRepository(db),
        pageSize: 2,
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();
      expect(vm.items.map((p) => p.id), ['p3', 'p2']);
      expect(vm.hasMore, isTrue);
    });

    test('verify passes the payment and its booking to the service', () async {
      final calls = <(String, String, bool)>[];
      final vm = PaymentsViewModel(
        repository: PaymentRepository(db),
        verify: ({
          required paymentId,
          required bookingId,
          required approved,
        }) async => calls.add((paymentId, bookingId, approved)),
      );
      addTearDown(vm.dispose);

      await vm.verify(
        Payment('p1', const {'booking_id': 'b1'}),
        approved: true,
      );
      expect(calls, [('p1', 'b1', true)]);
    });

    test('verify refuses a payment with no booking', () async {
      final vm = PaymentsViewModel(
        repository: PaymentRepository(db),
        verify: ({required paymentId, required bookingId, required approved}) =>
            fail('must not call the service'),
      );
      addTearDown(vm.dispose);
      await expectLater(
        vm.verify(Payment('p9', const {}), approved: true),
        throwsA(isA<StateError>()),
      );
    });
  });
}
