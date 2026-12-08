import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../data/auth_repository.dart';
import '../../bookings/view_models/car_dates_form_view_model.dart';
import '../services/complimentary_rental_service.dart';

/// Admin: lend a car for free. Granting hides the car from the fleet.
class GrantGiftViewModel extends CarDatesFormViewModel {
  GrantGiftViewModel({
    super.repository,
    String? Function()? adminUid,
    Future<void> Function(Map<String, dynamic> fields)? grant,
  }) : _adminUid = adminUid ?? (() => AuthRepository.instance.currentUid),
       _grant = grant ?? ComplimentaryRentalService.grant;

  final String? Function() _adminUid;
  final Future<void> Function(Map<String, dynamic>) _grant;

  static const reasons = ['gift', 'complimentary', 'courtesy', 'vip'];

  String _reason = 'gift';
  String get reason => _reason;
  set reason(String value) {
    _reason = value;
    notifyListeners();
  }

  /// What stops the gift being granted, as a message, or null.
  String? problem() => carAndDatesProblem(
    missingDates: tr('pleaseSelectStartAndReturn'),
    returnBeforePickup: tr('returnDateMustBeAfter'),
  );

  /// Records the gift. Call once [problem] is null.
  Future<void> grantGift({
    required String name,
    required String phone,
    required String email,
    required String notes,
  }) => runBusy(() {
    final car = selectedCar!;
    final start = Timestamp.fromDate(pickupDate!);
    final end = Timestamp.fromDate(returnDate!);
    return _grant({
      'recipientName': name.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
      'notes': notes.trim(),
      'reason': _reason,
      'car_id': car.id,
      'car_name': carName,
      'carName': carName,
      'brand': car.brand,
      'startDate': start,
      'endDate': end,
      'pickupDate': start,
      'returnDate': end,
      'days': days,
      'price_per_day': pricePerDay,
      'total_amount': total,
      'gifted_value': total,
      'status': 'active',
      'amount': 0,
      'charged': false,
      'payment_method': 'complimentary',
      'createdBy': _adminUid(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  });
}
