import 'dart:async';

import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../../../data/models/trip_note.dart';
import '../../../data/trip_note_repository.dart';

/// The customer's trip notes: list, add, edit and delete.
class TripNotesViewModel extends ViewModel {
  TripNotesViewModel({
    required this.uid,
    this._repository = TripNoteRepository.instance,
    this._now = DateTime.now,
  }) {
    unawaited(_load());
  }

  factory TripNotesViewModel.forCurrentUser() =>
      TripNotesViewModel(uid: AuthRepository.instance.currentUid ?? 'guest');

  final String uid;
  final TripNoteRepository _repository;
  final DateTime Function() _now;

  /// Null until loaded.
  List<TripNote>? _notes;
  List<TripNote>? get notes => _notes;

  Object? _error;
  Object? get error => _error;

  Future<void> _load() async {
    try {
      _notes = await _repository.getAll(uid);
      _error = null;
    } catch (e) {
      _error = e;
    }
    notifyListeners();
  }

  /// Adds a note, or updates [existing].
  Future<void> save({
    TripNote? existing,
    required String title,
    required String body,
  }) => runBusy(() async {
    final now = _now();
    final note = TripNote(
      id: existing?.id ?? '${now.microsecondsSinceEpoch}',
      title: title.trim(),
      body: body.trim(),
      updatedAt: now,
    );
    if (existing == null) {
      await _repository.add(uid, note);
    } else {
      await _repository.update(uid, note);
    }
    await _load();
  });

  Future<void> delete(TripNote note) => runBusy(() async {
    await _repository.delete(uid, note.id);
    await _load();
  });
}
