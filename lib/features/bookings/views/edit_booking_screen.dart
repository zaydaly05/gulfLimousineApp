import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../../../data/models/geo_location.dart';
import '../../traffic_violations/services/traffic_violation_service.dart';
import '../../traffic_violations/widgets/traffic_violations_admin_panel.dart';
import '../../trips/views/map_location_picker.dart';
import '../../trips/views/update_trip_location_screen.dart';
import '../view_models/edit_booking_view_model.dart';
import '../widgets/condition_video_chips.dart';
import '../widgets/edit_booking_panels.dart';
import '../widgets/extra_km_admin_panel.dart';

class EditBookingScreen extends StatefulWidget {
  final String bookingId;
  final Map<String, dynamic> bookingData;

  const EditBookingScreen({
    super.key,
    required this.bookingId,
    required this.bookingData,
  });

  @override
  State<EditBookingScreen> createState() => _EditBookingScreenState();
}

class _EditBookingScreenState extends State<EditBookingScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _vm = EditBookingViewModel(widget.bookingId, widget.bookingData);

  late final nameController = TextEditingController(
    text:
        (widget.bookingData['customerName'] ??
                widget.bookingData['userName'] ??
                '')
            .toString(),
  );
  late final emailController = TextEditingController(
    text: (widget.bookingData['user_email'] ?? '').toString(),
  );
  late final phoneController = TextEditingController(
    text:
        (widget.bookingData['phone'] ??
                widget.bookingData['phone_number'] ??
                '')
            .toString(),
  );

  @override
  void dispose() {
    _vm.dispose();
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickLocation({required bool isPickup}) async {
    final result = await Navigator.push<GeoLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          title: isPickup ? tr('pickupLocation') : tr('dropoffLocation'),
          initial: isPickup ? _vm.pickupLocation : _vm.dropoffLocation,
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (isPickup) {
      _vm.pickupLocation = result;
    } else {
      _vm.dropoffLocation = result;
    }
  }

  Future<void> _updateBooking() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    if (_vm.problem() case final problem?) {
      messenger.showError(problem);
      return;
    }
    try {
      await _vm.save(
        name: nameController.text,
        email: emailController.text,
        phone: phoneController.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSuccess(tr('bookingUpdatedSuccessfully'));
    } catch (e) {
      messenger.showError(e);
    }
  }

  Future<void> _pickDate({required bool isPickup}) async {
    final initial = isPickup
        ? (_vm.pickupDate ?? DateTime.now())
        : (_vm.returnDate ?? _vm.pickupDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDate: initial,
    );
    if (picked == null || !mounted) return;

    if (isPickup) {
      _vm.pickupDate = picked;
    } else {
      _vm.returnDate = picked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(tr('editBookingTitle')),
          backgroundColor: Colors.black,
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            // Not a lazy list: a field scrolled out of view must still be
            // validated on save.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: cascadeIn([
                DarkTextFormField(nameController, tr('customerName')),
                DarkTextFormField(
                  emailController,
                  tr('email'),
                  type: TextInputType.emailAddress,
                  required: false,
                ),
                DarkTextFormField(
                  phoneController,
                  tr('phone'),
                  type: TextInputType.phone,
                  required: false,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _vm.cars.any((c) => c.id == _vm.carId)
                      ? _vm.carId
                      : null,
                  dropdownColor: Colors.grey.shade900,
                  style: const TextStyle(color: Colors.white),
                  decoration: darkInputDecoration(tr('carFallback')),
                  hint: Text(
                    _vm.carName.isNotEmpty ? _vm.carName : tr('selectCar'),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  items: [
                    for (final car in _vm.cars)
                      DropdownMenuItem(
                        value: car.id,
                        child: Text('${car.brand} ${car.name}'.trim()),
                      ),
                  ],
                  onChanged: (id) {
                    if (id != null) _vm.selectCar(id);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _vm.status,
                  dropdownColor: Colors.grey.shade900,
                  style: const TextStyle(color: Colors.white),
                  decoration: darkInputDecoration(tr('status')),
                  items: EditBookingViewModel.statuses
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(statusLabel(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) _vm.status = v;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _vm.tripStatus,
                  dropdownColor: Colors.grey.shade900,
                  style: const TextStyle(color: Colors.white),
                  decoration: darkInputDecoration(tr('tripStatus')),
                  items: EditBookingViewModel.tripStatuses
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(statusLabel(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) _vm.tripStatus = v;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue:
                      _vm.chauffeurs.any((c) => c.id == _vm.chauffeurId)
                      ? _vm.chauffeurId
                      : null,
                  dropdownColor: Colors.grey.shade900,
                  style: const TextStyle(color: Colors.white),
                  decoration: darkInputDecoration(tr('chauffeur')),
                  hint: Text(
                    _vm.chauffeurName.isNotEmpty
                        ? _vm.chauffeurName
                        : tr('assignChauffeur'),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  items: [
                    DropdownMenuItem(value: '', child: Text(tr('none'))),
                    for (final c in _vm.chauffeurs)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text('${c.savedName} · ${ltr(c.phone)}'),
                      ),
                  ],
                  onChanged: _vm.selectChauffeur,
                ),
                const SizedBox(height: 16),
                PickerButton(
                  icon: Icons.place,
                  text: _labelled(
                    tr('pickupLocation'),
                    _vm.pickupLocation == null
                        ? null
                        : addressLabel(_vm.pickupLocation!.address),
                  ),
                  onTap: () => _pickLocation(isPickup: true),
                ),
                PickerButton(
                  icon: Icons.place,
                  text: _labelled(
                    tr('dropoffLocation'),
                    _vm.dropoffLocation == null
                        ? null
                        : addressLabel(_vm.dropoffLocation!.address),
                  ),
                  onTap: () => _pickLocation(isPickup: false),
                ),
                PickerButton(
                  icon: Icons.calendar_today,
                  text: _labelled(
                    tr('pickupDate'),
                    _formatDate(_vm.pickupDate),
                  ),
                  onTap: () => _pickDate(isPickup: true),
                ),
                PickerButton(
                  icon: Icons.calendar_today,
                  text: _labelled(
                    tr('returnDateLabel'),
                    _formatDate(_vm.returnDate),
                  ),
                  onTap: () => _pickDate(isPickup: false),
                ),
                if (_vm.days > 0 && _vm.pricePerDay > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'daySEgpEgp',
                      args: {
                        '_days': '${_vm.days}',
                        'toStringAsFixed': _vm.pricePerDay.toStringAsFixed(0),
                        'toStringAsFixed2': _vm.total.toStringAsFixed(0),
                      },
                    ),
                    style: const TextStyle(color: Colors.orange),
                  ),
                ],
                const SizedBox(height: 16),
                if (widget.bookingData['pickupVideo'] != null ||
                    widget.bookingData['returnVideo'] != null) ...[
                  Text(
                    tr('conditionVideos'),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ConditionVideoChips(
                    booking: widget.bookingData,
                    carName: _vm.carName,
                  ),
                  const SizedBox(height: 8),
                ],
                ExtraKmAdminPanel(
                  bookingId: widget.bookingId,
                  booking: widget.bookingData,
                ),
                const SizedBox(height: 12),
                PaymentInfoPanel(
                  method: (widget.bookingData['payment_method'] ?? 'N/A')
                      .toString(),
                  reference: (widget.bookingData['payment_reference'] ?? '')
                      .toString(),
                ),
                const SizedBox(height: 12),
                TrafficViolationsAdminPanel(
                  sourceType: TrafficViolationService.sourceBooking,
                  rentalId: widget.bookingId,
                  rentalData: widget.bookingData,
                ),
                const SizedBox(height: 12),
                ImmobilizerPanel(
                  immobilized: _vm.immobilized,
                  onChanged: _vm.isTogglingSecurity
                      ? null
                      : _toggleImmobilization,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UpdateTripLocationScreen(
                          bookingId: widget.bookingId,
                          bookingData: {
                            ...widget.bookingData,
                            if (_vm.pickupLocation case final place?)
                              'pickupLocation': place.toMap(),
                          },
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.gps_fixed, color: Colors.orange),
                  label: Text(
                    tr('updateLiveLocation'),
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.all(14),
                  ),
                  onPressed: _vm.isBusy ? null : _updateBooking,
                  child: _vm.isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          tr('updateBooking'),
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleImmobilization(bool value) async {
    try {
      await _vm.setImmobilized(value);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  static String? _formatDate(DateTime? date) =>
      date == null ? null : DateFormat('dd MMM yyyy').format(date);

  /// "Label" alone until a value is picked, then "Label: value".
  static String _labelled(String label, String? value) =>
      value == null || value.isEmpty ? label : '$label: $value';
}
