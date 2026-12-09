import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/biometric_settings_tile.dart';
import '../../../core/widgets/check_for_updates.dart';
import '../../auth/services/auth_navigation.dart';
import '../services/account_deletion_service.dart';
import '../view_models/account_security_view_model.dart';

/// Biometric sign-in, password reset, privacy policy, app updates and
/// account deletion, grouped in one card on the profile screen.
class AccountSecurityCard extends StatefulWidget {
  const AccountSecurityCard({super.key, required this.biometricKey});

  /// Lets the profile screen commit the biometric choice on save.
  final GlobalKey<BiometricSettingsTileState> biometricKey;

  @override
  State<AccountSecurityCard> createState() => _AccountSecurityCardState();
}

class _AccountSecurityCardState extends State<AccountSecurityCard> {
  final _vm = AccountSecurityViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: _vm, builder: (context, _) => _card());
  }

  Widget _card() {
    return Card(
      elevation: 0,
      color: Colors.grey.shade100,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          BiometricSettingsTile(
            key: widget.biometricKey,
            commitImmediately: false,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.lock_reset, color: Colors.orange),
            title: Text(tr('changePassword')),
            subtitle: Text(tr('sendResetLinkToYour')),
            trailing: const Icon(Icons.chevron_right),
            onTap: _sendPasswordReset,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.privacy_tip_outlined,
              color: Colors.orange,
            ),
            title: Text(tr('privacyPolicy')),
            subtitle: Text(tr('whatWeCollectAndWhy')),
            trailing: const Icon(Icons.open_in_new),
            onTap: _openPrivacyPolicy,
          ),
          const Divider(height: 1),
          const CheckForUpdatesTile(),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.delete_forever_outlined,
              color: Colors.red,
            ),
            title: Text(
              tr('deleteAccount'),
              style: TextStyle(color: Colors.red),
            ),
            subtitle: Text(tr('permanentlyRemoveYourProfileAnd')),
            trailing: const Icon(Icons.chevron_right),
            onTap: _vm.isBusy ? null : _confirmDeleteAccount,
          ),
        ],
      ),
    );
  }

  static final _privacyPolicyUrl = Uri.parse(
    'https://gulf-limousine-travel-1d4c7.web.app/privacy.html',
  );

  void _openPrivacyPolicy() {
    unawaited(
      launchUrl(
        _privacyPolicyUrl,
        mode: LaunchMode.externalApplication,
      ).catchError((Object e) {
        debugPrint('Could not open privacy policy: $e');
        return false;
      }),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final passwordController = TextEditingController();
    final needsPassword = _vm.needsPassword;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('deleteYourAccount')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('thisPermanentlyDeletesYourProfile')),
              if (needsPassword) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: tr('enterYourPasswordToConfirm'),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(tr('delete')),
          ),
        ],
      ),
    );
    final password = passwordController.text;
    passwordController.dispose();
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!await _vm.deleteAccount(password)) return;
      messenger.showInfo(tr('yourAccountHasBeenDeleted'));
      if (!mounted) return;
      await AuthNavigation.signOut(context);
    } on AccountDeletionException catch (e) {
      messenger.showError(e);
    }
  }

  Future<void> _sendPasswordReset() async {
    try {
      final email = await _vm.sendPasswordReset();
      if (email == null || !mounted) return;
      ScaffoldMessenger.of(context)
          .showSuccess(tr('passwordResetEmailSentTo', args: {'email': email}));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showError(e);
    }
  }
}
