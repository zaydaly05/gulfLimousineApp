import 'package:flutter/material.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../payments/views/card_payment.dart';
import '../../payments/views/instapay_screen.dart';
import '../../payments/views/payment_success_screen.dart';
import '../../payments/views/wallet_payment_screen.dart';
import '../../payments/widgets/payment_method_tile.dart';
import '../services/traffic_violation_service.dart';
import '../view_models/my_tickets_view_model.dart';

/// Pay one traffic ticket by card, wallet, InstaPay or cash.
class ViolationPaymentScreen extends StatefulWidget {
  final String violationId;
  final Map<String, dynamic> data;

  const ViolationPaymentScreen({
    super.key,
    required this.violationId,
    required this.data,
  });

  @override
  State<ViolationPaymentScreen> createState() => _ViolationPaymentScreenState();
}

class _ViolationPaymentScreenState extends State<ViolationPaymentScreen> {
  late final _vm = TicketPaymentViewModel(widget.violationId);

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  double get _amount => TrafficViolationService.amountOf(widget.data);

  Future<void> _payWithMethod(String method, Widget screen) async {
    // Card/wallet screens pop `true`, InstaPay pops its transaction id
    // (a String), so accept any non-null result as a completed payment.
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    if (result != null && result != false && mounted) {
      await _completePayment(method, paid: true);
    }
  }

  Future<void> _completePayment(String method, {required bool paid}) async {
    if (_vm.isBusy) return;
    try {
      await _vm.pay(method);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        fadeThroughRoute(
          (_) => PaymentSuccessScreen(
            title: paid ? tr('ticketPaid') : tr('cashRecorded'),
            message: paid
                ? tr('violationPaidMsg', args: {'amount': egp(_amount)})
                : tr('payCashAtOffice'),
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showError(e, title: tr('paymentFailed2'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = TrafficViolationService.violationDateLabel(widget.data);

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(context.t('ticketSummary'))),
        body: _vm.isBusy
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  20 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: [
                  Text(
                    context.t('ticketSummary'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _row(
                            context.t('cars'),
                            widget.data['car_name']?.toString() ??
                                context.t('cars'),
                          ),
                          if (dateLabel.isNotEmpty)
                            _row(context.t('pickupDate'), dateLabel),
                          if ((widget.data['ticketNumber'] ?? '')
                              .toString()
                              .isNotEmpty)
                            _row(
                              tr('ticket'),
                              widget.data['ticketNumber'].toString(),
                            ),
                          if (violationText(widget.data).isNotEmpty)
                            _row(
                              context.t('details'),
                              violationText(widget.data),
                            ),
                          const Divider(height: 24),
                          _row(
                            context.t('amountDue'),
                            egp(_amount),
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    context.t('paymentMethod'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  PaymentMethodTile(
                    icon: Icons.credit_card,
                    title: context.t('card'),
                    onTap: () => _payWithMethod(
                      'card',
                      CardPaymentScreen(amount: _amount),
                    ),
                  ),
                  PaymentMethodTile(
                    icon: Icons.account_balance_wallet,
                    title: context.t('wallet'),
                    onTap: () => _payWithMethod(
                      'wallet',
                      WalletPaymentScreen(amount: _amount),
                    ),
                  ),
                  PaymentMethodTile(
                    icon: Icons.phone_android,
                    title: context.t('instapay'),
                    onTap: () => _payWithMethod(
                      'instapay',
                      InstaPayScreen(amount: _amount),
                    ),
                  ),
                  PaymentMethodTile(
                    icon: Icons.money,
                    title: context.t('cashPickup'),
                    onTap: () => _completePayment('cash', paid: false),
                    subtitle: context.t('cashPickupHint'),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                fontSize: bold ? 18 : 14,
                color: bold ? AppTheme.accent : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
