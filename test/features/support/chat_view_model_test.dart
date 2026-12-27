import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/support/services/chatbot_service.dart';
import 'package:gulflimousine_travel/features/support/view_models/chat_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() => db = FakeFirebaseFirestore());

  ChatViewModel build({ChatReplier? reply}) => ChatViewModel(
    uid: 'u1',
    userName: 'Ali',
    chatbot: ChatbotService(firestore: db),
    reply: reply ?? (text, _, _) async => ChatbotReply(text: 're: $text'),
  );

  test('an empty chat gets one welcome message', () async {
    final vm = build();
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.messages, hasLength(1));
    expect(vm.messages.single.isUser, isFalse);
  });

  test('sending saves the message and the reply, typing in between', () async {
    final answer = Completer<ChatbotReply>();
    final vm = build(reply: (_, _, _) => answer.future);
    addTearDown(vm.dispose);
    await pumpEventQueue();

    final sent = vm.send('  hello ');
    await pumpEventQueue();
    expect(vm.isTyping, isTrue);
    expect(await vm.send('again'), isNull); // one at a time
    answer.complete(const ChatbotReply(text: 'hi'));
    expect(await sent, isTrue);
    await pumpEventQueue();
    expect(vm.isTyping, isFalse);
    expect(vm.messages.map((m) => m.text).skip(1), ['hello', 'hi']);
  });

  test('the reply shows while it is written, then is saved once', () async {
    final done = Completer<void>();
    final vm = build(
      reply: (_, _, onText) async {
        onText('We have');
        await done.future;
        return const ChatbotReply(text: 'We have two cars', suggestions: ['x']);
      },
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    final sent = vm.send('cars?');
    await pumpEventQueue();
    expect(vm.isTyping, isTrue);
    expect(vm.isThinking, isFalse);
    expect(vm.messages.last.text, 'We have');
    final id = vm.messages.last.id;
    done.complete();
    await sent;
    await pumpEventQueue();
    expect(vm.messages.map((m) => m.text).skip(1), [
      'cars?',
      'We have two cars',
    ]);
    expect(vm.messages.last.id, id);
    final saved = await db.collection('users/u1/chat_messages').get();
    expect(saved.docs, hasLength(3));
  });

  test('a failed reply re-enables input and reports false', () async {
    final vm = build(reply: (_, _, _) async => throw Exception('offline'));
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(await vm.send('hello'), isFalse);
    expect(vm.isTyping, isFalse);
  });

  test('clearing removes the history, then welcomes again', () async {
    final vm = build();
    addTearDown(vm.dispose);
    await pumpEventQueue();
    await vm.send('hello');
    await vm.clear();
    await pumpEventQueue();
    expect(vm.messages, hasLength(1));
  });
}
