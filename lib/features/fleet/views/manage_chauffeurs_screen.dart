import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../models/chauffeur.dart';
import '../view_models/chauffeurs_view_model.dart';
import '../widgets/chauffeur_form_dialog.dart';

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
    if (!await confirmDelete(context)) return;
    try {
      await vm.delete(id);
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showError(e);
    }
  }

  Future<void> _openForm(BuildContext context, {Chauffeur? chauffeur}) =>
      showDialog<void>(
        context: context,
        builder: (_) => ChauffeurFormDialog(vm: vm, chauffeur: chauffeur),
      );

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
