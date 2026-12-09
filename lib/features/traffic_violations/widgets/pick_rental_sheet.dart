import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../services/traffic_violation_service.dart';
import '../view_models/pick_rental_view_model.dart';

export '../models/picked_rental.dart';

class PickRentalSheet extends StatefulWidget {
  const PickRentalSheet({super.key});

  @override
  State<PickRentalSheet> createState() => _PickRentalSheetState();
}

class _PickRentalSheetState extends State<PickRentalSheet> {
  final _vm = PickRentalViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _sheet(),
    );
  }

  Widget _sheet() {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('whichRentalIsThisViolation'),
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _vm.sourceType,
            dropdownColor: Colors.grey.shade900,
            style: TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: tr('type2'),
              labelStyle: TextStyle(color: Colors.white70),
            ),
            items: [
              DropdownMenuItem(
                value: TrafficViolationService.sourceBooking,
                child: Text(tr('paidRental')),
              ),
              DropdownMenuItem(
                value: TrafficViolationService.sourceGift,
                child: Text(tr('giftComplimentary')),
              ),
            ],
            onChanged: (v) {
              if (v != null) _vm.sourceType = v;
            },
          ),
          const SizedBox(height: 12),
          if (_vm.isLoading)
            const LinearProgressIndicator(color: Colors.orange)
          else if (_vm.rentals.isEmpty)
            Text(
              tr('noRentalsFoundForThis'),
              style: TextStyle(color: Colors.white70),
            )
          else
            DropdownButtonFormField<String>(
              key: ValueKey(_vm.sourceType),
              initialValue: _vm.selectedId,
              dropdownColor: Colors.grey.shade900,
              style: const TextStyle(color: Colors.white),
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr('customerCar'),
                labelStyle: TextStyle(color: Colors.white70),
              ),
              items: [
                for (final doc in _vm.rentals)
                  DropdownMenuItem(
                    value: doc.id,
                    child: Text(_vm.labelOf(doc)),
                  ),
              ],
              onChanged: (id) {
                if (id != null) _vm.select(id);
              },
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: switch (_vm.picked) {
              final picked? => () => Navigator.pop(context, picked),
              null => null,
            },
            child: Text(tr('continue'), style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
