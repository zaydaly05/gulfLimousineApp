import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/trip_note.dart';

/// Local storage for trip notes: create, read, update and delete, saved as
/// a JSON list in SharedPreferences. Notes work offline and never leave the
/// phone. Each account has its own list, so people sharing a phone don't
/// see each other's.
class TripNoteRepository {
  const TripNoteRepository();

  static const instance = TripNoteRepository();

  static String _key(String uid) => 'trip_notes_$uid';

  /// Create.
  Future<void> add(String uid, TripNote note) async =>
      _save(uid, [...await getAll(uid), note]);

  /// Read: every note, most recently changed first.
  Future<List<TripNote>> getAll(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key(uid));
    if (saved == null) return [];
    try {
      final decoded = jsonDecode(saved);
      return [
        if (decoded is List)
          for (final item in decoded) ?TripNote.tryParse(item),
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } on FormatException catch (e) {
      debugPrint('Saved trip notes could not be read: $e');
      return [];
    }
  }

  /// Update: replaces the note with the same id.
  Future<void> update(String uid, TripNote note) async => _save(uid, [
    for (final saved in await getAll(uid)) saved.id == note.id ? note : saved,
  ]);

  /// Delete one note.
  Future<void> delete(String uid, String id) async => _save(uid, [
    for (final note in await getAll(uid))
      if (note.id != id) note,
  ]);

  /// Delete all of an account's notes, when the account is deleted.
  Future<void> deleteAll(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(uid));
  }

  Future<void> _save(String uid, List<TripNote> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      _key(uid),
      jsonEncode([for (final note in notes) note.toJson()]),
    );
    if (!saved) throw Exception('Trip notes could not be saved');
  }
}
