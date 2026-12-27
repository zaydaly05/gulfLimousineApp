import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../models/chauffeur.dart';
import '../view_models/chauffeurs_view_model.dart';

/// Adds a chauffeur, or edits [chauffeur].
class ChauffeurFormDialog extends StatefulWidget {
  const ChauffeurFormDialog({super.key, required this.vm, this.chauffeur});

  final ChauffeursViewModel vm;
  final Chauffeur? chauffeur;

  @override
  State<ChauffeurFormDialog> createState() => _ChauffeurFormDialogState();
}

class _ChauffeurFormDialogState extends State<ChauffeurFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.chauffeur?.savedName);
  late final _phone = TextEditingController(text: widget.chauffeur?.phone);
  late bool _active = widget.chauffeur?.active ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    // Disabled while saving: no duplicate on double tap.
    setState(() => _saving = true);
    try {
      final saved = await widget.vm.save(
        id: widget.chauffeur?.id,
        name: _name.text,
        phone: _phone.text,
        active: _active,
      );
      if (!mounted) return;
      if (saved) {
        Navigator.pop(context);
        return;
      }
      ScaffoldMessenger.of(context).showInfo(context.t('required'));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showError(e);
    }
    setState(() => _saving = false);
  }

  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    errorStyle: darkErrorStyle,
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey.shade900,
      title: Text(
        context.t(widget.chauffeur == null ? 'add' : 'edit'),
        style: const TextStyle(color: Colors.white),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                validator: validateName,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration(context.t('fullName')),
              ),
              TextFormField(
                controller: _phone,
                validator: (v) => validatePhone(v, required: false),
                inputFormatters: const [WesternDigitsFormatter()],
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: _decoration(context.t('phone')),
              ),
              SwitchListTile(
                title: Text(
                  context.t('active'),
                  style: const TextStyle(color: Colors.white70),
                ),
                value: _active,
                activeThumbColor: Colors.orange,
                onChanged: (value) => setState(() => _active = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.t('cancel')),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(
            context.t('save'),
            style: const TextStyle(color: Colors.orange),
          ),
        ),
      ],
    );
  }
}
