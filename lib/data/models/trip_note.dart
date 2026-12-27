/// A private note a customer keeps for a trip, saved only on this phone.
class TripNote {
  const TripNote({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  /// Null when [json] is not a note (damaged or from another version).
  static TripNote? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final title = json['title'];
    if (id is! String || title is! String) return null;
    return TripNote(
      id: id,
      title: title,
      body: json['body']?.toString() ?? '',
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final String id;
  final String title;
  final String body;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'updatedAt': updatedAt.toIso8601String(),
  };
}
