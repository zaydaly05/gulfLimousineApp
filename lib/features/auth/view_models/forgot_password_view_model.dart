import '../../../core/mvvm/view_model.dart';
import '../../../core/utils/email.dart';
import '../../../data/auth_repository.dart';

/// Sends a password reset link and remembers where it went.
/// See [isValidEmail] for the form's email check.
class ForgotPasswordViewModel extends ViewModel {
  ForgotPasswordViewModel({Future<void> Function(String email)? sendReset})
    : _sendReset = sendReset ?? AuthRepository.instance.sendPasswordReset;

  final Future<void> Function(String email) _sendReset;
  String? _sentTo;

  /// Where the last link went; null until one was sent.
  String? get sentTo => _sentTo;

  Future<void> send(String email) => runBusy(() async {
    final address = email.trim();
    await _sendReset(address);
    _sentTo = address;
  });
}
