import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/bookings/view_models/rental_agreement_view_model.dart';
import 'package:gulflimousine_travel/features/bookings/view_models/review_booking_view_model.dart';

void main() {
  group('ReviewBookingViewModel', () {
    test('starts at five stars and sends the chosen rating', () async {
      final sent = <String>[];
      final vm = ReviewBookingViewModel(
        'b1',
        const {'car_id': 'c1'},
        submit: ({
          required bookingId,
          required booking,
          required rating,
          required comment,
        }) async => sent.add('$bookingId $rating $comment'),
      );
      expect(vm.rating, 5);
      vm.rating = 3;
      await vm.submit('ok');
      expect(sent, ['b1 3 ok']);
    });
  });

  group('RentalAgreementViewModel', () {
    test('needs the box ticked', () async {
      final vm = RentalAgreementViewModel(null, sign: _fail);
      expect(await vm.sign(), isNull);
      vm.accepted = true;
      expect(await vm.sign(), RentalAgreementViewModel.acceptedSignature);
    });

    test('an existing booking is signed on the server', () async {
      final signed = <String>[];
      final vm = RentalAgreementViewModel(
        'b1',
        sign: ({required bookingId, required signatureUrl}) async =>
            signed.add('$bookingId $signatureUrl'),
      )..accepted = true;
      expect(await vm.sign(), true);
      expect(signed, ['b1 ${RentalAgreementViewModel.acceptedSignature}']);
    });
  });
}

Future<void> _fail({required String bookingId, required String signatureUrl}) =>
    throw StateError('not for a new booking');
