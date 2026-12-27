import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../../../core/widgets/status_colors.dart';
import '../../../core/widgets/status_pill.dart';
import '../services/traffic_violation_service.dart';
import '../view_models/rental_violations_view_model.dart';

class TrafficViolationsAdminPanel extends StatefulWidget {
  final String sourceType;
  final String rentalId;
  final Map<String, dynamic> rentalData;
  final bool compact;

  const TrafficViolationsAdminPanel({
    super.key,
    required this.sourceType,
    required this.rentalId,
    required this.rentalData,
    this.compact = false,
  });

  static Future<void> openAddDialog({
    required BuildContext context,
    required String sourceType,
    required String rentalId,
    required Map<String, dynamic> rentalData,
  }) {
    return showDialog(
      context: context,
      builder: (_) => _AddTrafficViolationDialog(
        sourceType: sourceType,
        rentalId: rentalId,
        rentalData: rentalData,
      ),
    );
  }

  @override
  State<TrafficViolationsAdminPanel> createState() =>
      _TrafficViolationsAdminPanelState();
}

class _TrafficViolationsAdminPanelState
    extends State<TrafficViolationsAdminPanel> {
  // One listener per panel, kept across rebuilds of the list it sits in;
  // re-created only if the panel is reused for another rental.
  late RentalViolationsViewModel _vm = _viewModelFor(widget);

  static RentalViolationsViewModel _viewModelFor(
    TrafficViolationsAdminPanel w,
  ) =>
      RentalViolationsViewModel(sourceType: w.sourceType, rentalId: w.rentalId);

  @override
  void didUpdateWidget(TrafficViolationsAdminPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rentalId != widget.rentalId ||
        oldWidget.sourceType != widget.sourceType) {
      _vm.dispose();
      _vm = _viewModelFor(widget);
    }
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final docs = _vm.tickets;
        final pending = _vm.pendingTotal;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade700),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.gavel, color: Colors.orange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('trafficViolations2'),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => TrafficViolationsAdminPanel.openAddDialog(
                      context: context,
                      sourceType: widget.sourceType,
                      rentalId: widget.rentalId,
                      rentalData: widget.rentalData,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(tr('add')),
                  ),
                ],
              ),
              if (docs.isEmpty)
                Text(
                  tr('noViolationsRecordedForThis'),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                )
              else ...[
                Text(
                  pending > 0
                      ? tr(
                          'recordedPending',
                          args: {'n': '${docs.length}', 'amount': egp(pending)},
                        )
                      : tr(
                          'recordedNonePending',
                          args: {'n': '${docs.length}'},
                        ),
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
                if (!widget.compact) ...[
                  const SizedBox(height: 8),
                  ...docs.map((doc) {
                    final data = doc.data();
                    final status = (data['status'] ?? 'pending').toString();
                    final dateLabel =
                        TrafficViolationService.violationDateLabel(data);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              [
                                egp(TrafficViolationService.amountOf(data)),
                                if ((data['ticketNumber'] ?? '')
                                    .toString()
                                    .isNotEmpty)
                                  '#${data['ticketNumber']}',
                                if (dateLabel.isNotEmpty) dateLabel,
                              ].join(' · '),
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                          StatusPill(
                            label: statusLabel(status).toUpperCase(),
                            color: violationStatusColor(status),
                            horizontalPadding: 8,
                            verticalPadding: 2,
                            radius: 12,
                            fontSize: 10,
                          ),
                          if (status == 'pending')
                            IconButton(
                              tooltip: tr('markPaid'),
                              icon: const Icon(
                                Icons.check_circle_outline,
                                color: Colors.green,
                                size: 20,
                              ),
                              onPressed: () => _vm.markPaid(doc.id),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AddTrafficViolationDialog extends StatefulWidget {
  final String sourceType;
  final String rentalId;
  final Map<String, dynamic> rentalData;

  const _AddTrafficViolationDialog({
    required this.sourceType,
    required this.rentalId,
    required this.rentalData,
  });

  @override
  State<_AddTrafficViolationDialog> createState() =>
      _AddTrafficViolationDialogState();
}

class _AddTrafficViolationDialogState
    extends State<_AddTrafficViolationDialog> {
  final _formKey = GlobalKey<FormState>();
  final amount = TextEditingController();
  final ticket = TextEditingController();
  final description = TextEditingController();
  final location = TextEditingController();
  late final _vm = AddViolationViewModel(
    sourceType: widget.sourceType,
    rentalId: widget.rentalId,
    rental: widget.rentalData,
  );

  @override
  void dispose() {
    amount.dispose();
    ticket.dispose();
    description.dispose();
    location.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final saved = await _vm.save(
        amount: amount.text,
        ticketNumber: ticket.text,
        description: description.text,
        location: location.text,
      );
      if (!saved || !mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.pop(context);
      messenger?.showSuccess(tr('trafficViolationSavedAdminOnly'));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _dialog(),
    );
  }

  Widget _dialog() {
    return AlertDialog(
      backgroundColor: Colors.grey.shade900,
      title: Text(
        tr('addTrafficViolation2'),
        style: TextStyle(color: Colors.white),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [WesternDigitsFormatter()],
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: tr('amountEgp2'),
                  labelStyle: TextStyle(color: Colors.white70),
                  errorStyle: darkErrorStyle,
                ),
                validator: _vm.amountProblem,
              ),
              TextFormField(
                controller: ticket,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: tr('ticketReceiptNoOptional'),
                  labelStyle: TextStyle(color: Colors.white70),
                  errorStyle: darkErrorStyle,
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _vm.violationType,
                dropdownColor: Colors.grey.shade900,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: tr('violationType'),
                  labelStyle: const TextStyle(color: Colors.white70),
                  errorStyle: darkErrorStyle,
                ),
                items: [
                  for (final t in violationTypes)
                    DropdownMenuItem(
                      value: t,
                      child: Text(violationTypeLabel(t)),
                    ),
                ],
                onChanged: (v) => _vm.violationType = v ?? 'other',
              ),
              TextFormField(
                controller: description,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: tr('violationNoteOptional'),
                  labelStyle: TextStyle(color: Colors.white70),
                  errorStyle: darkErrorStyle,
                ),
              ),
              TextFormField(
                controller: location,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: tr('locationOptional'),
                  labelStyle: TextStyle(color: Colors.white70),
                  errorStyle: darkErrorStyle,
                ),
              ),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _vm.status,
                dropdownColor: Colors.grey.shade900,
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: tr('paymentStatus'),
                  labelStyle: TextStyle(color: Colors.white70),
                  errorStyle: darkErrorStyle,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'pending',
                    child: Text(tr('pending')),
                  ),
                  DropdownMenuItem(value: 'paid', child: Text(tr('paid2'))),
                  DropdownMenuItem(value: 'waived', child: Text(tr('waived'))),
                ],
                onChanged: (v) {
                  if (v != null) _vm.status = v;
                },
              ),
              TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                    initialDate: _vm.violationDate,
                  );
                  if (picked != null) _vm.setDate(picked);
                },
                child: Text(
                  '${tr('date')}: ${DateFormat('dd MMM yyyy').format(_vm.violationDate)}',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('cancel')),
        ),
        TextButton(
          onPressed: _vm.isBusy ? null : _save,
          child: _vm.isBusy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(tr('save')),
        ),
      ],
    );
  }
}
