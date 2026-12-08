import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../utils/rental_dates.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../services/booking_service.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/errors/friendly_error.dart';
import '../../../data/car_repository.dart';
import '../../../core/motion/motion.dart';

class NewBookingScreen extends StatefulWidget {
  const NewBookingScreen({super.key});

  @override
  State<NewBookingScreen> createState() => _NewBookingScreenState();
}

class _NewBookingScreenState extends State<NewBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  // Created once, not in build(): rebuilding it on every setState would
  // reopen the Firestore listener and flash the loading spinner.
  final _carsStream = CarRepository.instance.watchAll();

  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();

  String? selectedCarId;
  String selectedCarName = '';
  String selectedBrand = '';
  double pricePerDay = 0;
  String status = 'pending';

  DateTime? pickupDate;
  DateTime? returnDate;
  bool _isLoading = false;

  static const _statuses = ['pending', 'confirmed', 'completed', 'cancelled'];

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  int get _days {
    if (pickupDate == null || returnDate == null) return 0;
    return RentalDates.rentalDays(pickupDate!, returnDate!);
  }

  double get _total => pricePerDay * _days;

  Future<void> _createBooking() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedCarId == null || selectedCarName.isEmpty) {
      ScaffoldMessenger.of(context).showError(tr('pleaseSelectACar'));
      return;
    }

    if (pickupDate == null || returnDate == null) {
      ScaffoldMessenger.of(context).showError(tr('selectPickupReturnDates'));
      return;
    }

    if (returnDate!.isBefore(pickupDate!)) {
      ScaffoldMessenger.of(context).showError(tr('returnAfterPickup'));
      return;
    }

    try {
      setState(() => _isLoading = true);

      await BookingService.adminCreateBooking({
        'customerName': name.text.trim(),
        'userName': name.text.trim(),
        'user_email': email.text.trim(),
        'phone': phone.text.trim(),
        'car_id': selectedCarId,
        'car_name': selectedCarName,
        'carName': selectedCarName,
        'brand': selectedBrand,
        'pickupDate': Timestamp.fromDate(pickupDate!),
        'returnDate': Timestamp.fromDate(returnDate!),
        'startDate': Timestamp.fromDate(pickupDate!),
        'days': _days,
        'price_per_day': pricePerDay,
        'total_amount': _total,
        'status': status,
        'payment_method': 'admin',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSuccess(tr('bookingCreatedSuccessfully'));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickDate({required bool isPickup}) async {
    final initial = isPickup
        ? (pickupDate ?? DateTime.now())
        : (returnDate ?? pickupDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2035),
      initialDate: initial.isBefore(DateTime.now()) ? DateTime.now() : initial,
    );
    if (picked == null) return;

    setState(() {
      if (isPickup) {
        pickupDate = picked;
        if (returnDate != null && returnDate!.isBefore(picked)) {
          returnDate = picked.add(const Duration(days: 1));
        }
      } else {
        returnDate = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(tr('newBooking')),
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
            DarkTextFormField(name, tr('customerName')),
            DarkTextFormField(
              email,
              tr('email'),
              type: TextInputType.emailAddress,
              required: false,
            ),
            DarkTextFormField(
              phone,
              tr('phoneNumber'),
              type: TextInputType.phone,
              required: false,
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: _carsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  // Inline: this sits inside the form's column.
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      friendlyError(snapshot.error),
                      style: TextStyle(color: Colors.red.shade300),
                    ),
                  );
                }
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
                      tr('noCarsAvailableAddA'),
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
                    final price =
                        (car['price_per_day'] as num?)?.toDouble() ?? 0;
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text(
                        '$brand $carName · ${tr('egpPerDay', args: {'amount': price.toStringAsFixed(0)})}'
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
            DropdownButtonFormField<String>(
              initialValue: status,
              dropdownColor: Colors.grey.shade900,
              style: const TextStyle(color: Colors.white),
              decoration: darkInputDecoration(tr('status')),
              items: _statuses
                  .map(
                    (s) =>
                        DropdownMenuItem(value: s, child: Text(statusLabel(s))),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => status = v);
              },
            ),
            const SizedBox(height: 16),
            _dateButton(
              tr('selectPickupDate'),
              pickupDate,
              () => _pickDate(isPickup: true),
            ),
            _dateButton(
              tr('selectReturnDate'),
              returnDate,
              () => _pickDate(isPickup: false),
            ),
            if (_days > 0 && pricePerDay > 0) ...[
              const SizedBox(height: 8),
              Text(
                tr(
                  'daySEgpEgp',
                  args: {
                    '_days': '$_days',
                    'toStringAsFixed': pricePerDay.toStringAsFixed(0),
                    'toStringAsFixed2': _total.toStringAsFixed(0),
                  },
                ),
                style: const TextStyle(color: Colors.orange),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.all(14),
              ),
              onPressed: _isLoading ? null : _createBooking,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : Text(
                      tr('confirmBooking'),
                      style: TextStyle(color: Colors.white),
                    ),
            ),
          ]),
        ),
      ),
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
