import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/utils/navigation.dart';

/// A row in a [DashboardSummaryPanel].
class DashboardSummaryItem {
  const DashboardSummaryItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String amount;
}

/// The orange summary panel the admin dashboard uses for gifts and traffic
/// tickets: a header with a "manage" link, a one-line summary, then either
/// a call-to-action card (when [items] is empty) or up to a few item cards.
class DashboardSummaryPanel extends StatelessWidget {
  const DashboardSummaryPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.summary,
    required this.managePage,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.emptyPage,
    required this.items,
  });

  final IconData icon;
  final String title;
  final String summary;

  /// Opened by the header's "manage" link and by tapping an item.
  final Widget managePage;
  final String emptyTitle;
  final String emptySubtitle;

  /// Opened by the call-to-action card shown when there are no items.
  final Widget emptyPage;
  final List<DashboardSummaryItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6EB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE0B2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => openPage<void>(context, managePage),
                child: Text(context.t('manage')),
              ),
            ],
          ),
          Text(summary, style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Pressable(
              scalesChildTaps: true,
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange,
                    child: Icon(icon, color: Colors.black),
                  ),
                  title: Text(emptyTitle),
                  subtitle: Text(emptySubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openPage<void>(context, emptyPage),
                ),
              ),
            )
          else
            ...items.map((item) => _itemCard(context, item)),
        ],
      ),
    );
  }

  Widget _itemCard(BuildContext context, DashboardSummaryItem item) {
    return Pressable(
      scalesChildTaps: true,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.orange,
            child: Icon(item.icon, color: Colors.black, size: 20),
          ),
          title: Text(item.title),
          subtitle: Text(item.subtitle),
          trailing: Text(
            item.amount,
            style: const TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.w600,
            ),
          ),
          onTap: () => openPage<void>(context, managePage),
        ),
      ),
    );
  }
}
