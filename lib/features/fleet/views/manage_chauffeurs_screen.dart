import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../models/chauffeur.dart';
import '../view_models/chauffeurs_view_model.dart';

/// Admin: chauffeurs, added and edited in a dialog.
class ManageChauffeursScreen extends StatelessWidget {
  const ManageChauffeursScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<ChauffeursViewModel>(
      create: ChauffeursViewModel.new,
      builder: (context, vm) => _ChauffeursView(vm: vm),
    );
  }
}

class _ChauffeursView extends StatelessWidget {
  const _ChauffeursView({required this.vm});

  final ChauffeursViewModel vm;

  Future<void> _delete(BuildContext context, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: Text(
          context.t('delete'),
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          context.t('cannotBeUndone'),
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              context.t('delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await vm.delete(id);
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  Future<void> _openForm(BuildContext context, {Chauffeur? chauffeur}) async {
    final id = chauffeur?.id;
    final name = TextEditingController(text: chauffeur?.savedName ?? '');
    final phone = TextEditingController(text: chauffeur?.phone ?? '');
    var active = chauffeur?.active ?? true;
    var saving = false;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) {
          return AlertDialog(
            backgroundColor: Colors.grey.shade900,
            title: Text(
              id == null ? context.t('add') : context.t('edit'),
              style: const TextStyle(color: Colors.white),
            ),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      validator: validateName,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: context.t('fullName'),
                        labelStyle: const TextStyle(color: Colors.white70),
                        errorStyle: darkErrorStyle,
                      ),
                    ),
                    TextFormField(
                      controller: phone,
                      validator: (v) => validatePhone(v, required: false),
                      inputFormatters: const [WesternDigitsFormatter()],
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: context.t('phone'),
                        labelStyle: const TextStyle(color: Colors.white70),
                        errorStyle: darkErrorStyle,
                      ),
                    ),
                    SwitchListTile(
                      title: Text(
                        context.t('active'),
                        style: const TextStyle(color: Colors.white70),
                      ),
                      value: active,
                      activeThumbColor: Colors.orange,
                      onChanged: (v) => setLocal(() => active = v),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(context.t('cancel')),
              ),
              TextButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        // Disabled while saving: no duplicate on double tap.
                        setLocal(() => saving = true);
                        try {
                          final saved = await vm.save(
                            id: id,
                            name: name.text,
                            phone: phone.text,
                            active: active,
                          );
                          if (!saved) {
                            setLocal(() => saving = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                  .showInfo(context.t('required'));
                            }
                            return;
                          }
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        } catch (e) {
                          if (!dialogContext.mounted) return;
                          setLocal(() => saving = false);
                          ScaffoldMessenger.of(dialogContext).showError(e);
                        }
                      },
                child: Text(
                  context.t('save'),
                  style: const TextStyle(color: Colors.orange),
                ),
              ),
            ],
          );
        },
      ),
    );
    // The controllers are not disposed here: the dialog's closing animation
    // still builds its TextFields after showDialog returns.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(context.t('chauffeursTitle')),
        backgroundColor: Colors.black,
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: context.t('addChauffeur'),
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.black),
        onPressed: () => _openForm(context),
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: Builder(
          builder: (context) {
            if (vm.error != null) {
              return ErrorView(error: vm.error, dark: true);
            }
            if (vm.isLoading) {
              return const SkeletonList(itemHeight: 88, dark: true);
            }
            final chauffeurs = vm.chauffeurs;
            if (chauffeurs.isEmpty) {
              return EmptyState(
                icon: Icons.badge_outlined,
                message: context.t('noChauffeurs'),
                dark: true,
              );
            }
            return ListCascade(
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  80 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                itemCount: chauffeurs.length,
                itemBuilder: (context, index) {
                  final chauffeur = chauffeurs[index];
                  final active = chauffeur.active;
                  return FadeSlideIn(
                    key: ValueKey(chauffeur.id),
                    index: index,
                    child: Card(
                      color: Colors.grey.shade900,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange.withValues(alpha: 0.2),
                          child: const Icon(Icons.person, color: Colors.orange),
                        ),
                        title: Text(
                          chauffeur.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${ltr(chauffeur.phone)}${active ? '' : ' · ${tr('inactive')}'}',
                          style: TextStyle(color: Colors.grey.shade400),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: context.t('edit'),
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () =>
                                  _openForm(context, chauffeur: chauffeur),
                            ),
                            IconButton(
                              tooltip: context.t('delete'),
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _delete(context, chauffeur.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
