import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../services/auth_navigation.dart';
import '../view_models/complete_profile_view_model.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();

  final _vm = CompleteProfileViewModel();
  final _picker = ImagePicker();

  @override
  void dispose() {
    _vm.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isNationalId) async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (image == null) return;
    _vm.setImage(nationalId: isNationalId, bytes: await image.readAsBytes());
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_vm.hasBothImages) {
      ScaffoldMessenger.of(context).showInfo(tr('pleaseUploadBothIdAnd'));
      return;
    }
    try {
      await _vm.submit(
        nationalId: _nationalIdController.text,
        phone: _phoneController.text,
      );
      if (!mounted) return;
      await AuthNavigation.goToRoleHome(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('completeYourProfile')),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.orange,
          foregroundColor: Colors.black,
        ),
        body: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => SingleChildScrollView(
            padding: EdgeInsets.all(24).withSafeBottom(context),
            child: Form(
              key: _formKey,
              child: EntranceCascade(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr('weNeedAFewMore'),
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: _inputDecoration(
                      tr('phoneNumber'),
                      Icons.phone,
                    ),
                    inputFormatters: const [WesternDigitsFormatter()],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: validatePhone,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nationalIdController,
                    textDirection: TextDirection.ltr,
                    decoration: _inputDecoration(
                      tr('nationalIdNumber'),
                      Icons.badge,
                    ),
                    inputFormatters: const [WesternDigitsFormatter()],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: validateNationalId,
                  ),
                  const SizedBox(height: 16),
                  _imagePickerTile(
                    tr('nationalIdPhoto'),
                    _vm.nationalIdImage,
                    () => _pickImage(true),
                  ),
                  const SizedBox(height: 16),
                  _imagePickerTile(
                    tr('driverLicensePhoto'),
                    _vm.licenseIdImage,
                    () => _pickImage(false),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _vm.isBusy ? null : _submit,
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
                            tr('completeRegistration'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _vm.isBusy
                        ? null
                        : () => AuthNavigation.signOut(context),
                    child: Text(
                      tr('cancelLogout'),
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.orange),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _imagePickerTile(String label, Uint8List? image, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: image != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        excludeFromSemantics: true,
                        image,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                          Text(
                            tr('tapToUploadImage'),
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
