import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../models/chat_message.dart';
import '../services/chatbot_service.dart';
import '../services/gemini_chat_service.dart';

/// The AI assistant chat: the saved conversation, sending a message and
/// waiting for the reply.
class ChatViewModel extends ViewModel {
  ChatViewModel({
    required this.uid,
    this.userName,
    bool adminMode = false,
    ChatbotService? chatbot,
    Future<ChatbotReply> Function(String text, List<ChatMessage> history)?
    reply,
    this.thinkingDelay = const Duration(milliseconds: 650),
  }) : _chatbot = chatbot ?? ChatbotService(),
       _reply =
           reply ??
           ((text, history) => GeminiChatService().generateReply(
             text,
             admin: adminMode,
             history: history,
           )) {
    final id = uid;
    if (id == null) {
      _isLoading = false;
      return;
    }
    _sub = _chatbot
        .watchMessages(id)
        .listen(
          (messages) {
            _messages = messages;
            _isLoading = false;
            notifyListeners();
            if (messages.isEmpty) unawaited(_welcome());
          },
          onError: (Object e) {
            _error = e;
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  factory ChatViewModel.forCurrentUser({
    String? userName,
    bool adminMode = false,
  }) => ChatViewModel(
    uid: AuthRepository.instance.currentUid,
    userName: userName,
    adminMode: adminMode,
  );

  final String? uid;
  final String? userName;

  /// A short pause before asking for a reply, so it reads like typing.
  final Duration thinkingDelay;
  final ChatbotService _chatbot;
  final Future<ChatbotReply> Function(String, List<ChatMessage>) _reply;
  StreamSubscription<List<ChatMessage>>? _sub;

  List<ChatMessage> _messages = const [];
  List<ChatMessage> get messages => _messages;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  Object? _error;
  Object? get error => _error;

  bool _isTyping = false;

  /// Waiting for the assistant's reply; input is off meanwhile.
  bool get isTyping => _isTyping;

  bool _welcomeSent = false;

  Future<void> _welcome() async {
    final id = uid;
    if (id == null || _welcomeSent) return;
    _welcomeSent = true;
    final welcome = _chatbot.welcomeMessage(userName: userName);
    await _chatbot.saveMessage(
      id,
      ChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: welcome.text,
        isUser: false,
        timestamp: DateTime.now(),
        suggestions: welcome.suggestions,
      ),
    );
  }

  /// Sends [text] and saves the reply. True once replied, false when no
  /// reply came, null when nothing was sent (empty, signed out, or still
  /// waiting for the last reply).
  Future<bool?> send(String text) async {
    final id = uid;
    final trimmed = text.trim();
    if (id == null || trimmed.isEmpty || _isTyping) return null;
    _isTyping = true;
    notifyListeners();
    // The conversation so far, without the message being sent.
    final history = _messages;
    try {
      await _chatbot.saveMessage(
        id,
        ChatMessage(
          id: '${DateTime.now().microsecondsSinceEpoch}_user',
          text: trimmed,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      await Future<void>.delayed(thinkingDelay);
      final reply = await _reply(trimmed, history);
      await _chatbot.saveMessage(
        id,
        ChatMessage(
          id: '${DateTime.now().microsecondsSinceEpoch}_bot',
          text: reply.text,
          isUser: false,
          timestamp: DateTime.now(),
          suggestions: reply.suggestions,
        ),
      );
      return true;
    } catch (e) {
      debugPrint('Chat reply failed: $e');
      return false;
    } finally {
      // Always re-enable input, even when the reply failed.
      _isTyping = false;
      notifyListeners();
    }
  }

  /// Deletes the conversation; a fresh welcome follows.
  Future<void> clear() async {
    final id = uid;
    if (id == null) return;
    await _chatbot.clearHistory(id);
    _welcomeSent = false;
    if (_messages.isEmpty) unawaited(_welcome());
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
