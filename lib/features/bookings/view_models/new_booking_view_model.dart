import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/l10n/locale_service.dart';
import '../services/booking_service.dart';
import 'car_dates_form_view_model.dart';

/// Admin: book a car for a customer by hand.
class NewBookingViewModel extends CarDatesFormViewModel {
  NewBookingViewModel({
    super.repository,
    Future<void> Function(Map<String, dynamic> booking)? create,
  }) : _create = create ?? BookingService.adminCreateBooking;

  final Future<void> Function(Map<String, dynamic>) _create;

  static const statuses = ['pending', 'confirmed', 'completed', 'cancelled'];

  String _status = 'pending';
  String get status => _status;
  set status(String value) {
    _status = value;
    notifyListeners();
  }

  /// What stops the booking being made, as a message, or null.
  String? problem() => carAndDatesProblem(
    missingDates: tr('selectPickupReturnDates'),
    returnBeforePickup: tr('returnAfterPickup'),
  );

  /// Creates the booking. Call once [problem] is null.
  Future<void> create({
    required String name,
    required String email,
    required String phone,
  }) => runBusy(() {
    final car = selectedCar!;
    final pickup = Timestamp.fromDate(pickupDate!);
    return _create({
      'customerName': name.trim(),
      'userName': name.trim(),
      'user_email': email.trim(),
      'phone': phone.trim(),
      'car_id': car.id,
      'car_name': carName,
      'carName': carName,
      'brand': car.brand,
      'pickupDate': pickup,
      'returnDate': Timestamp.fromDate(returnDate!),
      'startDate': pickup,
      'days': days,
      'price_per_day': pricePerDay,
      'total_amount': total,
      'status': _status,
      'payment_method': 'admin',
      'createdAt': FieldValue.serverTimestamp(),
    });
  });
}
