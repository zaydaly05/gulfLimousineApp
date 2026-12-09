import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/user_repository.dart';
import '../../profile/services/user_profile_service.dart';
import '../models/app_user.dart';

/// Admin: every user, newest first (profiles without a date last).
///
/// Not paged: older profiles store the date as `created_at`, newer ones as
/// `createdAt`, so Firestore cannot order them in one query.
class ManageUsersViewModel extends StreamViewModel<List<AppUser>> {
  ManageUsersViewModel({
    UserRepository? repository,
    Future<void> Function(String id)? delete,
  }) : _delete = delete ?? UserProfileService.delete,
       super(
         (repository ?? UserRepository.instance).watchAll().map(
           (s) =>
               [for (final d in s.docs) AppUser(d.id, d.data())]
                 ..sort(_newestFirst),
         ),
       );

  final Future<void> Function(String id) _delete;

  List<AppUser> get users => value ?? const [];

  Future<void> deleteUser(String id) => _delete(id);

  static int _newestFirst(AppUser a, AppUser b) {
    final aTime = a.createdAt, bTime = b.createdAt;
    if (aTime == null && bTime == null) return 0;
    if (aTime == null) return 1;
    if (bTime == null) return -1;
    return bTime.compareTo(aTime);
  }
}
