import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/l10n/locale_service.dart';
import 'package:gulflimousine_travel/features/support/models/chat_message.dart';
import 'package:gulflimousine_travel/features/support/services/chatbot_service.dart';
import 'package:gulflimousine_travel/features/support/services/gemini_chat_service.dart';
import 'package:gulflimousine_travel/features/support/view_models/chat_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

ChatMessage _msg(String text, {bool user = false}) =>
    ChatMessage(id: text, text: text, isUser: user, timestamp: DateTime(2027));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocaleService.instance.setLocale(const Locale('en'));
  });
  tearDown(() => LocaleService.instance.setLocale(const Locale('en')));

  test('recognises what a message is about, in both languages', () {
    const cases = {
      'Which vehicles do you have?': ChatTopic.cars,
      'Can I pay by card?': ChatTopic.payment,
      'How much is a car?': ChatTopic.pricing,
      'cancel my booking': ChatTopic.cancellation,
      'my bookings': ChatTopic.bookings,
      'Hi!': ChatTopic.greeting,
      'Something else entirely': null,
      'ما هي السيارات المتاحة؟': ChatTopic.cars,
      'بكام العربية؟': ChatTopic.pricing,
      'أريد إلغاء الحجز': ChatTopic.cancellation,
      'شكراً': ChatTopic.thanks,
    };
    cases.forEach((text, topic) {
      expect(ChatbotService.topicOf(text), topic, reason: text);
    });
  });

  test('every suggestion chip gets a real answer in both languages', () async {
    final db = FakeFirebaseFirestore();
    for (final code in ['en', 'ar']) {
      await LocaleService.instance.setLocale(Locale(code));
      for (final chip in ChatbotService.welcomeSuggestions) {
        expect(ChatbotService.topicOf(chip), isNotNull, reason: chip);
      }
      final reply = await ChatbotService(firestore: db)
          .generateReply(tr('chipPayments'));
      expect(reply.text, tr('botPayments'));
    }
  });

  test('lists available cars with their price', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('cars').add({'name': 'BMW', 'price_per_day': 4500});
    await db.collection('cars').add({'name': 'Kia', 'available': false});
    final reply = await ChatbotService(firestore: db)
        .generateReply('show cars');
    expect(reply.text, contains('BMW — EGP 4500 per day'));
    expect(reply.text, isNot(contains('Kia')));
  });

  test('conversation sent to the AI starts with the user and is capped', () {
    final history = [_msg('welcome'), _msg('q1', user: true), _msg('a1')];
    final sent = GeminiChatService.conversation(history);
    expect(sent.map((m) => m['role']), ['user', 'model']);

    final long = [for (var i = 0; i < 30; i++) _msg('m$i', user: i.isEven)];
    final capped = GeminiChatService.conversation(long);
    expect(capped.length, lessThanOrEqualTo(GeminiChatService.maxHistory));
    expect(capped.first['role'], 'user');
  });

  test('reads the AI answer: joins parts, skips thinking, no Markdown', () {
    Object body(List<Object> parts) => {
      'candidates': [
        {
          'content': {'parts': parts},
        },
      ],
    };
    expect(
      GeminiChatService.readReply(
        body([
          {'text': 'thinking', 'thought': true},
          {'text': '**Two cars**\n'},
          {'text': '* BMW\n- Audi'},
        ]),
      ),
      'Two cars\n• BMW\n• Audi',
    );
    expect(GeminiChatService.readReply(body([])), isNull);
    expect(GeminiChatService.readReply({'candidates': <Object>[]}), isNull);
    expect(GeminiChatService.readReply('oops'), isNull);
  });

  test('the bot is given the conversation so far', () async {
    final seen = <List<String>>[];
    final vm = ChatViewModel(
      uid: 'u1',
      chatbot: ChatbotService(firestore: FakeFirebaseFirestore()),
      reply: (text, history) async {
        seen.add([for (final m in history) m.text]);
        return ChatbotReply(text: 're: $text');
      },
      thinkingDelay: Duration.zero,
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    await vm.send('one');
    await pumpEventQueue();
    await vm.send('two');
    expect(seen.last.skip(1), ['one', 're: one']);
  });
}
