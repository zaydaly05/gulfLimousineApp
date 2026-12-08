import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';

class GiftPersonTotal {
  GiftPersonTotal({
    required this.key,
    required this.name,
    required this.phone,
    required this.email,
  });

  final String key;
  final String name;
  final String phone;
  final String email;
  int monthCount = 0;
  int yearCount = 0;
  int allCount = 0;
  double monthTotal = 0;
  double yearTotal = 0;
  double allTotal = 0;
}

class GiftTotalsHeader extends StatelessWidget {
  final double monthTotal;
  final double yearTotal;
  final double allTotal;
  final double filteredTotal;
  final int grantCount;
  final List<GiftPersonTotal> people;
  final String? selectedPersonKey;
  final String period;
  final bool emptyFilter;
  final String Function(num) format;
  final ValueChanged<String?> onPersonChanged;
  final ValueChanged<String> onPeriodChanged;

  const GiftTotalsHeader({
    super.key,
    required this.monthTotal,
    required this.yearTotal,
    required this.allTotal,
    required this.filteredTotal,
    required this.grantCount,
    required this.people,
    required this.selectedPersonKey,
    required this.period,
    required this.emptyFilter,
    required this.format,
    required this.onPersonChanged,
    required this.onPeriodChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = people
        .where((p) => p.key == selectedPersonKey)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String?>(
            key: ValueKey(selectedPersonKey ?? 'all'),
            initialValue: selectedPersonKey,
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
              DropdownMenuItem<String?>(
                value: null,
                child: Text(tr('allPeople')),
              ),
              ...people.map(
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
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _periodChip(tr('thisMonth'), 'month'),
              _periodChip(tr('thisYear'), 'year'),
              _periodChip(tr('allTime'), 'all'),
            ],
          ),
          const SizedBox(height: 14),
          Container(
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
                  selected == null
                      ? '${tr('giftedValue')} · ${period == 'month'
                            ? tr('thisMonth')
                            : period == 'year'
                            ? tr('thisYear')
                            : tr('allTime')}'
                      : '${selected.name} · ${period == 'month'
                            ? tr('thisMonth')
                            : period == 'year'
                            ? tr('thisYear')
                            : tr('allTime')}',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  format(filteredTotal),
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr('grantS', args: {'grantCount': '$grantCount'}),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _totalTile(tr('thisMonth'), format(monthTotal))),
              const SizedBox(width: 10),
              Expanded(child: _totalTile(tr('thisYear'), format(yearTotal))),
              const SizedBox(width: 10),
              Expanded(child: _totalTile(tr('allTime'), format(allTotal))),
            ],
          ),
          if (people.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              tr('giftedByPerson'),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            ...people.map((person) {
              final selectedCard = person.key == selectedPersonKey;
              return Card(
                color: selectedCard
                    ? const Color(0xFF3A2A12)
                    : Colors.grey.shade900,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: selectedCard ? Colors.orange : Colors.transparent,
                  ),
                ),
                child: ListTile(
                  onTap: () =>
                      onPersonChanged(selectedCard ? null : person.key),
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange,
                    child: Text(
                      person.name.isEmpty ? '?' : person.name[0].toUpperCase(),
                      style: const TextStyle(color: Colors.black),
                    ),
                  ),
                  title: Text(
                    person.name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    [
                      if (person.phone.isNotEmpty) person.phone,
                      '${tr('month')} ${format(person.monthTotal)}',
                      '${tr('year')} ${format(person.yearTotal)}',
                      '${tr('all')} ${format(person.allTotal)}',
                    ].join(' · '),
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                  trailing: Icon(
                    selectedCard ? Icons.filter_alt : Icons.chevron_right,
                    color: selectedCard ? Colors.orange : Colors.white54,
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            Text(
              selected == null
                  ? tr('allGrants')
                  : tr('grantsFor', args: {'name': selected.name}),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            if (emptyFilter)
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

  Widget _periodChip(String label, String value) {
    final selected = period == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: Colors.orange,
      backgroundColor: Colors.grey.shade900,
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: selected ? Colors.orange : Colors.grey.shade700),
      onSelected: (_) {
        unawaited(Haptics.selection());
        onPeriodChanged(value);
      },
    );
  }

  Widget _totalTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
              fontSize: 15,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
