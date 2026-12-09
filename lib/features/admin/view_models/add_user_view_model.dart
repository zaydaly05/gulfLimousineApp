import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../../profile/services/user_profile_service.dart';

typedef CreateProfile = Future<void> Function({
  required String uid,
  required String name,
  required String email,
  required String phone,
  required String role,
});

/// Admin: creates an account for someone else.
class AddUserViewModel extends ViewModel {
  AddUserViewModel({
    Future<String> Function(String email)? createAccount,
    CreateProfile? createProfile,
  }) : _createAccount =
           createAccount ?? AuthRepository.instance.createAccountFor,
       _createProfile = createProfile ?? UserProfileService.adminCreateUser;

  static const roles = ['user', 'admin'];

  final Future<String> Function(String email) _createAccount;
  final CreateProfile _createProfile;

  String _role = 'user';
  String get role => _role;
  set role(String value) {
    _role = value;
    notifyListeners();
  }

  /// The admin stays signed in; the new user gets a set-password email.
  /// The profile is written by the admin because the rules only let admins
  /// assign a role, so a new account can't make itself an admin.
  Future<void> create({
    required String name,
    required String email,
    required String phone,
  }) => runBusy(() async {
    final uid = await _createAccount(email.trim());
    await _createProfile(
      uid: uid,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      role: _role,
    );
  });
}
