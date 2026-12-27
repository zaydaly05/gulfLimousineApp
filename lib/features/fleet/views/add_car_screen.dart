import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/image_decode.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../view_models/car_form_view_model.dart';
import '../widgets/fleet_colors_editor.dart';

class AddCarScreen extends StatefulWidget {
  const AddCarScreen({super.key});

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController name = TextEditingController();
  final TextEditingController nameAr = TextEditingController();
  final TextEditingController brand = TextEditingController();
  final TextEditingController price = TextEditingController();
  final TextEditingController seats = TextEditingController();

  final _vm = CarFormViewModel();

  @override
  void dispose() {
    _vm.dispose();
    name.dispose();
    nameAr.dispose();
    brand.dispose();
    price.dispose();
    seats.dispose();
    super.dispose();
  }

  /// Price per day: a positive number (a typo like "1,500" or "abc" used to
  /// reach double.parse and fail the save with a generic error).
  static String? _validatePrice(String? v) {
    return parsePositiveAmount(v) == null ? tr('enterAValidPricePer') : null;
  }

  static String? _validateSeats(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return n == null || n <= 0 || n > 60 ? tr('enterValidSeats') : null;
  }

  Future<void> _addCar() async {
    if (!_formKey.currentState!.validate()) return;
    final problem = _vm.problem();
    if (problem != null) {
      ScaffoldMessenger.of(context).showInfo(problem);
      return;
    }
    try {
      await _vm.save(
        name: name.text,
        nameAr: nameAr.text,
        brand: brand.text,
        price: double.parse(price.text.trim()), // validated
        seats: int.parse(seats.text.trim()), // validated
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSuccess(tr('carAddedSuccessfully'));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  Future<void> _uploadImage() async {
    try {
      if (await _vm.uploadImage() == true && mounted) {
        ScaffoldMessenger.of(context)
            .showSuccess(tr('imageUploadedSuccessfully'));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showError(e, title: tr('uploadFailed'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(tr('addCarTitle')),
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              // Not a lazy list: a field scrolled out of view must still be
              // validated on save.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: cascadeIn([
                  /// 🖼 IMAGE UPLOAD
                  Semantics(
                    button: true,
                    label: tr('uploadCarImage'),
                    child: GestureDetector(
                      onTap: _uploadImage,
                      child: Container(
                        height: 180,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade800,
                          borderRadius: BorderRadius.circular(16),
                          image: _vm.imageUrl != null
                              ? DecorationImage(
                                  image: ResizeImage(
                                    NetworkImage(_vm.imageUrl!),
                                    width: screenDecodeWidth(context),
                                  ),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _vm.imageUrl == null
                            ? const Center(
                                child: Icon(
                                  Icons.add_a_photo,
                                  size: 50,
                                  color: Colors.white70,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  _input(tr('carName'), name),
                  _input(tr('carNameArOptional'), nameAr, required: false),
                  _input(tr('brand'), brand),
                  _input(
                    tr('pricePerDay'),
                    price,
                    type: const TextInputType.numberWithOptions(decimal: true),
                    validator: _validatePrice,
                  ),
                  _input(
                    tr('numberOfSeats'),
                    seats,
                    type: TextInputType.number,
                    validator: _validateSeats,
                  ),

                  const SizedBox(height: 10),
                  Text(tr('fuelType'), style: TextStyle(color: Colors.white)),
                  const SizedBox(height: 5),

                  DropdownButtonFormField<String>(
                    initialValue: _vm.fuelType,
                    dropdownColor: Colors.grey.shade900,
                    style: const TextStyle(color: Colors.white),
                    items: ["Petrol", "Diesel", "Electric"]
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(fuelLabel(e)),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => _vm.setFuelType(val!),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade800,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  FleetColorsEditor(
                    initial: const [],
                    onChanged: (colors) => _vm.colors = colors,
                  ),

                  const SizedBox(height: 20),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.all(14),
                    ),
                    onPressed: _vm.isBusy ? null : _addCar,
                    child: _vm.isBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(tr('addCar')),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _input(
    String label,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
    bool required = true,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        // Phone numbers and emails read left to right in Arabic too.
        textDirection:
            type == TextInputType.phone || type == TextInputType.emailAddress
            ? TextDirection.ltr
            : null,
        inputFormatters: type == TextInputType.text
            ? null
            : const [WesternDigitsFormatter()],
        validator:
            validator ??
            (v) => required && (v ?? '').trim().isEmpty ? tr('required') : null,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          errorStyle: darkErrorStyle,
          filled: true,
          fillColor: Colors.grey.shade800,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Colors.orange),
          ),
        ),
      ),
    );
  }
}
