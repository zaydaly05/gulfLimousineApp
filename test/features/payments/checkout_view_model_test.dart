import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/services/app_config_service.dart';
import 'package:gulflimousine_travel/features/bookings/services/booking_service.dart';
import 'package:gulflimousine_travel/features/payments/view_models/checkout_view_model.dart';

void main() {
  final rental = RentalDetails(
    carId: 'c1',
    carName: 'S',
    brand: 'M',
    pricePerDay: 100,
    pickupDate: DateTime(2027),
    returnDate: DateTime(2027, 1, 3),
    days: 2,
  );

  test('loads the payment config', () async {
    final vm = CheckoutViewModel(
      rental,
      loadConfig: () async => const AppConfig(walletName: 'W'),
      completeRental: _never,
    );
    expect(vm.config, isNull);
    await pumpEventQueue();
    expect(vm.config?.walletName, 'W');
  });

  test('books only once signed, passing the method and signature', () async {
    final calls = <String>[];
    final vm = CheckoutViewModel(
      rental,
      loadConfig: () async => const AppConfig(),
      completeRental:
          ({
            required rental,
            required paymentMethod,
            required signatureUrl,
            paymobMethod,
            paymentReference,
            payerPhone,
          }) async {
            calls.add(
              '$paymentMethod $signatureUrl $paymobMethod $paymentReference $payerPhone',
            );
            return 'b1';
          },
    );
    expect(vm.isSigned, isFalse);
    vm.signature = 'sig';
    expect(vm.isSigned, isTrue);
    expect(await vm.book('instapay', reference: 'r', payerPhone: 'p'), 'b1');
    await vm.book('paymob', paymobMethod: 'card');
    expect(calls, ['instapay sig null r p', 'paymob sig card null null']);
  });

  test('a second tap while booking is ignored', () async {
    final done = Completer<String>();
    var count = 0;
    final vm = CheckoutViewModel(
      rental,
      loadConfig: () async => const AppConfig(),
      completeRental:
          ({
            required rental,
            required paymentMethod,
            required signatureUrl,
            paymobMethod,
            paymentReference,
            payerPhone,
          }) {
            count++;
            return done.future;
          },
    )..signature = 'sig';
    final first = vm.book('cash');
    expect(await vm.book('cash'), isNull);
    done.complete('b1');
    expect(await first, 'b1');
    expect(count, 1);
  });
}

Future<String> _never({
  required RentalDetails rental,
  required String paymentMethod,
  required String signatureUrl,
  String? paymobMethod,
  String? paymentReference,
  String? payerPhone,
}) => Completer<String>().future;
