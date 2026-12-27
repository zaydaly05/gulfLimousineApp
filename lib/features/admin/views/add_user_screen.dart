import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../view_models/add_user_view_model.dart';

/// Admin: creates an account for someone else.
class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();

  final _vm = AddUserViewModel();

  @override
  void dispose() {
    _vm.dispose();
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> _createUser() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await _vm.create(name: name.text, email: email.text, phone: phone.text);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSuccess(tr('userCreatedALinkTo'));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: Text(tr('addUser'))),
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
                  _input(tr('fullName'), name, validator: validateName),
                  _input(
                    tr('email'),
                    email,
                    type: TextInputType.emailAddress,
                    validator: validateEmail,
                  ),
                  _input(
                    tr('phoneNumber'),
                    phone,
                    type: TextInputType.phone,
                    validator: validatePhone,
                  ),

                  const SizedBox(height: 10),

                  Text(tr('userRole'), style: TextStyle(color: Colors.white)),
                  const SizedBox(height: 5),

                  DropdownButtonFormField<String>(
                    initialValue: _vm.role,
                    dropdownColor: Colors.grey.shade900,
                    style: const TextStyle(color: Colors.white),
                    items: AddUserViewModel.roles
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(roleLabel(e)),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => _vm.role = val!,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade800,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.all(14),
                    ),
                    onPressed: _vm.isBusy ? null : _createUser,
                    child: _vm.isBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(tr('createUser')),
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
    required FormFieldValidator<String> validator,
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
        inputFormatters: type == TextInputType.phone
            ? const [WesternDigitsFormatter()]
            : null,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: validator,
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
