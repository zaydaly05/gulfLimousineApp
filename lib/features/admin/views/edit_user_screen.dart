import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../view_models/edit_user_view_model.dart';

class EditUserScreen extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const EditUserScreen({
    super.key,
    required this.userId,
    required this.userData,
  });

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  late final _vm = EditUserViewModel(
    userId: widget.userId,
    data: widget.userData,
  );
  late final nameController = TextEditingController(text: _vm.initialName);
  late final emailController = TextEditingController(text: _vm.initialEmail);
  late final phoneController = TextEditingController(text: _vm.initialPhone);

  @override
  void dispose() {
    _vm.dispose();
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> updateUser() async {
    try {
      await _vm.save(
        name: nameController.text,
        email: emailController.text,
        phone: phoneController.text,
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
        title: Text(tr('editUserTitle')),
        backgroundColor: Colors.black,
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => SingleChildScrollView(
          padding: EdgeInsets.all(16).withSafeBottom(context),
          child: Column(
            // Full-width button, like the other admin forms.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cascadeIn([
              buildField(nameController, tr('name')),
              buildField(emailController, tr('email'), ltr: true),
              buildField(phoneController, tr('phoneNumber'), ltr: true),
              DropdownButtonFormField<String>(
                initialValue: _vm.role,
                dropdownColor: Colors.grey.shade900,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration(tr('role')),
                items: EditUserViewModel.roles
                    .map(
                      (r) =>
                          DropdownMenuItem(value: r, child: Text(roleLabel(r))),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) _vm.role = v;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _vm.isBusy ? null : updateUser,
                child: _vm.isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(tr('updateUser')),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey.shade700),
      ),
    );
  }

  Widget buildField(
    TextEditingController controller,
    String label, {
    bool ltr = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        textDirection: ltr ? TextDirection.ltr : null,
        style: const TextStyle(color: Colors.white),
        decoration: _decoration(label),
      ),
    );
  }
}
