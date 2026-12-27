import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/manage_users_view_model.dart';
import '../widgets/user_card.dart';
import 'add_user_screen.dart';

/// Admin: every user, newest first, with edit and delete.
class ManageUsersScreen extends StatelessWidget {
  const ManageUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(context.t('manageUsersTitle')),
        backgroundColor: Colors.black,
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: context.t('addUser'),
        backgroundColor: Colors.orange,
        child: const Icon(Icons.person_add, color: Colors.black),
        onPressed: () => openPage(context, const AddUserScreen()),
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: ViewModelBuilder<ManageUsersViewModel>(
          create: ManageUsersViewModel.new,
          builder: (context, vm) => _UserList(vm: vm),
        ),
      ),
    );
  }
}

class _UserList extends StatelessWidget {
  const _UserList({required this.vm});

  final ManageUsersViewModel vm;

  @override
  Widget build(BuildContext context) {
    if (vm.error != null) return ErrorView(error: vm.error, dark: true);
    if (vm.isLoading) return const SkeletonList(itemHeight: 80, dark: true);
    final users = vm.users;
    if (users.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 400,
            child: Center(
              child: Text(
                context.t('users'),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      );
    }
    return ListCascade(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.paddingOf(context).bottom + 100,
        ),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          return FadeSlideIn(
            key: ValueKey(user.id),
            index: index,
            child: UserCard(
              user: user,
              onDelete: () => _delete(context, user.id),
            ),
          );
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, String id) async {
    if (!await confirmDelete(context) || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await vm.deleteUser(id);
    } catch (e) {
      messenger.showError(e);
    }
  }
}
