import 'dart:async';

import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../core/services/payments_server_client.dart';
import '../../../data/booking_repository.dart';
import '../services/paymob_service.dart';

/// Opens Paymob's hosted checkout for a booking and follows the booking
/// until payments_server marks it paid. Only Paymob's signed callback does
/// that, so the browser redirect is never trusted.
class PaymobCheckoutViewModel extends ViewModel {
  PaymobCheckoutViewModel(
    this.bookingId, {
    this.method,
    BookingRepository? repository,
    Future<PaymobCheckout> Function(String bookingId, {String? method})?
    startCheckout,
    Future<bool> Function(Uri url)? openUrl,
  }) : _startCheckout = startCheckout ?? PaymobService.startCheckout,
       _openUrl = openUrl ?? _openInApp {
    _sub = (repository ?? BookingRepository.instance)
        .watchOne(bookingId)
        .listen(
          (snapshot) {
            _status = (snapshot.data()?['payment_status'] ?? 'unpaid')
                .toString();
            notifyListeners();
          },
          onError: (Object e) {
            _error = '${tr('couldNotLoadBooking')} ${friendlyError(e)}';
            notifyListeners();
          },
        );
    unawaited(open());
  }

  static Future<bool> _openInApp(Uri url) =>
      launchUrl(url, mode: LaunchMode.inAppBrowserView);

  final String bookingId;

  /// 'card' or 'wallet'; null lets the customer choose on Paymob's page.
  final String? method;

  final Future<PaymobCheckout> Function(String, {String? method})
  _startCheckout;
  final Future<bool> Function(Uri) _openUrl;
  late final StreamSubscription<Object?> _sub;

  String _status = 'unpaid';
  bool get isPaid => _status == 'paid';
  bool get isFailed => _status == 'failed';

  bool _testMode = false;

  /// Sandbox keys: no real money moves.
  bool get testMode => _testMode;

  String? _error;
  String? get error => _error;

  /// Starts a checkout and opens its page. Errors are kept in [error].
  Future<void> open() async {
    await runBusy(() async {
      _error = null;
      try {
        final checkout = await _startCheckout(bookingId, method: method);
        _testMode = checkout.testMode;
        notifyListeners();
        if (!await _openUrl(checkout.url)) {
          _error = tr('couldNotOpenPaymentPage');
        }
      } on ServerException catch (e) {
        _error = e.message;
      } catch (e) {
        _error = '${tr('paymentNotStarted')} ${friendlyError(e)}';
      }
    });
  }

  @override
  void dispose() {
    unawaited(_sub.cancel());
    super.dispose();
  }
}
