import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../services/km_billing_service.dart';
import '../view_models/odometer_view_model.dart';

enum OdometerCaptureMode { start, end }

class OdometerCaptureScreen extends StatefulWidget {
  final String bookingId;
  final Map<String, dynamic> bookingData;
  final OdometerCaptureMode mode;

  const OdometerCaptureScreen({
    super.key,
    required this.bookingId,
    required this.bookingData,
    required this.mode,
  });

  @override
  State<OdometerCaptureScreen> createState() => _OdometerCaptureScreenState();
}

class _OdometerCaptureScreenState extends State<OdometerCaptureScreen> {
  final _kmController = TextEditingController();
  final _picker = ImagePicker();
  late final _vm = OdometerViewModel(
    widget.bookingId,
    widget.bookingData,
    isStart: _isStart,
  );

  bool get _isStart => widget.mode == OdometerCaptureMode.start;

  String get _title =>
      _isStart ? tr('recordPickupOdometer') : tr('recordReturnOdometer');

  @override
  void dispose() {
    _vm.dispose();
    _kmController.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto(ImageSource source) async {
    _vm.error = null;
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (image == null) return;
    final detected = await _vm.setPhoto(await image.readAsBytes());
    if (!mounted) return;
    if (detected != null) {
      _kmController.text = detected.toString();
    } else {
      ScaffoldMessenger.of(context)
          .showInfo(tr('couldNotReadOdometerAutomatically'));
    }
  }

  void _showCaptureOptions() {
    unawaited(
      showModalBottomSheet(
        context: context,
        builder: (_) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: Text(tr('takePhoto2')),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(_capturePhoto(ImageSource.camera));
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(tr('chooseFromGallery')),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(_capturePhoto(ImageSource.gallery));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (await _vm.submit(_kmController.text) && mounted) {
      Navigator.pop(context, true);
    }
  }

  Widget _buildBillingPreview() {
    if (_isStart) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          tr(
            'allowanceKmKmDayS',
            args: {
              'allowedKm': '${KmBillingService.allowedKm(_vm.rentalDays)}',
              'kmPerDay': '${KmBillingService.kmPerDay}',
              '_rentalDays': '${_vm.rentalDays}',
              'toStringAsFixed': KmBillingService.extraKmRateEgp
                  .toStringAsFixed(0),
            },
          ),
          style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
        ),
      );
    }

    final preview = _vm.billingFor(_kmController.text);
    if (preview == null) return const SizedBox.shrink();
    final (:billing, :base, :finalAmount) = preview;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: billing.extraKm > 0
            ? Colors.orange.shade50
            : Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('drivenKm', args: {'drivenKm': '${billing.drivenKm}'})),
          Text(tr('allowedKm', args: {'allowedKm': '${billing.allowedKm}'})),
          Text(
            tr(
              'extraKmEgpEgp',
              args: {
                'extraKm': '${billing.extraKm}',
                'toStringAsFixed': KmBillingService.extraKmRateEgp
                    .toStringAsFixed(0),
                'toStringAsFixed2': billing.extraKmChargeEgp.toStringAsFixed(0),
              },
            ),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: billing.extraKm > 0
                  ? Colors.orange.shade900
                  : Colors.green.shade900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'finalTotalEgpBaseEgp',
              args: {
                'toStringAsFixed': finalAmount.toStringAsFixed(0),
                'toStringAsFixed1': base.toStringAsFixed(0),
              },
            ),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: EntranceCascade(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isStart
                    ? tr('photoOdometerReceive')
                    : tr('photoOdometerReturn'),
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              Semantics(
                button: true,
                label: tr('captureOdometerPhoto'),
                child: GestureDetector(
                  onTap: _vm.isBusy ? null : _showCaptureOptions,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade400),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _vm.photo != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                _vm.photo!,
                                fit: BoxFit.cover,
                                excludeFromSemantics: true,
                              ),
                              if (_vm.isReadingPhoto)
                                Container(
                                  color: Colors.black45,
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          tr('readingOdometer'),
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.speed,
                                size: 48,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tr('tapToCaptureOdometerPhoto'),
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _kmController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  const WesternDigitsFormatter(),
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(7),
                ],
                decoration: InputDecoration(
                  labelText: tr('odometerReadingKm'),
                  hintText: _isStart ? 'e.g. 45230' : 'e.g. 45450',
                  border: const OutlineInputBorder(),
                  suffixText: 'km',
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (!_isStart && _vm.startKm != null) ...[
                const SizedBox(height: 8),
                Text(
                  tr('pickupReadingKm', args: {'_startKm': '${_vm.startKm}'}),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
              const SizedBox(height: 12),
              _buildBillingPreview(),
              if (_vm.error != null) ...[
                const SizedBox(height: 12),
                Text(_vm.error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _vm.isBusy ? null : _submit,
                icon: _vm.isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_isStart ? Icons.login : Icons.logout),
                label: Text(
                  _isStart ? tr('confirmPickupKm') : tr('confirmReturnKm'),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
