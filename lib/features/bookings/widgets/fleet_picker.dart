import 'package:flutter/material.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../services/booking_service.dart';
import '../../../core/theme/app_theme.dart';

/// How many cars, and colours in order of preference, for the chosen
/// dates. Shows a spinner while [checking] and a retry row on [error].
class FleetPicker extends StatelessWidget {
  const FleetPicker({
    super.key,
    required this.availability,
    required this.checking,
    required this.error,
    required this.onRetry,
    required this.quantity,
    required this.onQuantityChanged,
    required this.priority,
    required this.onMove,
  });

  final FleetAvailability? availability;
  final bool checking;
  final String? error;
  final VoidCallback onRetry;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;

  /// Colour names, most wanted first.
  final List<String> priority;

  /// Moves the colour at index by delta (-1 up, +1 down).
  final void Function(int index, int delta) onMove;

  @override
  Widget build(BuildContext context) {
    final avail = availability;
    if (checking) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(context.t('checkingAvailability')),
          ],
        ),
      );
    }
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
            TextButton(onPressed: onRetry, child: Text(context.t('retry'))),
          ],
        ),
      );
    }
    if (avail == null) return const SizedBox.shrink();
    if (avail.totalAvailable == 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          context.t('noCarsFree'),
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('numberOfCars'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      context.t(
                        'carsFreeOnDates',
                        args: {'n': '${avail.totalAvailable}'},
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.t('oneLess'),
                onPressed: quantity > 1
                    ? () => onQuantityChanged(quantity - 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$quantity',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                tooltip: context.t('oneMore'),
                onPressed: quantity < avail.totalAvailable
                    ? () => onQuantityChanged(quantity + 1)
                    : null,
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: AppTheme.accent,
                ),
              ),
            ],
          ),
          if (avail.hasColors) ...[
            const SizedBox(height: 12),
            Text(
              context.t('colourPreference'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              context.t('colourPreferenceHint'),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < priority.length; i++)
              _colourRow(context, avail, i),
          ],
        ],
      ),
    );
  }

  Widget _colourRow(BuildContext context, FleetAvailability avail, int i) {
    final name = priority[i];
    final free = avail.freeOf(name);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsetsDirectional.only(start: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppTheme.accent,
            child: Text(
              '${i + 1}',
              style: const TextStyle(color: Colors.black, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              colourLabel(name),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: free == 0 ? Colors.grey : null,
              ),
            ),
          ),
          Text(
            free == 0
                ? context.t('noneFree')
                : context.t('freeCount', args: {'n': '$free'}),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          IconButton(
            tooltip: context.t('moveUp'),
            onPressed: i > 0 ? () => onMove(i, -1) : null,
            icon: const Icon(Icons.arrow_upward, size: 20),
          ),
          IconButton(
            tooltip: context.t('moveDown'),
            onPressed: i < priority.length - 1 ? () => onMove(i, 1) : null,
            icon: const Icon(Icons.arrow_downward, size: 20),
          ),
        ],
      ),
    );
  }
}
