import '../../../core/mvvm/view_model.dart';
import '../../profile/services/user_profile_service.dart';

/// Admin: edits a user's profile and role.
class EditUserViewModel extends ViewModel {
  EditUserViewModel({
    required this.userId,
    required this.data,
    Future<void> Function(String uid, Map<String, dynamic> fields)? update,
  }) : _update = update ?? UserProfileService.update {
    final role = (data['role'] ?? 'user').toString().toLowerCase();
    _role = roles.contains(role) ? role : 'user';
  }

  /// Roles the app understands. A free-text field allowed typos such as
  /// "Admin" that silently removed admin access.
  static const roles = ['user', 'admin'];

  final String userId;
  final Map<String, dynamic> data;
  final Future<void> Function(String, Map<String, dynamic>) _update;
  late String _role;

  String get initialName => data['name']?.toString() ?? '';
  String get initialEmail => data['email']?.toString() ?? '';
  String get initialPhone =>
      (data['phone_number'] ?? data['phone'])?.toString() ?? '';

  String get role => _role;
  set role(String value) {
    _role = value;
    notifyListeners();
  }

  Future<void> save({
    required String name,
    required String email,
    required String phone,
  }) => runBusy(() {
    final number = phone.trim();
    return _update(userId, {
      'name': name.trim(),
      'email': email.trim(),
      'role': _role,
      // Both keys are read across the app.
      'phone': number,
      'phone_number': number,
    });
  });
}
