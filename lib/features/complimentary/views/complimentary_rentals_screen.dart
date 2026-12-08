import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../traffic_violations/widgets/traffic_violations_admin_panel.dart';
import '../../traffic_violations/services/traffic_violation_service.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/language_picker.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/status_pill.dart';
import '../services/complimentary_rental_service.dart';
import '../../../core/widgets/app_feedback.dart';
import '../widgets/gift_totals_header.dart';
import 'add_complimentary_rental_screen.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/skeleton_list.dart';

class ComplimentaryRentalsScreen extends StatefulWidget {
  const ComplimentaryRentalsScreen({super.key});

  @override
  State<ComplimentaryRentalsScreen> createState() =>
      _ComplimentaryRentalsScreenState();
}

class _ComplimentaryRentalsScreenState
    extends State<ComplimentaryRentalsScreen> {
  // Created once, not in build(): rebuilding it on every setState would
  // reopen the Firestore listener and flash the loading spinner.
  final _giftsStream = ComplimentaryRentalService.collection.snapshots();
  String? _selectedPersonKey;
  String _period = 'all';

  bool _inSelectedPeriod(DateTime? date) {
    if (_period == 'all') return true;
    if (date == null) return false;
    final now = DateTime.now();
    if (date.year != now.year) return false;
    if (_period == 'month') return date.month == now.month;
    return true;
  }

  Color _statusColor(String status, {required bool overdue}) {
    if (overdue) return Colors.red;
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  bool _isOverdue(Map<String, dynamic> data) {
    if ((data['status'] ?? '') != 'active') return false;
    final end = timestampDate(data['endDate']);
    if (end == null) return false;
    final today = DateTime.now();
    final endDay = DateTime(end.year, end.month, end.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    return endDay.isBefore(todayDay);
  }

  String _fmt(dynamic value) {
    final date = timestampDate(value);
    if (date == null) return '';
    return DateFormat('dd MMM yyyy').format(date);
  }

  DateTime? _giftDate(Map<String, dynamic> data) {
    return timestampDate(data['startDate']) ?? timestampDate(data['createdAt']);
  }

  bool _countsTowardGiftTotal(Map<String, dynamic> data) {
    final status = (data['status'] ?? '').toString();
    return status != 'cancelled';
  }

  String _egp(num value) => egp(value);

  String _personKey(Map<String, dynamic> data) {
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

  Future<void> _setStatus(
    BuildContext context,
    String id,
    Map<String, dynamic> data,
    String status,
  ) async {
    await ComplimentaryRentalService.setStatus(id, data, status);

    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showInfo(status == 'completed' ? tr('giftEnded') : tr('giftCancelled'));
  }

  Future<void> _delete(
    BuildContext context,
    String id,
    Map<String, dynamic> data,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: Text(tr('deleteRecord'), style: TextStyle(color: Colors.white)),
        content: Text(
          tr('removeThisComplimentaryRentalFrom'),
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('delete'), style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ComplimentaryRentalService.delete(id, data);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(context.t('complimentaryTitle')),
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange,
        icon: const Icon(Icons.card_giftcard, color: Colors.black),
        label: Text(tr('grantCar'), style: TextStyle(color: Colors.black)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddComplimentaryRentalScreen(),
            ),
          );
        },
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: StreamBuilder<QuerySnapshot>(
          stream: _giftsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SkeletonList(itemHeight: 120, dark: true);
            }
            if (snapshot.hasError) {
              return ErrorView(
                error: snapshot.error,
                message: tr('couldNotLoadComplimentaryRentals'),
                dark: true,
              );
            }

            final docs = List<QueryDocumentSnapshot>.from(
              snapshot.data?.docs ?? [],
            );
            docs.sort(compareCreatedAtDesc);

            if (docs.isEmpty) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    tr('noComplimentaryOrGiftCars'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              );
            }

            final now = DateTime.now();
            final byPerson = <String, GiftPersonTotal>{};

            for (final doc in docs) {
              final data = doc.data() as Map<String, dynamic>;
              final key = _personKey(data);
              final person = byPerson.putIfAbsent(
                key,
                () => GiftPersonTotal(
                  key: key,
                  name: (data['recipientName'] ?? tr('guest')).toString(),
                  phone: (data['phone'] ?? '').toString(),
                  email: (data['email'] ?? '').toString(),
                ),
              );
              if (!_countsTowardGiftTotal(data)) continue;
              final value = ComplimentaryRentalService.giftedValue(data);
              final date = _giftDate(data);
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
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );

            final selectedPerson = _selectedPersonKey == null
                ? null
                : byPerson[_selectedPersonKey];
            final selectedKey = selectedPerson == null
                ? null
                : _selectedPersonKey;
            final monthTotal =
                selectedPerson?.monthTotal ??
                people.fold<double>(0, (total, p) => total + p.monthTotal);
            final yearTotal =
                selectedPerson?.yearTotal ??
                people.fold<double>(0, (total, p) => total + p.yearTotal);
            final allTotal =
                selectedPerson?.allTotal ??
                people.fold<double>(0, (total, p) => total + p.allTotal);

            final visibleDocs = docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              if (selectedKey != null && _personKey(data) != selectedKey) {
                return false;
              }
              return _inSelectedPeriod(_giftDate(data));
            }).toList();

            final filteredTotal = visibleDocs.fold<double>(0, (total, doc) {
              final data = doc.data() as Map<String, dynamic>;
              if (!_countsTowardGiftTotal(data)) return total;
              return total + ComplimentaryRentalService.giftedValue(data);
            });

            return ListCascade(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 88 + bottomPad),
                itemCount: visibleDocs.isEmpty ? 1 : visibleDocs.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return GiftTotalsHeader(
                      monthTotal: monthTotal,
                      yearTotal: yearTotal,
                      allTotal: allTotal,
                      filteredTotal: filteredTotal,
                      grantCount: visibleDocs
                          .where(
                            (doc) => _countsTowardGiftTotal(
                              doc.data() as Map<String, dynamic>,
                            ),
                          )
                          .length,
                      people: people,
                      selectedPersonKey: selectedKey,
                      period: _period,
                      emptyFilter: visibleDocs.isEmpty,
                      format: _egp,
                      onPersonChanged: (key) =>
                          setState(() => _selectedPersonKey = key),
                      onPeriodChanged: (period) =>
                          setState(() => _period = period),
                    );
                  }

                  final doc = visibleDocs[index - 1];
                  final data = doc.data() as Map<String, dynamic>;
                  final status = (data['status'] ?? 'active').toString();
                  final overdue = _isOverdue(data);
                  final label = overdue
                      ? tr('overdue')
                      : statusLabel(status).toUpperCase();
                  final color = _statusColor(status, overdue: overdue);
                  final carName =
                      [data['brand'], data['car_name'] ?? data['carName']]
                          .where((p) => p != null && p.toString().isNotEmpty)
                          .join(' ');
                  final reason = (data['reason'] ?? 'complimentary').toString();
                  final start = _fmt(data['startDate']);
                  final end = _fmt(data['endDate']);
                  final days = data['days'];
                  final price =
                      (data['price_per_day'] as num?)?.toDouble() ?? 0;
                  final gifted = ComplimentaryRentalService.giftedValue(data);

                  return FadeSlideIn(
                    key: ValueKey(doc.id),
                    index: index,
                    child: Card(
                      color: Colors.grey.shade900,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.card_giftcard,
                                  color: Colors.orange,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    carName.isEmpty
                                        ? tr('carFallback')
                                        : carName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                StatusPill(label: label, color: color),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tr(
                                'forName',
                                args: {
                                  'name':
                                      '${data['recipientName'] ?? tr('guest')}',
                                },
                              ),
                              style: TextStyle(color: Colors.grey.shade300),
                            ),
                            if ((data['phone'] ?? '').toString().isNotEmpty)
                              Text(
                                '${tr('phone')}: ${ltr(data['phone'])}',
                                style: TextStyle(color: Colors.grey.shade400),
                              ),
                            Text(
                              tr(
                                'typeLabel',
                                args: {'type': giftReasonLabel(reason)},
                              ),
                              style: TextStyle(color: Colors.grey.shade400),
                            ),
                            if (start.isNotEmpty || end.isNotEmpty)
                              Text(
                                tr(
                                      'periodLabel',
                                      args: {'start': start, 'end': end},
                                    ) +
                                    (days != null
                                        ? ' · ${tr('daysCount', args: {'n': '$days'})}'
                                        : ''),
                                style: TextStyle(color: Colors.grey.shade400),
                              ),
                            if (gifted > 0)
                              Text(
                                price > 0
                                    ? tr(
                                        'giftValueCalc',
                                        args: {
                                          'days': '$days',
                                          'price': _egp(price),
                                          'total': _egp(gifted),
                                        },
                                      )
                                    : tr(
                                        'giftValueOnly',
                                        args: {'total': _egp(gifted)},
                                      ),
                                style: const TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if ((data['notes'] ?? '').toString().isNotEmpty)
                              Text(
                                tr(
                                  'noteLabel',
                                  args: {'note': '${data['notes']}'},
                                ),
                                style: TextStyle(color: Colors.grey.shade500),
                              ),
                            const SizedBox(height: 12),
                            TrafficViolationsAdminPanel(
                              sourceType: TrafficViolationService.sourceGift,
                              rentalId: doc.id,
                              rentalData: data,
                            ),
                            if (status == 'active') ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _setStatus(
                                        context,
                                        doc.id,
                                        data,
                                        'cancelled',
                                      ),
                                      child: Text(tr('cancel')),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.orange,
                                      ),
                                      onPressed: () => _setStatus(
                                        context,
                                        doc.id,
                                        data,
                                        'completed',
                                      ),
                                      child: Text(
                                        tr('endRental'),
                                        style: TextStyle(color: Colors.black),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ] else
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed: () =>
                                      _delete(context, doc.id, data),
                                  child: Text(
                                    tr('delete'),
                                    style: TextStyle(color: Colors.redAccent),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
