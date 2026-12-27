import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../models/chat_message.dart';
import '../services/chatbot_service.dart';
import '../services/gemini_chat_service.dart';

/// Asks for a reply to a text, given the conversation before it, and reports
/// the reply so far while it is being written.
typedef ChatReplier = Future<ChatbotReply> Function(
  String text,
  List<ChatMessage> history,
  void Function(String soFar) onText,
);

/// The AI assistant chat: the saved conversation, sending a message and
/// waiting for the reply.
class ChatViewModel extends ViewModel {
  ChatViewModel({
    required this.uid,
    this.userName,
    bool adminMode = false,
    ChatbotService? chatbot,
    ChatReplier? reply,
  }) : _chatbot = chatbot ?? ChatbotService() {
    final id = uid;
    if (reply != null) {
      _reply = reply;
    } else {
      final ai = GeminiChatService();
      _reply = (text, history, onText) => ai.generateReply(
        text,
        admin: adminMode,
        history: history,
        onText: onText,
      );
      // While the user is still typing the first question.
      if (id != null) unawaited(ai.warmUp(admin: adminMode));
    }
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

  final ChatbotService _chatbot;
  late final ChatReplier _reply;
  StreamSubscription<List<ChatMessage>>? _sub;

  List<ChatMessage> _messages = const [];

  /// The reply being written, until the saved copy arrives.
  ChatMessage? _draft;

  /// The conversation, oldest first, with the reply being written last.
  List<ChatMessage> get messages {
    final draft = _draft;
    if (draft == null || _messages.any((m) => m.id == draft.id)) {
      return _messages;
    }
    return [..._messages, draft];
  }

  /// The id of the reply that is being (or was last) written on screen.
  String? get liveId => _liveId;
  String? _liveId;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  Object? _error;
  Object? get error => _error;

  bool _isTyping = false;

  /// The assistant is answering; nothing can be sent meanwhile.
  bool get isTyping => _isTyping;

  /// Answering, with no words to show yet.
  bool get isThinking => _isTyping && _draft == null;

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
    // The conversation so far, without the message being sent.
    final history = messages;
    _isTyping = true;
    _draft = null;
    notifyListeners();
    // Shown at once and saved in the background: the reply doesn't wait for
    // the network round trip.
    _save(
      id,
      ChatMessage(
        id: '${DateTime.now().microsecondsSinceEpoch}_user',
        text: trimmed,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );
    try {
      final reply = await _reply(trimmed, history, _write);
      _write(reply.text, suggestions: reply.suggestions);
      _save(id, _draft!);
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

  /// Shows [text] as the reply so far.
  void _write(String text, {List<String> suggestions = const []}) {
    final now = DateTime.now();
    final draft = _draft;
    _draft = ChatMessage(
      id: _liveId = draft?.id ?? '${now.microsecondsSinceEpoch}_bot',
      text: text,
      isUser: false,
      timestamp: draft?.timestamp ?? now,
      suggestions: suggestions,
    );
    notifyListeners();
  }

  void _save(String id, ChatMessage message) => unawaited(
    _chatbot
        .saveMessage(id, message)
        .catchError((Object e) => debugPrint('Chat message not saved: $e')),
  );

  /// Deletes the conversation; a fresh welcome follows.
  Future<void> clear() async {
    final id = uid;
    if (id == null) return;
    _draft = null;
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
