import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Month labels for the charts' x axes ("Jan", "Feb", ...).
final monthFormat = DateFormat('MMM');

/// "Jan: 3, Feb: 5" — the chart's data as one screen-reader string.
String monthlySummary(Map<String, String> monthly) =>
    monthly.entries.map((e) => '${e.key}: ${e.value}').join(', ');

class ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final double height;

  /// Spoken in place of the drawn chart (whose axis ticks would otherwise
  /// be read as scattered numbers), e.g. "Jan: 3, Feb: 5".
  final String? semanticsSummary;

  const ChartCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.height = 220,
    this.semanticsSummary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: height,
            child: semanticsSummary == null
                ? child
                : Semantics(
                    container: true,
                    label: semanticsSummary,
                    child: ExcludeSemantics(child: child),
                  ),
          ),
        ],
      ),
    );
  }
}

class StatusLegend extends StatelessWidget {
  final List<(String label, int count, Color color)> items;

  const StatusLegend({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: items.map((item) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: item.$3, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              '${item.$1} (${item.$2})',
              style: TextStyle(fontSize: 9, color: Colors.grey.shade700),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class EmptyChart extends StatelessWidget {
  final String message;

  const EmptyChart({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.bar_chart, size: 40, color: Colors.grey),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// A live collection listener created once per chart, not on every
/// rebuild: a new stream in build() resets the StreamBuilder to "waiting"
/// and flashes the spinner (e.g. on a language switch).
class CollectionStream extends StatefulWidget {
  const CollectionStream({
    super.key,
    required this.open,
    required this.builder,
  });

  /// Opens the live query, e.g. `CarRepository.instance.watchAll`.
  final Stream<QuerySnapshot> Function() open;
  final AsyncWidgetBuilder<QuerySnapshot> builder;

  @override
  State<CollectionStream> createState() => _CollectionStreamState();
}

class _CollectionStreamState extends State<CollectionStream> {
  late final Stream<QuerySnapshot> _stream = widget.open();

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot>(stream: _stream, builder: widget.builder);
}
