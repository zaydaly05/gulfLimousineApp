import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/auth_repository.dart';
import '../../../data/car_repository.dart';
import '../../../core/l10n/locale_service.dart';
import '../services/complimentary_rental_service.dart';
import '../../bookings/utils/rental_dates.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../../../core/motion/motion.dart';

class AddComplimentaryRentalScreen extends StatefulWidget {
  const AddComplimentaryRentalScreen({super.key});

  @override
  State<AddComplimentaryRentalScreen> createState() =>
      _AddComplimentaryRentalScreenState();
}

class _AddComplimentaryRentalScreenState
    extends State<AddComplimentaryRentalScreen> {
  final _formKey = GlobalKey<FormState>();
  // Created once, not in build(): rebuilding it on every setState would
  // reopen the Firestore listener and flash the loading spinner.
  final _carsStream = CarRepository.instance.watchAll();
  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final notes = TextEditingController();

  String reason = 'gift';
  String? selectedCarId;
  String selectedCarName = '';
  String selectedBrand = '';
  double pricePerDay = 0;
  DateTime? startDate;
  DateTime? endDate;
  bool _isLoading = false;

  static const _reasons = ['gift', 'complimentary', 'courtesy', 'vip'];

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    email.dispose();
    notes.dispose();
    super.dispose();
  }

  int get _days {
    if (startDate == null || endDate == null) return 0;
    return RentalDates.rentalDays(startDate!, endDate!);
  }

  double get _total => pricePerDay * _days;

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (startDate ?? DateTime.now())
        : (endDate ?? startDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2035),
      initialDate: initial.isBefore(DateTime.now()) ? DateTime.now() : initial,
    );
    if (picked == null) return;

    setState(() {
      if (isStart) {
        startDate = picked;
        if (endDate != null && endDate!.isBefore(picked)) {
          endDate = picked.add(const Duration(days: 1));
        }
      } else {
        endDate = picked;
      }
    });
  }

  void _applyDuration(int days) {
    final start = startDate ?? DateTime.now();
    setState(() {
      startDate = DateTime(start.year, start.month, start.day);
      // Pickup day counts, so "1 day" ends on the start date.
      endDate = RentalDates.returnDateFor(startDate!, days);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedCarId == null || selectedCarName.isEmpty) {
      ScaffoldMessenger.of(context).showError(tr('pleaseSelectACar'));
      return;
    }

    if (startDate == null || endDate == null) {
      ScaffoldMessenger.of(context).showError(tr('pleaseSelectStartAndReturn'));
      return;
    }

    if (endDate!.isBefore(startDate!)) {
      ScaffoldMessenger.of(context).showError(tr('returnDateMustBeAfter'));
      return;
    }

    try {
      setState(() => _isLoading = true);
      final admin = AuthRepository.instance.currentUser;

      await ComplimentaryRentalService.grant({
        'recipientName': name.text.trim(),
        'phone': phone.text.trim(),
        'email': email.text.trim(),
        'notes': notes.text.trim(),
        'reason': reason,
        'car_id': selectedCarId,
        'car_name': selectedCarName,
        'carName': selectedCarName,
        'brand': selectedBrand,
        'startDate': Timestamp.fromDate(startDate!),
        'endDate': Timestamp.fromDate(endDate!),
        'pickupDate': Timestamp.fromDate(startDate!),
        'returnDate': Timestamp.fromDate(endDate!),
        'days': _days,
        'price_per_day': pricePerDay,
        'total_amount': _total,
        'gifted_value': _total,
        'status': 'active',
        'amount': 0,
        'charged': false,
        'payment_method': 'complimentary',
        'createdBy': admin?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSuccess(tr('carGrantedItIsHidden'));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(tr('grantComplimentaryCar2')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: cascadeIn([
            Text(
              tr('useThisWhenTheOwner'),
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            DarkTextFormField(name, tr('recipientName')),
            DarkTextFormField(
              phone,
              tr('phone'),
              type: TextInputType.phone,
              required: false,
            ),
            DarkTextFormField(
              email,
              tr('email'),
              type: TextInputType.emailAddress,
              required: false,
            ),
            DropdownButtonFormField<String>(
              initialValue: reason,
              dropdownColor: Colors.grey.shade900,
              style: const TextStyle(color: Colors.white),
              decoration: darkInputDecoration(tr('reason')),
              items: _reasons
                  .map(
                    (r) => DropdownMenuItem(
                      value: r,
                      child: Text(giftReasonLabel(r)),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => reason = v);
              },
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot>(
              stream: _carsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final cars = snapshot.data?.docs ?? [];
                if (cars.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      tr('noCarsInTheFleet'),
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  );
                }

                return DropdownButtonFormField<String>(
                  initialValue: selectedCarId,
                  dropdownColor: Colors.grey.shade900,
                  style: const TextStyle(color: Colors.white),
                  decoration: darkInputDecoration(tr('carFallback')),
                  hint: Text(
                    tr('selectCar'),
                    style: TextStyle(color: Colors.white70),
                  ),
                  items: cars.map((doc) {
                    final car = doc.data() as Map<String, dynamic>;
                    final carName = (car['name'] ?? tr('carFallback'))
                        .toString();
                    final brand = (car['brand'] ?? '').toString();
                    final available = car['available'] != false;
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text(
                        '$brand $carName · ${tr('egpPerDay', args: {'amount': ((car['price_per_day'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)})}${available ? '' : ' ${tr('currentlyOut')}'}'
                            .trim(),
                      ),
                    );
                  }).toList(),
                  validator: (v) => v == null ? tr('required') : null,
                  onChanged: (id) {
                    if (id == null) return;
                    final doc = cars.firstWhere((c) => c.id == id);
                    final car = doc.data() as Map<String, dynamic>;
                    setState(() {
                      selectedCarId = id;
                      selectedCarName = (car['name'] ?? tr('carFallback'))
                          .toString();
                      selectedBrand = (car['brand'] ?? '').toString();
                      pricePerDay =
                          (car['price_per_day'] as num?)?.toDouble() ?? 0;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),
            Text(tr('howLong'), style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(tr('oneDay'), 1),
                _chip(tr('threeDays'), 3),
                _chip(tr('oneWeek'), 7),
                _chip(tr('twoWeeks'), 14),
                _chip(tr('oneMonth'), 30),
              ],
            ),
            const SizedBox(height: 12),
            _dateButton(
              tr('selectStartDate'),
              startDate,
              () => _pickDate(isStart: true),
            ),
            _dateButton(
              tr('selectReturnDate'),
              endDate,
              () => _pickDate(isStart: false),
            ),
            if (_days > 0 && pricePerDay > 0)
              Text(
                tr(
                  'daySEgpEgpGifted',
                  args: {
                    '_days': '$_days',
                    'toStringAsFixed': pricePerDay.toStringAsFixed(0),
                    'toStringAsFixed2': _total.toStringAsFixed(0),
                  },
                ),
                style: const TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.w600,
                ),
              )
            else if (_days > 0)
              Text(
                tr('daySGiftValueWill', args: {'_days': '$_days'}),
                style: const TextStyle(color: Colors.orange),
              ),
            const SizedBox(height: 12),
            DarkTextFormField(notes, tr('internalNote'), required: false),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.all(14),
              ),
              onPressed: _isLoading ? null : _save,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : Text(tr('grantCar'), style: TextStyle(color: Colors.white)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String label, int days) {
    return ActionChip(
      label: Text(label),
      backgroundColor: Colors.grey.shade900,
      labelStyle: const TextStyle(color: Colors.white),
      side: const BorderSide(color: Colors.orange),
      onPressed: () => _applyDuration(days),
    );
  }

  Widget _dateButton(String label, DateTime? date, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.grey.shade700),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 18, color: Colors.orange),
            const SizedBox(width: 10),
            Text(date == null ? label : DateFormat('dd MMM yyyy').format(date)),
          ],
        ),
      ),
    );
  }
}
