import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../../../core/widgets/network_photo.dart';
import '../view_models/car_form_view_model.dart';
import '../widgets/fleet_colors_editor.dart';

class EditCarScreen extends StatefulWidget {
  final String carId;
  final Map<String, dynamic> carData;

  const EditCarScreen({super.key, required this.carId, required this.carData});

  @override
  State<EditCarScreen> createState() => _EditCarScreenState();
}

class _EditCarScreenState extends State<EditCarScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nameController;
  late TextEditingController nameArController;
  late TextEditingController brandController;
  late TextEditingController priceController;

  late final _vm = CarFormViewModel(
    carId: widget.carId,
    initial: widget.carData,
  );

  @override
  void initState() {
    super.initState();

    final data = widget.carData;
    nameController = TextEditingController(text: data['name']?.toString());
    nameArController = TextEditingController(
      text: data['name_ar']?.toString() ?? '',
    );
    brandController = TextEditingController(text: data['brand']?.toString());
    priceController = TextEditingController(
      text: data['price_per_day']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    nameController.dispose();
    nameArController.dispose();
    brandController.dispose();
    priceController.dispose();
    super.dispose();
  }

  Future<void> _replaceImage() async {
    try {
      await _vm.uploadImage();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showError(e, title: tr('uploadFailed'));
      }
    }
  }

  Future<void> _updateCar() async {
    if (_vm.isBusy) return;
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showInfo(tr('checkHighlightedFields'));
      return;
    }
    final price = parsePositiveAmount(priceController.text)!; // validated
    final problem = _vm.problem();
    if (problem != null) {
      ScaffoldMessenger.of(context).showInfo(problem);
      return;
    }
    try {
      await _vm.save(
        name: nameController.text,
        nameAr: nameArController.text,
        brand: brandController.text,
        price: price,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(tr('editCarTitle')),
        backgroundColor: Colors.black,
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  // Not a lazy list: a field scrolled out of view must still be
                  // validated on save.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: cascadeIn([
                      /// IMAGE PREVIEW
                      if (_vm.imageUrl?.isNotEmpty ?? false)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: NetworkPhoto(
                            url: _vm.imageUrl,
                            height: 180,
                            fallback: Container(
                              height: 180,
                              color: Colors.grey.shade900,
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          height: 180,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade900,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.directions_car,
                            color: Colors.orange,
                            size: 80,
                          ),
                        ),

                      const SizedBox(height: 12),

                      ElevatedButton(
                        onPressed: _replaceImage,
                        child: Text(tr('replaceImage')),
                      ),

                      const SizedBox(height: 20),

                      buildTextField(nameController, tr('carName')),
                      buildTextField(
                        nameArController,
                        tr('carNameArOptional'),
                        required: false,
                      ),
                      buildTextField(brandController, tr('brand')),
                      buildTextField(
                        priceController,
                        tr('pricePerDay'),
                        isNumber: true,
                      ),

                      FleetColorsEditor(
                        initial: _vm.colors,
                        onChanged: (colors) => _vm.colors = colors,
                      ),

                      const SizedBox(height: 20),

                      ElevatedButton(
                        onPressed: _updateCar,
                        child: Text(tr('updateCar')),
                      ),
                    ]),
                  ),
                ),
              ),
            ),

            if (_vm.isBusy)
              Container(
                color: Colors.black.withValues(alpha: 0.6),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.orange),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget buildTextField(
    TextEditingController controller,
    String label, {
    bool isNumber = false,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        inputFormatters: isNumber ? const [WesternDigitsFormatter()] : null,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (v) {
          if (isNumber) {
            return parsePositiveAmount(v) == null
                ? tr('enterAValidPricePer')
                : null;
          }
          return required && (v ?? '').trim().isEmpty ? tr('required') : null;
        },
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          errorStyle: darkErrorStyle,
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.grey.shade700),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.orange),
          ),
        ),
      ),
    );
  }
}
