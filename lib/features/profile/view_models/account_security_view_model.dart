import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../services/account_deletion_service.dart';

/// The account card's actions: send a password-reset link and delete the
/// account. The view shows the confirm dialog, messages and sign-out.
class AccountSecurityViewModel extends ViewModel {
  AccountSecurityViewModel({
    String? Function()? email,
    Future<void> Function(String email)? sendPasswordReset,
    bool Function()? usesPassword,
    Future<void> Function({String? password})? reauthenticate,
    Future<void> Function()? deleteAccount,
  }) : _email = email ?? (() => AuthRepository.instance.currentUser?.email),
       _sendReset =
           sendPasswordReset ?? AuthRepository.instance.sendPasswordReset,
       _usesPassword =
           usesPassword ?? (() => AccountDeletionService.usesPassword),
       _reauthenticate =
           reauthenticate ?? AccountDeletionService.reauthenticate,
       _delete = deleteAccount ?? AccountDeletionService.deleteAccount;

  final String? Function() _email;
  final Future<void> Function(String) _sendReset;
  final bool Function() _usesPassword;
  final Future<void> Function({String? password}) _reauthenticate;
  final Future<void> Function() _delete;

  /// Whether deleting asks for the password (email sign-in) rather than a
  /// fresh Google sign-in.
  bool get needsPassword => _usesPassword();

  /// Sends the link and returns the address it went to; null when the
  /// account has no email. Errors are rethrown for the view to show.
  Future<String?> sendPasswordReset() async {
    final email = _email();
    if (email == null) return null;
    await _sendReset(email);
    return email;
  }

  /// Confirms who is signed in, then deletes the account. False when a
  /// delete is already running. Errors (a wrong password, say) are
  /// rethrown and nothing is deleted.
  Future<bool> deleteAccount(String password) async {
    final done = await runBusy(() async {
      await _reauthenticate(password: password);
      await _delete();
      return true;
    });
    return done ?? false;
  }
}
