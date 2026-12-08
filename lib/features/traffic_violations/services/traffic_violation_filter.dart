/// The admin's search and chip filters on the traffic tickets list.
class TrafficViolationFilter {
  const TrafficViolationFilter({
    this.status = all,
    this.source = all,
    this.query = '',
  });

  static const all = 'all';

  /// `all`, `pending`, `paid` or `waived`.
  final String status;

  /// `all` or a `TrafficViolationService.source*` value.
  final String source;

  /// Free text matched against name, email, phone, car and ticket number.
  final String query;

  bool matches(Map<String, dynamic> ticket) {
    if (status != all && (ticket['status'] ?? '') != status) return false;
    if (source != all && (ticket['sourceType'] ?? '') != source) return false;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      ticket['customerName'],
      ticket['user_email'],
      ticket['phone'],
      ticket['car_name'],
      ticket['ticketNumber'],
    ].join(' ').toLowerCase().contains(q);
  }

  TrafficViolationFilter copyWith({
    String? status,
    String? source,
    String? query,
  }) => TrafficViolationFilter(
    status: status ?? this.status,
    source: source ?? this.source,
    query: query ?? this.query,
  );
}
