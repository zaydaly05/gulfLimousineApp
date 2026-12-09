import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/services/payments_server_client.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/features/payments/services/paymob_service.dart';
import 'package:gulflimousine_travel/features/payments/view_models/paymob_checkout_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('bookings').doc('b1').set({'payment_status': 'unpaid'});
  });

  PaymobCheckoutViewModel build({
    Future<PaymobCheckout> Function(String, {String? method})? start,
    bool opens = true,
  }) => PaymobCheckoutViewModel(
    'b1',
    repository: BookingRepository(db),
    startCheckout:
        start ??
        (id, {method}) async =>
            PaymobCheckout(url: Uri.parse('https://pay'), testMode: true),
    openUrl: (_) async => opens,
  );

  test('opens the checkout on start and shows test mode', () async {
    final vm = build();
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.testMode, isTrue);
    expect(vm.error, isNull);
    expect(vm.isBusy, isFalse);
  });

  test('follows the booking until it is paid or failed', () async {
    final vm = build();
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.isPaid, isFalse);
    await db.collection('bookings').doc('b1').update({
      'payment_status': 'failed',
    });
    await pumpEventQueue();
    expect(vm.isFailed, isTrue);
    await db.collection('bookings').doc('b1').update({
      'payment_status': 'paid',
    });
    await pumpEventQueue();
    expect(vm.isPaid, isTrue);
  });

  test('a page that will not open, or a server refusal, is an error', () async {
    final closed = build(opens: false);
    addTearDown(closed.dispose);
    await pumpEventQueue();
    expect(closed.error, isNotNull);

    final refused = build(
      start: (id, {method}) async => throw const ServerException('Nope'),
    );
    addTearDown(refused.dispose);
    await pumpEventQueue();
    expect(refused.error, 'Nope');
  });
}
