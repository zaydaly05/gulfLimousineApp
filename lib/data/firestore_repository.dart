import 'package:cloud_firestore/cloud_firestore.dart';

/// Typed Firestore shorthands shared by the repositories.
typedef Json = Map<String, dynamic>;
typedef JsonQuerySnapshot = QuerySnapshot<Json>;
typedef JsonQueryDocumentSnapshot = QueryDocumentSnapshot<Json>;
typedef QueryStream = Stream<QuerySnapshot<Json>>;
typedef DocStream = Stream<DocumentSnapshot<Json>>;

/// Base for repositories: holds the Firestore client, injectable for tests
/// and resolved lazily so creating a repository never touches Firebase.
abstract class FirestoreRepository {
  FirestoreRepository([FirebaseFirestore? db]) : _injected = db;

  final FirebaseFirestore? _injected;
  FirebaseFirestore get db => _injected ?? FirebaseFirestore.instance;
}
