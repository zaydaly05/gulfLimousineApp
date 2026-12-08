import 'package:flutter/material.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../services/traffic_violation_service.dart';
import '../view_models/my_tickets_view_model.dart';
import 'violation_payment_screen.dart';

class MyTrafficViolationsScreen extends StatefulWidget {
  const MyTrafficViolationsScreen({super.key});

  @override
  State<MyTrafficViolationsScreen> createState() =>
      _MyTrafficViolationsScreenState();
}

class _MyTrafficViolationsScreenState extends State<MyTrafficViolationsScreen> {
  final _vm = MyTicketsViewModel.forCurrentUser();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_vm.isSignedIn) {
      return Scaffold(body: Center(child: Text(context.t('signInTickets'))));
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.t('trafficTickets'))),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) {
            if (_vm.isLoading) return const SkeletonList(itemHeight: 140);
            final docs = _vm.tickets;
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
        ),
      ),
    );
  }
}
