import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/chauffeur_repository.dart';
import '../models/chauffeur.dart';

/// Admin: the chauffeur list, with add, edit and delete.
class ChauffeursViewModel extends StreamViewModel<List<Chauffeur>> {
  ChauffeursViewModel({ChauffeurRepository? repository})
    : this._(repository ?? ChauffeurRepository.instance);

  ChauffeursViewModel._(this._repository)
    : super(
        _repository.watchAll().map(
          (s) => [for (final d in s.docs) Chauffeur(d.id, d.data())],
        ),
      );

  final ChauffeurRepository _repository;

  List<Chauffeur> get chauffeurs => value ?? const [];

  /// Adds a chauffeur, or updates [id]. Returns false (saving nothing) when
  /// [name] is blank.
  Future<bool> save({
    String? id,
    required String name,
    required String phone,
    required bool active,
  }) async {
    if (name.trim().isEmpty) return false;
    final fields = {
      'name': name.trim(),
      'phone': phone.trim(),
      'active': active,
    };
    if (id == null) {
      await _repository.add(fields);
    } else {
      await _repository.update(id, fields);
    }
    return true;
  }

  Future<void> delete(String id) => _repository.delete(id);
}
