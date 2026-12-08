import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../../../data/auth_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../payments/views/card_payment.dart';
import '../../payments/views/instapay_screen.dart';
import '../../payments/views/payment_success_screen.dart';
import '../../payments/views/wallet_payment_screen.dart';
import '../../payments/widgets/payment_method_tile.dart';
import '../services/traffic_violation_service.dart';

class MyTrafficViolationsScreen extends StatelessWidget {
  const MyTrafficViolationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthRepository.instance.currentUser;
    if (user == null) {
      return Scaffold(body: Center(child: Text(context.t('signInTickets'))));
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t('trafficTickets'))),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: _UserViolationsList(user: user),
      ),
    );
  }
}

class _UserViolationsList extends StatefulWidget {
  final User user;

  const _UserViolationsList({required this.user});

  @override
  State<_UserViolationsList> createState() => _UserViolationsListState();
}

class _UserViolationsListState extends State<_UserViolationsList> {
  // Both listeners are created once. Building the inner one inside the outer
  // builder reopened it on every update of the outer stream.
  late final _byIdStream = TrafficViolationService.watchForUserId(
    widget.user.uid,
  );
  late final _byEmailStream = (widget.user.email ?? '').isEmpty
      ? Stream<QuerySnapshot<Map<String, dynamic>>>.empty()
      : TrafficViolationService.watchForEmail(widget.user.email!);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _byIdStream,
      builder: (context, byId) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _byEmailStream,
          builder: (context, byEmail) {
            final merged =
                <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
            for (final doc in [...?byId.data?.docs, ...?byEmail.data?.docs]) {
              merged[doc.id] = doc;
            }
            final docs = merged.values.where((doc) {
              return (doc.data()['status'] ?? '') != 'waived';
            }).toList()..sort(compareCreatedAtDesc);

            if (byId.connectionState == ConnectionState.waiting &&
                docs.isEmpty) {
              return const SkeletonList(itemHeight: 140);
            }

            if (docs.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 400,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          context.t('noTickets'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListCascade(
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  24 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final status = (data['status'] ?? 'pending').toString();
                  final pending = status == 'pending';
                  final awaitingCash =
                      pending && (data['payment_method'] ?? '') == 'cash';
                  final dateLabel = TrafficViolationService.violationDateLabel(
                    data,
                  );
                  final amount = TrafficViolationService.amountOf(data);

                  return FadeSlideIn(
                    key: ValueKey(doc.id),
                    index: index,
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.gavel, color: AppTheme.accent),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    data['car_name']?.toString() ??
                                        context.t('cars'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                Text(
                                  awaitingCash
                                      ? tr('cashPending')
                                      : pending
                                      ? context.t('unpaid').toUpperCase()
                                      : context
                                            .t(status.toLowerCase())
                                            .toUpperCase(),
                                  style: TextStyle(
                                    color: pending
                                        ? Colors.orange
                                        : Colors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${egp(amount)}'
                              '${dateLabel.isEmpty ? '' : ' · $dateLabel'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.accent,
                              ),
                            ),
                            if ((data['ticketNumber'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Text('${tr('ticket')}: ${data['ticketNumber']}'),
                            if (violationText(data).isNotEmpty)
                              Text(violationText(data)),
                            if ((data['location'] ?? '').toString().isNotEmpty)
                              Text(
                                '${context.t('location')}: ${data['location']}',
                              ),
                            if (awaitingCash) ...[
                              const SizedBox(height: 8),
                              Text(tr('cashPaymentSubmittedWaitingFor')),
                            ],
                            if (pending && !awaitingCash) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.accent,
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ViolationPaymentScreen(
                                          violationId: doc.id,
                                          data: data,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    context.t('payNow'),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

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
  bool _isProcessing = false;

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
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      await TrafficViolationService.pay(
        violationId: widget.violationId,
        paymentMethod: method,
      );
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
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = TrafficViolationService.violationDateLabel(widget.data);

    return Scaffold(
      appBar: AppBar(title: Text(context.t('ticketSummary'))),
      body: _isProcessing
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
                        _row(context.t('amountDue'), egp(_amount), bold: true),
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
