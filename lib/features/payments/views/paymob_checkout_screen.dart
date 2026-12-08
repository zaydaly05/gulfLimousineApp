import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/safe_insets.dart';
import '../view_models/paymob_checkout_view_model.dart';
import 'payment_success_screen.dart';

/// Opens Paymob's hosted checkout for a booking and waits for the result.
///
/// The booking is only marked paid by payments_server when Paymob's signed
/// callback arrives, so this screen watches the booking document rather
/// than trusting the browser redirect.
class PaymobCheckoutScreen extends StatefulWidget {
  const PaymobCheckoutScreen({
    super.key,
    required this.bookingId,
    required this.amount,
    this.method,
  });

  final String bookingId;
  final double amount;

  /// 'card' or 'wallet'; null lets the customer choose on Paymob's page.
  final String? method;

  @override
  State<PaymobCheckoutScreen> createState() => _PaymobCheckoutScreenState();
}

class _PaymobCheckoutScreenState extends State<PaymobCheckoutScreen> {
  late final _vm = PaymobCheckoutViewModel(
    widget.bookingId,
    method: widget.method,
  )..addListener(_onChange);
  bool _left = false;

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _onChange() {
    if (!_vm.isPaid || _left || !mounted) return;
    _left = true;
    unawaited(
      Navigator.pushReplacement(
        context,
        fadeThroughRoute(
          (_) => PaymentSuccessScreen(
            message: tr('thankYouForChoosingGulf'),
            celebrate: true,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _page(context, failed: _vm.isFailed),
    );
  }

  Widget _page(BuildContext context, {required bool failed}) {
    final error = _vm.error;
    return Scaffold(
      appBar: AppBar(title: Text(tr('onlinePayment'))),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(24).withSafeBottom(context),
          children: [
            Icon(
              failed ? Icons.error_outline : Icons.lock_clock,
              size: 72,
              color: failed ? Colors.red : AppTheme.accent,
            ),
            const SizedBox(height: 16),
            Text(
              failed ? tr('paymentDidNotGoThrough') : tr('completeOnPaymob'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              egp(widget.amount),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              failed ? tr('noMoneyTaken') : tr('screenUpdatesItself'),
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
            if (!failed && error == null) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
            ],
            if (_vm.testMode) ...[
              const SizedBox(height: 24),
              Card(
                color: Colors.amber.shade50,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(tr('testModeNoRealMoney')),
                ),
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 24),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ],
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _vm.isBusy ? null : _vm.open,
              icon: const Icon(Icons.open_in_new),
              label: Text(failed ? tr('tryAgain') : tr('openPaymentPage')),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('payLater')),
            ),
          ],
        ),
      ),
    );
  }
}
