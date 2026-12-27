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
                  DarkTextFormField(
                    name,
                    tr('fullName'),
                    filled: true,
                    validator: validateName,
                  ),
                  DarkTextFormField(
                    email,
                    tr('email'),
                    filled: true,
                    type: TextInputType.emailAddress,
                  ),
                  DarkTextFormField(
                    phone,
                    tr('phoneNumber'),
                    filled: true,
                    type: TextInputType.phone,
                  ),

                  const SizedBox(height: 10),

                  Text(
                    tr('userRole'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 5),

                  DarkDropdownField(
                    value: _vm.role,
                    options: {
                      for (final role in AddUserViewModel.roles)
                        role: roleLabel(role),
                    },
                    decoration: darkFilledDecoration(),
                    onChanged: (role) => _vm.role = role,
                  ),

                  const SizedBox(height: 20),

                  DarkSubmitButton(
                    label: tr('createUser'),
                    busy: _vm.isBusy,
                    onPressed: _createUser,
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
