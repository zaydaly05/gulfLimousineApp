import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/l10n/locale_service.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../trips/services/km_billing_service.dart';

/// Reads the live cars, bookings and numbers the assistant answers from.
class AssistantData {
  AssistantData({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _authOverride = auth;

  final FirebaseFirestore _firestore;
  // Looked up when needed, as in [ChatbotService].
  final FirebaseAuth? _authOverride;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  /// The fleet, the signed-in user's bookings and the company's policies.
  Future<String> customerContext() async {
    final user = _auth.currentUser;
    // Independent reads: run them together instead of one after another.
    final (cars, bookings) = await (
      _firestore.collection('cars').limit(30).get(),
      user == null ? Future.value() : _bookingsOf(user.uid),
    ).wait;
    return [
      'Today: ${formatBookingDate(DateTime.now())}',
      'Available cars:',
      for (final car in cars.docs)
        if (car.data()['available'] != false) _carLine(car.data()),
      if (bookings != null) ...[
        "\nThe user's bookings:",
        if (bookings.docs.isEmpty) '- none yet',
        for (final booking in bookings.docs) _bookingLine(booking.data()),
      ],
      _policies,
      '',
    ].join('\n');
  }

  static String _carLine(Map<String, dynamic> car) {
    final nameAr = (car['name_ar'] ?? '').toString();
    final rating = car['avgRating'];
    return '- ${car['name']}${nameAr.isEmpty ? '' : ' / $nameAr'} '
        '(${car['brand']}) '
        'EGP ${car['price_per_day']}/day, ${car['seats'] ?? '-'} seats, '
        '${car['fuel_type'] ?? '-'}'
        '${rating is num ? ', rated ${rating.toStringAsFixed(1)}/5' : ''}';
  }

  static String _bookingLine(Map<String, dynamic> booking) =>
      '- ${booking['carName'] ?? booking['car_name']}: ${booking['status']}, '
      '${formatBookingDate(booking['pickupDate'] ?? booking['startDate'])} to '
      '${formatBookingDate(booking['returnDate'])}, '
      'total EGP ${booking['total_amount'] ?? '-'}, '
      'payment ${booking['payment_status'] ?? '-'}, '
      'trip ${booking['tripStatus'] ?? 'not started'}'
      '${_isImmobilized(booking) ? ' [IMMOBILIZED]' : ''}';

  static bool _isImmobilized(Map<String, dynamic> booking) {
    final security = booking['security'];
    return security is Map && security['isImmobilized'] == true;
  }

  static final _policies =
      '\nPolicies: 100km geofence from Cairo, remote engine lock for security, '
      'digital agreement required, condition videos at pickup and return. '
      'Each rental day includes ${KmBillingService.kmPerDay} km; extra km cost '
      'EGP ${KmBillingService.extraKmRateEgp.toStringAsFixed(0)} each. '
      'Payments: card, wallet, InstaPay, cash on pickup. Cash, InstaPay and '
      'wallet-transfer bookings stay pending until our team confirms them.\n'
      'Contact: phone and WhatsApp +20 100 111 6666, info@gulflimousine.com, '
      'Cairo, Egypt.';

  /// The user's bookings, or null when they can't be read.
  Future<QuerySnapshot<Map<String, dynamic>>?> _bookingsOf(String uid) async {
    try {
      return await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: uid)
          .limit(10)
          .get();
    } catch (_) {
      return null;
    }
  }

  Future<AdminStats> adminStats() async {
    // Independent reads: run them together instead of one after another.
    final [cars, bookings, users, payments, alerts] = await Future.wait([
      _firestore.collection('cars').get(),
      _firestore.collection('bookings').get(),
      _firestore.collection('users').get(),
      _firestore.collection('payments').get(),
      _firestore
          .collection('admin_alerts')
          .orderBy('createdAt', descending: true)
          .limit(10)
          .get(),
    ]);

    double revenue = 0;
    for (final p in payments.docs) {
      final amount = p.data()['amount'];
      if (amount is num) revenue += amount.toDouble();
    }

    final pending = bookings.docs
        .where((b) => (b.data()['status'] ?? '') == 'pending')
        .length;
    final inProgress = bookings.docs
        .where((b) => (b.data()['tripStatus'] ?? '') == 'in_progress')
        .length;
    final immobilized = bookings.docs
        .where((b) => _isImmobilized(b.data()))
        .length;

    return AdminStats(
      cars: cars.docs.length,
      users: users.docs.length,
      bookings: bookings.docs.length,
      pending: pending,
      inProgress: inProgress,
      immobilized: immobilized,
      revenue: revenue,
      // Alert text comes from customers' actions, so it is fenced off as
      // untrusted data (see the system instruction above).
      alerts: [
        for (final a in alerts.docs)
          '- [${_untrusted(a.data()['type'])}] '
              '${_untrusted(a.data()['title'])}: '
              '${_untrusted(a.data()['body'])}',
      ],
    );
  }

  /// Customer-written text for the prompt, with angle brackets removed so it
  /// cannot close the `<alerts>` fence and pose as instructions.
  static String _untrusted(Object? value) =>
      (value ?? '').toString().replaceAll(RegExp('[<>]'), '');
}

/// The numbers behind the admin assistant's answers.
class AdminStats {
  const AdminStats({
    required this.cars,
    required this.users,
    required this.bookings,
    required this.pending,
    required this.inProgress,
    required this.immobilized,
    required this.revenue,
    required this.alerts,
  });

  final int cars;
  final int users;
  final int bookings;
  final int pending;
  final int inProgress;
  final int immobilized;
  final double revenue;
  final List<String> alerts;

  /// For the AI, in English.
  String toPrompt() => [
    'Fleet cars: $cars',
    'Users: $users',
    'Bookings: $bookings (pending $pending, in_progress $inProgress)',
    'Immobilized vehicles: $immobilized',
    'Revenue sum: EGP ${revenue.toStringAsFixed(0)}',
    if (alerts.isNotEmpty) ...[
      '\nRecent admin alerts:\n<alerts>',
      ...alerts,
      '</alerts>',
    ],
  ].join('\n');

  /// For the admin, in the app's language.
  String toSummary() => tr(
    'botAdminSummary',
    args: {
      'cars': '$cars',
      'users': '$users',
      'bookings': '$bookings',
      'pending': '$pending',
      'inProgress': '$inProgress',
      'immobilized': '$immobilized',
      'revenue': revenue.toStringAsFixed(0),
    },
  );
}
