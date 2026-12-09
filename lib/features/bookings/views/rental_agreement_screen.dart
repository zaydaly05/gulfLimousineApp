import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../services/booking_service.dart';
import '../view_models/rental_agreement_view_model.dart';

class RentalAgreementScreen extends StatefulWidget {
  final String? bookingId;
  final Map<String, dynamic>? bookingData;
  final RentalDetails? rentalDetails;

  const RentalAgreementScreen({
    super.key,
    this.bookingId,
    this.bookingData,
    this.rentalDetails,
  });

  @override
  State<RentalAgreementScreen> createState() => _RentalAgreementScreenState();
}

class _RentalAgreementScreenState extends State<RentalAgreementScreen> {
  late final _vm = RentalAgreementViewModel(widget.bookingId);

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _sign() async {
    try {
      final result = await _vm.sign();
      if (result != null && mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    String carName = tr('carFallback');
    if (widget.bookingData != null) {
      carName =
          widget.bookingData!['carName'] ??
          widget.bookingData!['car_name'] ??
          tr('carFallback');
    } else if (widget.rentalDetails != null) {
      carName = widget.rentalDetails!.carName;
    }

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(tr('rentalAgreement')),
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(20).withSafeBottom(context),
          child: EntranceCascade(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('rentalTermsConditions'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(
                  tr('t1UseOfVehicleThe', args: {'carName': carName}),
                  style: TextStyle(height: 1.5, color: Colors.grey.shade800),
                ),
              ),
              const SizedBox(height: 20),
              CheckboxListTile(
                value: _vm.accepted,
                onChanged: (v) => _vm.accepted = v ?? false,
                title: Text(
                  tr('iHaveReadAndAgree'),
                  style: TextStyle(fontSize: 13),
                ),
                activeColor: Colors.orange,
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _vm.accepted && !_vm.isBusy ? _sign : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _vm.isBusy
                    ? const CircularProgressIndicator(color: Colors.black)
                    : Text(
                        tr('signStartRental'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
