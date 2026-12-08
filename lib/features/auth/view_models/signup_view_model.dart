import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../../profile/services/user_profile_service.dart';

typedef CreateEmailProfile = Future<void> Function({
  required String uid,
  required String name,
  required String email,
});

/// Creates an email-and-password account and its profile.
class SignUpViewModel extends ViewModel {
  SignUpViewModel({
    Future<String> Function(String email, String password)? signUp,
    CreateEmailProfile? createProfile,
  }) : _signUp = signUp ?? _authSignUp,
       _createProfile = createProfile ?? UserProfileService.createEmailUser;

  static Future<String> _authSignUp(String email, String password) async =>
      (await AuthRepository.instance.signUp(email, password)).user!.uid;

  final Future<String> Function(String, String) _signUp;
  final CreateEmailProfile _createProfile;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => runBusy(() async {
    final uid = await _signUp(email.trim(), password);
    await _createProfile(uid: uid, name: name.trim(), email: email.trim());
  });
}
