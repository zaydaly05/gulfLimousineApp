import 'dart:convert';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/l10n/locale_service.dart';
import 'package:gulflimousine_travel/core/services/app_config_service.dart';
import 'package:gulflimousine_travel/features/support/models/chat_message.dart';
import 'package:gulflimousine_travel/features/support/services/assistant_prompt.dart';
import 'package:gulflimousine_travel/features/support/services/chatbot_service.dart';
import 'package:gulflimousine_travel/features/support/services/gemini_chat_service.dart';
import 'package:gulflimousine_travel/features/support/view_models/chat_view_model.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

ChatMessage _msg(String text, {bool user = false}) =>
    ChatMessage(id: text, text: text, isUser: user, timestamp: DateTime(2027));

String _sse(List<Map<String, Object>> parts) =>
    'data: ${jsonEncode({
      'candidates': [
        {
          'content': {'parts': parts},
        },
      ],
    })}\r\n\r\n';

class _SignedOut extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);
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
    final sent = assistantConversation(history);
    expect(sent.map((m) => m['role']), ['user', 'model']);

    final long = [for (var i = 0; i < 30; i++) _msg('m$i', user: i.isEven)];
    final capped = assistantConversation(long);
    expect(capped.length, lessThanOrEqualTo(maxAssistantHistory));
    expect(capped.first['role'], 'user');
  });

  test('reads the streamed answer: skips thinking, no Markdown', () async {
    Future<List<String>> read(List<List<int>> chunks) =>
        GeminiChatService.readStream(Stream.fromIterable(chunks)).toList();
    final bytes = utf8.encode(
      _sse([
            {'text': 'thinking', 'thought': true},
          ]) +
          _sse([
            {'text': '**Two سيارات*'},
          ]) +
          _sse([
            {'text': '*\n'},
            {'text': '* BMW\n- Audi'},
          ]),
    );
    // Cut inside a line and inside an Arabic letter.
    final cut = utf8.encode('data: ').length + 150;
    expect(await read([bytes.sublist(0, cut), bytes.sublist(cut)]), [
      'Two سيارات',
      'Two سيارات\n• BMW\n• Audi',
    ]);
    expect(await read([utf8.encode('data: {"candidates":[]}\n\n')]), isEmpty);
    expect(await read([utf8.encode('data: []\n\n: note\n')]), isEmpty);
  });

  group('asking the AI', () {
    late FakeFirebaseFirestore db;
    late List<http.BaseRequest> requests;
    setUp(() {
      db = FakeFirebaseFirestore();
      requests = [];
      GeminiChatService.resetThinking();
    });

    GeminiChatService service(
      Future<http.StreamedResponse> Function(String body) answer,
    ) => GeminiChatService(
      firestore: db,
      auth: _SignedOut(),
      fallback: ChatbotService(firestore: db),
      config: () async => const AppConfig(geminiApiKey: 'k'),
      client: MockClient.streaming((request, body) async {
        requests.add(request);
        return answer(utf8.decode(await body.toBytes()));
      }),
    );
    http.StreamedResponse ok(Stream<String> text) =>
        http.StreamedResponse(text.transform(utf8.encoder), 200);

    test('shows the answer while it is written', () async {
      final seen = <String>[];
      final ai = service(
        (_) async => ok(
          Stream.fromIterable([
            _sse([
              {'text': 'We have '},
            ]),
            _sse([
              {'text': 'two cars.'},
            ]),
          ]),
        ),
      );
      final reply = await ai.generateReply('cars?', onText: seen.add);
      expect(seen, ['We have', 'We have two cars.']);
      expect(reply.text, 'We have two cars.');
      expect(requests.single.url.path, endsWith(':streamGenerateContent'));
      expect(requests.single.url.toString(), isNot(contains('key=')));
    });

    test('drops a thinking level the model refuses, and remembers', () async {
      final levels = <Object?>[];
      final ai = service((body) async {
        final config = (jsonDecode(body) as Map)['generationConfig'] as Map;
        final level = (config['thinkingConfig'] as Map?)?['thinkingLevel'];
        levels.add(level);
        return level == 'minimal'
            ? http.StreamedResponse(const Stream.empty(), 400)
            : ok(
                Stream.value(
                  _sse([
                    {'text': 'hi'},
                  ]),
                ),
              );
      });
      expect((await ai.generateReply('a')).text, 'hi');
      expect((await ai.generateReply('b')).text, 'hi');
      expect(levels, ['minimal', 'low', 'low']);
    });

    test('live data is loaded once for quick follow-ups', () async {
      await db.collection('cars').add({'name': 'BMW', 'price_per_day': 1});
      final bodies = <String>[];
      final ai = service((body) async {
        bodies.add(body);
        return ok(
          Stream.value(
            _sse([
              {'text': 'hi'},
            ]),
          ),
        );
      });
      await ai.warmUp();
      await db.collection('cars').add({'name': 'Later', 'price_per_day': 1});
      await ai.generateReply('a');
      expect(bodies.single, contains('BMW'));
      expect(bodies.single, isNot(contains('Later')));
    });

    test('falls back to the built-in answers when refused', () async {
      final ai = service(
        (_) async => http.StreamedResponse(const Stream.empty(), 429),
      );
      expect((await ai.generateReply('thanks')).text, tr('botThanks'));
      expect(requests, hasLength(1));
    });

    test('keeps the words already shown when the connection drops', () async {
      Stream<String> broken() async* {
        yield _sse([
          {'text': 'We have two cars.'},
        ]);
        throw http.ClientException('gone');
      }

      final ai = service((_) async => ok(broken()));
      expect((await ai.generateReply('thanks')).text, 'We have two cars.');
    });
  });

  test('the bot is given the conversation so far', () async {
    final seen = <List<String>>[];
    final vm = ChatViewModel(
      uid: 'u1',
      chatbot: ChatbotService(firestore: FakeFirebaseFirestore()),
      reply: (text, history, _) async {
        seen.add([for (final m in history) m.text]);
        return ChatbotReply(text: 're: $text');
      },
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    await vm.send('one');
    await pumpEventQueue();
    await vm.send('two');
    expect(seen.last.skip(1), ['one', 're: one']);
  });
}
