import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/support/models/chat_message.dart';
import 'package:gulflimousine_travel/features/support/services/chatbot_service.dart';
import 'package:gulflimousine_travel/features/support/view_models/chat_view_model.dart';
import 'package:gulflimousine_travel/features/support/views/chatbot_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a long chat opens at the newest message and stays there', (
    tester,
  ) async {
    final chatbot = ChatbotService(firestore: FakeFirebaseFirestore());
    for (var i = 0; i < 40; i++) {
      await chatbot.saveMessage(
        'u1',
        ChatMessage(
          id: 'm$i',
          text: 'message $i',
          isUser: i.isEven,
          timestamp: DateTime(2026, 1, 1, 10, i),
        ),
      );
    }
    final more = StreamController<String>();
    final vm = ChatViewModel(
      uid: 'u1',
      chatbot: chatbot,
      reply: (_, _, onText) async {
        var last = '';
        await for (last in more.stream) {
          onText(last);
        }
        return ChatbotReply(text: last);
      },
    );
    await tester.pumpWidget(MaterialApp(home: ChatbotScreen(viewModel: vm)));
    await tester.pumpAndSettle();
    expect(find.text('message 39').hitTestable(), findsOneWidget);
    expect(find.text('message 0'), findsNothing);

    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'cars?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('cars?').hitTestable(), findsOneWidget);
    // The keyboard stays up while the assistant answers.
    expect(tester.testTextInput.isVisible, isTrue);

    final answer = List.generate(12, (i) => 'line $i').join('\n');
    more.add('line 0');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    more.add(answer);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(answer), findsNothing, reason: 'still being written');
    await more.close();
    await tester.pumpAndSettle();
    expect(find.text(answer), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text(answer)).dy,
      lessThan(tester.getTopLeft(find.byType(TextField)).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
