import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/l10n/locale_service.dart';
import '../../../core/services/app_config_service.dart';
import '../models/chat_message.dart';
import 'assistant_data.dart';
import 'assistant_prompt.dart';
import 'chatbot_service.dart';

/// Answers chat messages with Gemini, given live data about the business;
/// the built-in answers take over when the AI cannot be reached.
class GeminiChatService {
  GeminiChatService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    ChatbotService? fallback,
    http.Client? client,
    Future<AppConfig> Function()? config,
  }) : _client = client ?? _sharedClient,
       _config = config ?? AppConfigService.instance.load,
       _data = AssistantData(firestore: firestore, auth: auth),
       _fallback = fallback ?? ChatbotService();

  final AssistantData _data;
  final ChatbotService _fallback;
  final http.Client _client;
  final Future<AppConfig> Function() _config;

  /// Kept open for the whole session, so follow-up messages reuse the
  /// connection.
  static final _sharedClient = http.Client();

  /// Longest wait for the first words, and between two pieces of an answer.
  static const _patience = Duration(seconds: 12);

  /// How much the model may think before it answers, fastest first; null
  /// leaves it to the model. Not every Flash model accepts every level (it
  /// answers 400), and `gemini-flash-latest` moves between models.
  static const _thinkingLevels = ['minimal', 'low', null];

  /// The first of [_thinkingLevels] the model accepted.
  static int _thinking = 0;

  @visibleForTesting
  static void resetThinking() => _thinking = 0;

  /// How long loaded cars, prices and bookings are reused.
  static const _contextLife = Duration(minutes: 1);
  Future<String>? _context;
  DateTime? _contextAt;

  /// Loads the settings and live data ahead of the first question, so
  /// sending a message only waits for the AI.
  Future<void> warmUp({bool admin = false}) async {
    try {
      final config = await _config();
      if (config.hasGemini) await _liveContext(admin: admin);
    } catch (e) {
      // The first question tries again.
      debugPrint('Assistant warm-up failed: $e');
    }
  }

  Future<String> _liveContext({required bool admin}) {
    final at = _contextAt;
    final current = _context;
    if (current != null &&
        at != null &&
        DateTime.now().difference(at) < _contextLife) {
      return current;
    }
    _contextAt = DateTime.now();
    final loading =
        (admin
                ? _data.adminStats().then((stats) => stats.toPrompt())
                : _data.customerContext())
            .timeout(_patience);
    // A failed read is not kept.
    loading.ignore();
    unawaited(
      loading.then<void>((_) {}, onError: (Object _) => _context = null),
    );
    return _context = loading;
  }

  /// Answers [input]; [history] is the conversation before it, oldest first.
  /// [onText] gets the answer so far each time more of it arrives.
  Future<ChatbotReply> generateReply(
    String input, {
    bool admin = false,
    List<ChatMessage> history = const [],
    void Function(String text)? onText,
  }) async {
    String? text;
    try {
      final config = await _config();
      if (!config.hasGemini) return await _fallbackReply(input, admin: admin);

      final context = await _liveContext(admin: admin);
      final response = await _ask(config, {
        'systemInstruction': {
          'parts': [
            {'text': assistantInstructions(admin: admin)},
          ],
        },
        'contents': [
          ...assistantConversation(history),
          {
            'role': 'user',
            'parts': [
              {'text': 'CONTEXT:\n$context\n\nUSER MESSAGE:\n$input'},
            ],
          },
        ],
      });
      if (response != null) {
        await for (final soFar in readStream(
          response.stream.timeout(_patience),
        )) {
          text = soFar;
          onText?.call(soFar);
        }
      }
    } catch (e) {
      // Words already on screen stay; otherwise the built-in answers help.
      debugPrint('Assistant answer interrupted: $e');
    }
    if (text == null) return _fallbackReply(input, admin: admin);
    return ChatbotReply(
      text: text,
      suggestions: admin ? adminSuggestions : ChatbotService.welcomeSuggestions,
    );
  }

  /// Starts a streamed answer; null when the AI service refuses.
  Future<http.StreamedResponse?> _ask(
    AppConfig config,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '${config.geminiModel}:streamGenerateContent?alt=sse',
    );
    while (true) {
      final level = _thinkingLevels[_thinking];
      final request = http.Request('POST', uri)
        // Key in a header, not the URL, so it stays out of proxy/server logs.
        ..headers.addAll({
          'Content-Type': 'application/json',
          'x-goog-api-key': config.geminiApiKey,
        })
        ..body = jsonEncode({
          ...body,
          'generationConfig': {
            'temperature': 0.4,
            // Thinking counts towards this too; 512 could cut an answer off
            // halfway.
            'maxOutputTokens': 2048,
            if (level != null) 'thinkingConfig': {'thinkingLevel': level},
          },
        });
      final response = await _client.send(request).timeout(_patience);
      if (response.statusCode == 200) return response;
      unawaited(response.stream.drain<void>().catchError((Object _) {}));
      debugPrint('Assistant refused: HTTP ${response.statusCode}');
      if (response.statusCode != 400 ||
          _thinking == _thinkingLevels.length - 1) {
        return null;
      }
      _thinking++;
    }
  }

  /// The answer so far, each time a streamed Gemini response adds to it.
  static Stream<String> readStream(Stream<List<int>> bytes) async* {
    final raw = StringBuffer();
    var last = '';
    final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
    await for (final line in lines) {
      if (!line.startsWith('data:')) continue;
      final data = line.substring(5).trim();
      if (data.isEmpty) continue;
      raw.write(_answerText(jsonDecode(data)));
      final text = _plain(raw.toString());
      if (text.isEmpty || text == last) continue;
      last = text;
      yield text;
    }
  }

  static List<String> get adminSuggestions => [
    tr('chipPendingBookings'),
    tr('chipFleetStatus'),
    tr('chipRevenue'),
  ];

  /// The built-in answers; an admin gets today's numbers instead of the
  /// customer help.
  Future<ChatbotReply> _fallbackReply(
    String input, {
    required bool admin,
  }) async {
    if (!admin) return _fallback.generateReply(input);
    return ChatbotReply(
      text: (await _data.adminStats()).toSummary(),
      suggestions: adminSuggestions,
    );
  }

  /// The answer text in one piece of a Gemini response, without the model's
  /// own thinking.
  static String _answerText(Object? json) {
    if (json is! Map) return '';
    final candidates = json['candidates'];
    if (candidates is! List || candidates.isEmpty) return '';
    final first = candidates.first;
    final content = first is Map ? first['content'] : null;
    final parts = content is Map ? content['parts'] : null;
    if (parts is! List) return '';
    return [
      for (final part in parts)
        if (part is Map && part['thought'] != true && part['text'] is String)
          part['text'] as String,
    ].join();
  }

  /// Removes Markdown marks, which the chat would show as stray asterisks,
  /// including one whose other half has not arrived yet.
  static String _plain(String text) => text
      .replaceAll(RegExp(r'^[ \t]*[*\-][ \t]+', multiLine: true), '• ')
      .replaceAll(RegExp(r'^#{1,6}[ \t]+', multiLine: true), '')
      .replaceAll('**', '')
      .replaceAll(RegExp(r'(^|\n)[ \t]*[*\-#]+$'), '')
      .replaceAll(RegExp(r'\*$'), '')
      .trim();
}
