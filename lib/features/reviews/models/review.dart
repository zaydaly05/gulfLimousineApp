/// A customer's review of a car.
class Review {
  const Review(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  /// 0–5 stars; 0 when missing.
  int get rating => (data['rating'] as num?)?.toInt().clamp(0, 5) ?? 0;
  String? get carName => data['carName']?.toString();
  String? get userName => data['userName']?.toString();
  String get comment => (data['comment'] ?? '').toString();
}
