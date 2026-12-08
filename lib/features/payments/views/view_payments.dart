import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/load_more.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../models/payment.dart';
import '../view_models/payments_view_model.dart';
import '../widgets/payment_card.dart';

/// Admin: all payments, newest first, loading more as the admin scrolls.
class ViewPaymentsScreen extends StatelessWidget {
  const ViewPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: Navigator.canPop(context)
            ? const BackButton(color: Colors.orange)
            : null,
        title: Text(context.t('paymentsTitle')),
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ViewModelBuilder<PaymentsViewModel>(
          create: PaymentsViewModel.new,
          builder: (context, vm) => _PaymentList(vm: vm),
        ),
      ),
    );
  }
}

class _PaymentList extends StatelessWidget {
  const _PaymentList({required this.vm});

  final PaymentsViewModel vm;

  @override
  Widget build(BuildContext context) {
    if (vm.error != null) return ErrorView(error: vm.error, dark: true);
    if (vm.isLoading) {
      return const SkeletonList(
        itemHeight: 96,
        dark: true,
        padding: EdgeInsets.symmetric(horizontal: 16),
      );
    }
    if (vm.items.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        message: context.t('noPayments'),
        dark: true,
      );
    }

    final payments = vm.items;
    return LoadMoreListener(
      onLoadMore: vm.loadMore,
      child: ListCascade(
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16)
              .withSafeBottom(context),
          itemCount: payments.length + 1,
          itemBuilder: (context, index) {
            if (index == payments.length) {
              return LoadMoreFooter(isLoadingMore: vm.isLoadingMore);
            }
            final payment = payments[index];
            return FadeSlideIn(
              key: ValueKey(payment.id),
              index: index,
              child: PaymentCard(
                payment: payment,
                onVerify: ({required approved}) =>
                    _verify(context, payment, approved: approved),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _verify(
    BuildContext context,
    Payment payment, {
    required bool approved,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final action = approved
        ? context.t('confirmReceived')
        : context.t('reject');
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(action),
        content: Text(
          approved
              ? tr('confirmOnlyAfterSee', args: {'amount': egp(payment.amount)})
              : tr('customerToldNotFound'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await vm.verify(payment, approved: approved);
      messenger.showInfo(
        approved ? tr('paymentConfirmed') : tr('paymentRejectedMsg'),
      );
    } catch (e) {
      messenger.showError(e);
    }
  }
}
