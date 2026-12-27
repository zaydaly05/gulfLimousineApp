import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/my_tickets_view_model.dart';
import '../widgets/my_ticket_card.dart';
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

  Future<void> _pay(String id, Map<String, dynamic> ticket) =>
      openPage(context, ViolationPaymentScreen(violationId: id, data: ticket));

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
                  final ticket = doc.data();
                  return FadeSlideIn(
                    key: ValueKey(doc.id),
                    index: index,
                    child: MyTicketCard(
                      ticket: ticket,
                      onPay: () => _pay(doc.id, ticket),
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
