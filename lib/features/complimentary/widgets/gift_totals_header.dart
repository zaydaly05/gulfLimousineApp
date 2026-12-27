import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/dark_summary.dart';
import '../models/gift_person_total.dart';
import '../view_models/complimentary_rentals_view_model.dart';

class GiftTotalsHeader extends StatelessWidget {
  const GiftTotalsHeader({
    super.key,
    required this.summary,
    required this.period,
    required this.onPersonChanged,
    required this.onPeriodChanged,
  });

  final GiftSummary summary;

  /// 'all', 'year' or 'month'.
  final String period;
  final ValueChanged<String?> onPersonChanged;
  final ValueChanged<String> onPeriodChanged;

  List<GiftPersonTotal> get _people => summary.people;

  static String _periodLabel(String period) => switch (period) {
    'month' => tr('thisMonth'),
    'year' => tr('thisYear'),
    _ => tr('allTime'),
  };

  @override
  Widget build(BuildContext context) {
    final selected = _people
        .where((person) => person.key == summary.selectedKey)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _personFilter(),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final choice in const ['month', 'year', 'all'])
                DarkFilterChip(
                  label: _periodLabel(choice),
                  selected: period == choice,
                  onSelected: () => onPeriodChanged(choice),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _filteredTotal(selected?.name ?? tr('giftedValue')),
          const SizedBox(height: 12),
          _periodTotals(),
          if (_people.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(tr('giftedByPerson'), style: _headingStyle),
            const SizedBox(height: 8),
            for (final person in _people)
              _PersonTile(
                person: person,
                selected: person.key == summary.selectedKey,
                onSelected: onPersonChanged,
              ),
            const SizedBox(height: 8),
            Text(
              selected == null
                  ? tr('allGrants')
                  : tr('grantsFor', args: {'name': selected.name}),
              style: _headingStyle,
            ),
            const SizedBox(height: 8),
            if (summary.visible.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  tr('noGrantsMatchThisPerson'),
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ),
          ],
        ],
      ),
    );
  }

  static const _headingStyle = TextStyle(
    color: Colors.white,
    fontWeight: FontWeight.bold,
    fontSize: 16,
  );

  Widget _personFilter() {
    return DropdownButtonFormField<String?>(
      key: ValueKey(summary.selectedKey ?? 'all'),
      initialValue: summary.selectedKey,
      isExpanded: true,
      dropdownColor: Colors.grey.shade900,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: tr('filterByPerson'),
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: const Icon(Icons.person_search, color: Colors.orange),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey.shade700),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.orange),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      items: [
        DropdownMenuItem<String?>(value: null, child: Text(tr('allPeople'))),
        ..._people.map(
          (person) => DropdownMenuItem<String?>(
            value: person.key,
            child: Text(
              [
                person.name,
                if (person.phone.isNotEmpty) person.phone,
              ].join(' · '),
            ),
          ),
        ),
      ],
      onChanged: onPersonChanged,
    );
  }

  Widget _filteredTotal(String heading) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$heading · ${_periodLabel(period)}',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            egp(summary.filteredTotal),
            style: const TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr('grantS', args: {'grantCount': '${summary.grantCount}'}),
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _periodTotals() {
    final totals = {
      'month': summary.monthTotal,
      'year': summary.yearTotal,
      'all': summary.allTotal,
    };
    return Row(
      spacing: 10,
      children: [
        for (final MapEntry(key: period, value: total) in totals.entries)
          Expanded(
            child: DarkTotalTile(
              _periodLabel(period),
              egp(total),
              compact: true,
            ),
          ),
      ],
    );
  }
}

/// What one person was given; tapping filters the list by them.
class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.person,
    required this.selected,
    required this.onSelected,
  });

  final GiftPersonTotal person;
  final bool selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: selected ? const Color(0xFF3A2A12) : Colors.grey.shade900,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? Colors.orange : Colors.transparent),
      ),
      child: ListTile(
        onTap: () => onSelected(selected ? null : person.key),
        leading: CircleAvatar(
          backgroundColor: Colors.orange,
          child: Text(
            person.name.isEmpty ? '?' : person.name[0].toUpperCase(),
            style: const TextStyle(color: Colors.black),
          ),
        ),
        title: Text(person.name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          [
            if (person.phone.isNotEmpty) person.phone,
            '${tr('month')} ${egp(person.monthTotal)}',
            '${tr('year')} ${egp(person.yearTotal)}',
            '${tr('all')} ${egp(person.allTotal)}',
          ].join(' · '),
          style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
        ),
        trailing: Icon(
          selected ? Icons.filter_alt : Icons.chevron_right,
          color: selected ? Colors.orange : Colors.white54,
        ),
      ),
    );
  }
}
