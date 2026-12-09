import 'dart:async';

import '../../../core/mvvm/view_model.dart';
import '../../../core/services/app_config_service.dart';
import '../../bookings/services/booking_service.dart';

typedef CompleteRental = Future<String> Function({
  required RentalDetails rental,
  required String paymentMethod,
  required String signatureUrl,
  String? paymobMethod,
  String? paymentReference,
  String? payerPhone,
});

/// Checkout: the signed agreement and the booking, paid by any method.
class CheckoutViewModel extends ViewModel {
  CheckoutViewModel(
    this.rental, {
    Future<AppConfig> Function()? loadConfig,
    CompleteRental? completeRental,
  }) : _completeRental = completeRental ?? BookingService.completeRental {
    unawaited(_load(loadConfig ?? AppConfigService.instance.load));
  }

  final RentalDetails rental;
  final CompleteRental _completeRental;

  AppConfig? _config;

  /// Null until loaded; decides which payment methods are offered.
  AppConfig? get config => _config;

  Future<void> _load(Future<AppConfig> Function() load) async {
    _config = await load();
    notifyListeners();
  }

  String? _signature;

  /// The uploaded signature's URL, once the customer has signed.
  String? get signature => _signature;
  set signature(String? url) {
    _signature = url;
    notifyListeners();
  }

  bool get isSigned => _signature != null;

  /// Creates the booking and returns its id, or null while one is already
  /// being made (so a double tap never books twice). Call once
  /// [isSigned].
  Future<String?> book(
    String method, {
    String? paymobMethod,
    String? reference,
    String? payerPhone,
  }) => runBusy(
    () => _completeRental(
      rental: rental,
      paymentMethod: method,
      signatureUrl: _signature!,
      paymobMethod: paymobMethod,
      paymentReference: reference,
      payerPhone: payerPhone,
    ),
  );
}
