import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/firestore_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../models/gift_person_total.dart';
import '../services/complimentary_rental_service.dart';

/// What the gifts list shows for the chosen person and period.
typedef GiftSummary = ({
  List<GiftPersonTotal> people,
  String? selectedKey,
  double monthTotal,
  double yearTotal,
  double allTotal,
  List<JsonQueryDocumentSnapshot> visible,
  double filteredTotal,
  int grantCount,
});

/// Admin: cars lent for free, with totals per person and period.
class ComplimentaryRentalsViewModel extends StreamViewModel<JsonQuerySnapshot> {
  ComplimentaryRentalsViewModel({
    Stream<JsonQuerySnapshot>? stream,
    DateTime Function()? now,
    Future<void> Function(String id, Json data, String status)? setStatus,
    Future<void> Function(String id, Json data)? delete,
  }) : _now = now ?? DateTime.now,
       _setStatus = setStatus ?? ComplimentaryRentalService.setStatus,
       _delete = delete ?? ComplimentaryRentalService.delete,
       super(stream ?? ComplimentaryRentalService.collection.snapshots());

  final DateTime Function() _now;
  final Future<void> Function(String, Json, String) _setStatus;
  final Future<void> Function(String, Json) _delete;

  /// Newest first.
  List<JsonQueryDocumentSnapshot> get gifts =>
      List.of(value?.docs ?? const <JsonQueryDocumentSnapshot>[])
        ..sort(compareCreatedAtDesc);

  String? _selectedPersonKey;
  String? get selectedPersonKey => _selectedPersonKey;
  set selectedPersonKey(String? key) {
    _selectedPersonKey = key;
    notifyListeners();
  }

  /// 'all', 'year' or 'month'.
  String _period = 'all';
  String get period => _period;
  set period(String value) {
    _period = value;
    notifyListeners();
  }

  /// Who a gift went to: by phone, else email, else name.
  static String personKey(Json data) {
    final email = (data['email'] ?? '').toString().trim().toLowerCase();
    final phone = (data['phone'] ?? '').toString().trim();
    final name = (data['recipientName'] ?? tr('guest'))
        .toString()
        .trim()
        .toLowerCase();
    if (phone.isNotEmpty) return 'p:$phone';
    if (email.isNotEmpty) return 'e:$email';
    return 'n:$name';
  }

  static bool countsTowardTotal(Json data) =>
      (data['status'] ?? '').toString() != 'cancelled';

  static DateTime? giftDate(Json data) =>
      timestampDate(data['startDate']) ?? timestampDate(data['createdAt']);

  /// Still active after its end date.
  bool isOverdue(Json data) {
    if ((data['status'] ?? '') != 'active') return false;
    final end = timestampDate(data['endDate']);
    if (end == null) return false;
    final today = _now();
    return DateTime(
      end.year,
      end.month,
      end.day,
    ).isBefore(DateTime(today.year, today.month, today.day));
  }

  bool _inPeriod(DateTime? date) {
    if (_period == 'all') return true;
    if (date == null) return false;
    final now = _now();
    if (date.year != now.year) return false;
    return _period != 'month' || date.month == now.month;
  }

  GiftSummary get summary {
    final docs = gifts;
    final now = _now();
    final byPerson = <String, GiftPersonTotal>{};
    for (final doc in docs) {
      final data = doc.data();
      final key = personKey(data);
      final person = byPerson.putIfAbsent(
        key,
        () => GiftPersonTotal(
          key: key,
          name: (data['recipientName'] ?? tr('guest')).toString(),
          phone: (data['phone'] ?? '').toString(),
          email: (data['email'] ?? '').toString(),
        ),
      );
      if (!countsTowardTotal(data)) continue;
      final value = ComplimentaryRentalService.giftedValue(data);
      final date = giftDate(data);
      person.allCount += 1;
      person.allTotal += value;
      if (date != null && date.year == now.year) {
        person.yearCount += 1;
        person.yearTotal += value;
        if (date.month == now.month) {
          person.monthCount += 1;
          person.monthTotal += value;
        }
      }
    }
    final people = byPerson.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final selected = byPerson[_selectedPersonKey];
    final selectedKey = selected?.key;

    double sum(double Function(GiftPersonTotal) of) =>
        selected != null ? of(selected) : people.fold(0, (t, p) => t + of(p));

    final visible = docs.where((doc) {
      final data = doc.data();
      if (selectedKey != null && personKey(data) != selectedKey) return false;
      return _inPeriod(giftDate(data));
    }).toList();
    final counted = visible.where((d) => countsTowardTotal(d.data()));

    return (
      people: people,
      selectedKey: selectedKey,
      monthTotal: sum((p) => p.monthTotal),
      yearTotal: sum((p) => p.yearTotal),
      allTotal: sum((p) => p.allTotal),
      visible: visible,
      filteredTotal: counted.fold(
        0,
        (t, d) => t + ComplimentaryRentalService.giftedValue(d.data()),
      ),
      grantCount: counted.length,
    );
  }

  /// For the admin dashboard: gifted value this month and this year
  /// (cancelled gifts left out), and the gifts still out, newest first.
  ({double month, double year, List<Json> active}) get dashboard {
    final now = _now();
    var month = 0.0;
    var year = 0.0;
    final active = <Json>[];
    for (final doc in gifts) {
      final data = doc.data();
      if ((data['status'] ?? '') == 'active') active.add(data);
      if (!countsTowardTotal(data)) continue;
      final date = giftDate(data);
      if (date == null || date.year != now.year) continue;
      final value = ComplimentaryRentalService.giftedValue(data);
      year += value;
      if (date.month == now.month) month += value;
    }
    return (month: month, year: year, active: active);
  }

  Future<void> setStatus(String id, Json data, String status) =>
      _setStatus(id, data, status);

  Future<void> delete(String id, Json data) => _delete(id, data);
}
