import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../bookings/utils/booking_fields.dart';
import '../models/chat_message.dart';

class ChatbotReply {
  final String text;
  final List<String> suggestions;

  const ChatbotReply({required this.text, this.suggestions = const []});
}

class ChatbotService {
  ChatbotService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _authOverride = auth;

  final FirebaseFirestore _firestore;
  // Looked up when needed, so the chat history works without Firebase Auth
  // (in tests).
  final FirebaseAuth? _authOverride;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  /// Quick-reply chips, in the current language (they are sent to the AI
  /// assistant as the user's message).
  static List<String> get welcomeSuggestions => [
    tr('chipShowCars'),
    tr('chipMyBookings'),
    tr('chipSecurity'),
    tr('chipPayments'),
    tr('chipContact'),
  ];

  CollectionReference<Map<String, dynamic>> _messagesRef(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('chat_messages');
  }

  /// How much of an old conversation is loaded.
  static const maxShown = 80;

  /// The latest [maxShown] messages, oldest first.
  Stream<List<ChatMessage>> watchMessages(String userId) {
    return _messagesRef(userId)
        .orderBy('createdAt', descending: false)
        .limitToLast(maxShown)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(ChatMessage.fromFirestore)
              .toList(growable: false),
        );
  }

  Future<void> saveMessage(String userId, ChatMessage message) async {
    await _messagesRef(userId).doc(message.id).set(message.toMap());
  }

  Future<void> clearHistory(String userId) async {
    final snapshot = await _messagesRef(userId).get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  ChatbotReply welcomeMessage({String? userName}) {
    final name = userName?.trim();
    final greeting = name != null && name.isNotEmpty
        ? tr('chatHiName', args: {'name': name})
        : tr('chatHi');

    return ChatbotReply(
      text: '$greeting ${tr('chatWelcome')}',
      suggestions: welcomeSuggestions,
    );
  }

  /// Built-in answers, used when the AI service is off or unreachable.
  Future<ChatbotReply> generateReply(String input) async {
    if (input.trim().isEmpty) {
      return ChatbotReply(
        text: tr('botEmpty'),
        suggestions: welcomeSuggestions,
      );
    }
    return switch (topicOf(input)) {
      ChatTopic.security => ChatbotReply(
        text: tr('botSecurity'),
        suggestions: [tr('chipMyBookings'), tr('chipContact')],
      ),
      ChatTopic.cancellation => ChatbotReply(
        text: tr('botCancel'),
        suggestions: [tr('chipMyBookings'), tr('chipContact')],
      ),
      ChatTopic.pricing => await _pricingReply(),
      ChatTopic.payment => ChatbotReply(
        text: tr('botPayments'),
        suggestions: [tr('chipMyBookings'), tr('chipShowCars')],
      ),
      ChatTopic.bookings => await _bookingsReply(),
      ChatTopic.contact => ChatbotReply(
        text: tr('botContact'),
        suggestions: [tr('chipShowCars'), tr('chipMyBookings')],
      ),
      ChatTopic.cars => await _availableCarsReply(),
      ChatTopic.account => ChatbotReply(
        text: tr('botAccount'),
        suggestions: [tr('chipContact')],
      ),
      ChatTopic.location => ChatbotReply(
        text: tr('botLocation'),
        suggestions: [tr('chipShowCars'), tr('chipContact')],
      ),
      ChatTopic.thanks => ChatbotReply(
        text: tr('botThanks'),
        suggestions: welcomeSuggestions,
      ),
      ChatTopic.greeting => ChatbotReply(
        text: tr('botHello'),
        suggestions: welcomeSuggestions,
      ),
      null => ChatbotReply(
        text: tr('botUnsure'),
        suggestions: welcomeSuggestions,
      ),
    };
  }

  /// What each topic listens for, most specific first: "how much is a car"
  /// is about price, "pay for my booking" about payment. English words
  /// match whole words (a plain "contains" read "vehicle" as "hi" and
  /// "card" as "car"); Arabic ones match inside words, because Arabic
  /// joins "the", "and" and "my" to them.
  static const _keywords = <ChatTopic, List<String>>{
    ChatTopic.security: [
      'security', 'geofence', 'safe zone', 'limit', 'lock', 'locked', //
      'stolen', 'theft', 'gps', 'tracking',
      'امان', 'المنطقه الامنه', 'سرقه', 'قفل', 'تتبع',
    ],
    ChatTopic.cancellation: [
      'cancel', 'cancellation', 'refund', 'refunds', //
      'الغاء', 'الغي', 'استرداد', 'استرجاع',
    ],
    ChatTopic.pricing: [
      'price', 'prices', 'cost', 'costs', 'rate', 'rates', 'how much', //
      'fee', 'fees', 'pricing', 'cheap', 'cheapest',
      'سعر', 'اسعار', 'بكام', 'بكم', 'تكلفه', 'ارخص',
    ],
    ChatTopic.payment: [
      'payment', 'payments', 'pay', 'paid', 'wallet', 'card', 'visa', //
      'cash', 'instapay', 'checkout',
      'دفع', 'ادفع', 'محفظه', 'بطاقه', 'فيزا', 'نقدا', 'كاش', 'انستاباي',
    ],
    ChatTopic.bookings: [
      'booking', 'bookings', 'reservation', 'reservations', 'my rental', //
      'حجز', 'حجوز',
    ],
    ChatTopic.contact: [
      'contact', 'phone', 'support', 'help', 'call', 'whatsapp', //
      'تواصل', 'اتصل', 'اتصال', 'الدعم', 'مساعده', 'واتساب', 'رقمكم',
    ],
    ChatTopic.cars: [
      'car', 'cars', 'fleet', 'available', 'rent', 'vehicle', 'vehicles', //
      'سياره', 'سيارات', 'عربيه', 'عربيات', 'ايجار', 'تاجير', 'استاجر',
    ],
    ChatTopic.account: [
      'profile', 'account', 'password', 'email', //
      'حسابي', 'الملف الشخصي', 'كلمه المرور', 'الباسورد', 'البريد',
    ],
    ChatTopic.location: [
      'location', 'where', 'cairo', 'address', 'pickup', //
      'فين', 'اين', 'عنوان', 'القاهره', 'الاستلام', 'مكانكم',
    ],
    ChatTopic.thanks: ['thank', 'thanks', 'شكرا'],
    ChatTopic.greeting: [
      'hello', 'hi', 'hey', 'good morning', 'good evening', //
      'مرحبا', 'اهلا', 'السلام عليكم', 'صباح الخير', 'مساء الخير',
    ],
  };

  /// The topic a message is about, or null when none is recognised.
  static ChatTopic? topicOf(String input) {
    final message = _normalize(input);
    final words = ' ${message.replaceAll(RegExp('[^a-z0-9]+'), ' ')} ';
    for (final MapEntry(key: topic, value: keywords) in _keywords.entries) {
      for (final keyword in keywords) {
        final english = keyword.codeUnitAt(0) < 128;
        if (english
            ? words.contains(' $keyword ')
            : message.contains(keyword)) {
          return topic;
        }
      }
    }
    return null;
  }

  /// Lower case, with the Arabic letters people type interchangeably
  /// (أ/ا, ة/ه, ى/ي) made the same and vowel marks removed.
  static String _normalize(String input) => input
      .toLowerCase()
      .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');

  static String _price(num value) => value.toStringAsFixed(0);

  Future<ChatbotReply> _availableCarsReply() async {
    final snapshot = await _firestore.collection('cars').get();
    final available = [
      for (final doc in snapshot.docs)
        if (doc.data()['available'] != false) doc.data(),
    ];
    if (available.isEmpty) {
      return ChatbotReply(
        text: tr('botNoCars'),
        suggestions: [tr('chipContact'), tr('chipMyBookings')],
      );
    }

    final lines = [
      for (final car in available.take(5))
        [
          '• ${carNameOf(car, fallback: tr('carFallback'))}',
          if (car['price_per_day'] ?? car['price'] case final num price)
            tr('botPerDay', args: {'price': _price(price)}),
        ].join(' — '),
    ];
    return ChatbotReply(
      text: [
        tr('botCarsIntro', args: {'count': '${available.length}'}),
        lines.join('\n'),
        tr(available.length > 5 ? 'botCarsMore' : 'botCarsReserve'),
      ].join('\n\n'),
      suggestions: [tr('chipMyBookings'), tr('chipPayments')],
    );
  }

  Future<ChatbotReply> _bookingsReply() async {
    final user = _auth.currentUser;
    if (user == null) {
      return ChatbotReply(
        text: tr('botSignIn'),
        suggestions: welcomeSuggestions,
      );
    }

    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .get();
    } catch (_) {
      final email = user.email;
      if (email == null || email.isEmpty) {
        return ChatbotReply(
          text: tr('botBookingsFailed'),
          suggestions: [tr('chipContact')],
        );
      }
      snapshot = await _firestore
          .collection('bookings')
          .where('user_email', isEqualTo: email)
          .get();
    }

    if (snapshot.docs.isEmpty) {
      return ChatbotReply(
        text: tr('botNoBookings'),
        suggestions: [tr('chipShowCars'), tr('chipPayments')],
      );
    }

    final docs = snapshot.docs.toList()
      ..sort((a, b) {
        final aDate = a.data()['createdAt'];
        final bDate = b.data()['createdAt'];
        if (aDate is! Timestamp && bDate is! Timestamp) return 0;
        if (aDate is! Timestamp) return 1;
        if (bDate is! Timestamp) return -1;
        return bDate.compareTo(aDate);
      });

    final lines = [
      for (final doc in docs.take(5))
        [
          '• ${resolveBookingCar(doc.data())}',
          resolveBookingDateLabel(doc.data()),
          tr((doc.data()['status'] ?? 'pending').toString().toLowerCase()),
        ].where((part) => part.isNotEmpty).join(' — '),
    ];
    return ChatbotReply(
      text: [
        tr('botBookingsIntro'),
        lines.join('\n'),
        if (docs.length > 5) tr('botBookingsMore'),
      ].join('\n\n'),
      suggestions: [tr('chipShowCars'), tr('chipPayments'), tr('chipContact')],
    );
  }

  Future<ChatbotReply> _pricingReply() async {
    final snapshot = await _firestore
        .collection('cars')
        .where('available', isEqualTo: true)
        .get();
    final prices = [
      for (final doc in snapshot.docs)
        if (doc.data()['price_per_day'] ?? doc.data()['price']
            case final num price)
          price,
    ]..sort();

    if (prices.isEmpty) {
      return ChatbotReply(
        text: tr('botPricingUnknown'),
        suggestions: [tr('chipShowCars'), tr('chipContact')],
      );
    }
    return ChatbotReply(
      text: prices.first == prices.last
          ? tr('botPricingOne', args: {'price': _price(prices.first)})
          : tr(
              'botPricingRange',
              args: {'min': _price(prices.first), 'max': _price(prices.last)},
            ),
      suggestions: [tr('chipShowCars'), tr('chipPayments')],
    );
  }
}

/// What a customer's message is about (see [ChatbotService.topicOf]).
enum ChatTopic {
  security,
  cancellation,
  pricing,
  payment,
  bookings,
  contact,
  cars,
  account,
  location,
  thanks,
  greeting,
}
