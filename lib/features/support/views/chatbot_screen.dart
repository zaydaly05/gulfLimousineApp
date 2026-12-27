import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/language_picker.dart';
import '../models/chat_message.dart';
import '../services/chatbot_service.dart';
import '../services/gemini_chat_service.dart';
import '../view_models/chat_view_model.dart';

class ChatbotScreen extends StatefulWidget {
  final String? userName;
  final bool adminMode;

  /// The conversation to show; tests pass their own.
  @visibleForTesting
  final ChatViewModel? viewModel;

  const ChatbotScreen({
    super.key,
    this.userName,
    this.adminMode = false,
    this.viewModel,
  });

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final _vm =
      widget.viewModel ??
      ChatViewModel.forCurrentUser(
        userName: widget.userName,
        adminMode: widget.adminMode,
      );

  /// Messages that were already there when the chat opened; only later ones
  /// glide in.
  Set<String>? _old;

  @override
  void dispose() {
    _vm.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Back to the newest message; the list is reversed, so that is 0.
  void _scrollToNewest() {
    if (!_scrollController.hasClients || _scrollController.offset <= 0) return;
    if (reduceMotion(context)) return _scrollController.jumpTo(0);
    unawaited(
      _scrollController.animateTo(
        0,
        duration: MotionTokens.medium,
        curve: MotionTokens.enter,
      ),
    );
  }

  Future<void> _sendMessage(String text) async {
    if (_vm.isTyping || text.trim().isEmpty) return;
    _messageController.clear();
    _scrollToNewest();
    final replied = await _vm.send(text);
    if (replied == false && mounted) {
      ScaffoldMessenger.of(context).showInfo(tr('couldNotGetAReply'));
    }
  }

  Future<void> _clearChat() async {
    if (_vm.uid == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('delete')),
        content: Text(context.t('cannotBeUndone')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.t('delete')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _vm.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (_vm.uid == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.t('aiAssistant'))),
        body: Center(child: Text(context.t('signInBookings'))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('aiAssistant')),
            Text(
              context.t(widget.adminMode ? 'luxuryRides' : 'botOnline'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          const LanguageToggleButton(dark: true, showText: false),
          IconButton(
            tooltip: tr('clearChat'),
            onPressed: _clearChat,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                if (_vm.error != null) return ErrorView(error: _vm.error);
                if (_vm.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _conversation();
              },
            ),
          ),
          ListenableBuilder(
            listenable: _vm,
            builder: (context, _) => _ChatInput(
              controller: _messageController,
              enabled: !_vm.isTyping,
              suggestions: widget.adminMode
                  ? GeminiChatService.adminSuggestions
                  : ChatbotService.welcomeSuggestions,
              onSend: () => _sendMessage(_messageController.text),
              onSuggestionTap: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }

  /// The messages, newest at the bottom. The list is reversed, so it opens
  /// at the newest message and stays there while a reply grows.
  Widget _conversation() {
    final messages = _vm.messages;
    final old = _old ??= {for (final m in messages) m.id};
    final thinking = _vm.isThinking ? 1 : 0;
    return ListCascade(
      child: ListView.builder(
        controller: _scrollController,
        reverse: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        itemCount: messages.length + thinking,
        // Keeps each bubble's state when a new one pushes it up.
        findChildIndexCallback: (key) {
          final at = messages.lastIndexWhere((m) => ValueKey(m.id) == key);
          return at < 0 ? null : messages.length - 1 - at + thinking;
        },
        itemBuilder: (context, index) {
          if (index < thinking) {
            return const FadeSlideIn(
              // A new one each time, so it always glides in.
              from: EnterFrom.start,
              child: _TypingBubble(),
            );
          }
          final at = messages.length - 1 - (index - thinking);
          final message = messages[at];
          final key = ValueKey(message.id);
          final bubble = _MessageBubble(
            message: message,
            onSuggestionTap: _sendMessage,
            live: message.id == _vm.liveId,
            // Old suggestions are clutter once the chat moved on.
            showSuggestions: !_vm.isTyping && at == messages.length - 1,
          );
          if (old.contains(message.id)) {
            return KeyedSubtree(key: key, child: bubble);
          }
          return FadeSlideIn(
            key: key,
            duration: MotionTokens.medium,
            // Each side's messages come from that side.
            from: message.isUser ? EnterFrom.end : EnterFrom.start,
            child: bubble,
          );
        },
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  /// Being written right now: the words appear smoothly.
  final bool live;

  final ChatMessage message;
  final ValueChanged<String> onSuggestionTap;

  final bool showSuggestions;

  const _MessageBubble({
    required this.message,
    required this.onSuggestionTap,
    required this.showSuggestions,
    required this.live,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final time = DateFormat('HH:mm').format(message.timestamp);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser) ...[
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.accent,
                  child: Icon(
                    Icons.smart_toy_outlined,
                    color: Colors.black,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  // Leaves room on the other side, so it is clear at a
                  // glance who wrote what.
                  margin: EdgeInsetsDirectional.only(
                    start: isUser ? 40 : 0,
                    end: isUser ? 0 : 24,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? AppTheme.accent : Colors.white,
                    borderRadius: BorderRadiusDirectional.only(
                      topStart: const Radius.circular(18),
                      topEnd: const Radius.circular(18),
                      bottomStart: Radius.circular(isUser ? 18 : 4),
                      bottomEnd: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _WrittenText(
                    message.text,
                    live: live,
                    style: TextStyle(
                      color: isUser ? Colors.black : Colors.black87,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: 4,
              start: isUser ? 0 : 40,
              end: isUser ? 4 : 0,
            ),
            child: Text(
              time,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ),
          if (!isUser && showSuggestions && message.suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 8, start: 40),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cascadeIn(
                  message.suggestions
                      .map(
                        (suggestion) => ActionChip(
                          label: Text(suggestion),
                          onPressed: () => onSuggestionTap(suggestion),
                          backgroundColor: AppTheme.accent.withValues(
                            alpha: 0.12,
                          ),
                          labelStyle: const TextStyle(
                            color: AppTheme.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Message text. A [live] one is written out smoothly, because the AI sends
/// it in uneven pieces.
class _WrittenText extends StatelessWidget {
  final String text;
  final bool live;
  final TextStyle style;

  const _WrittenText(this.text, {required this.live, required this.style});

  @override
  Widget build(BuildContext context) {
    if (!live || reduceMotion(context)) {
      return SelectableText(text, style: style);
    }
    final characters = text.characters;
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: characters.length),
      duration: MotionTokens.long,
      builder: (context, shown, _) => SelectableText(
        shown >= characters.length ? text : characters.take(shown).string,
        style: style,
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.accent,
            child: Icon(
              Icons.smart_toy_outlined,
              color: Colors.black,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }
}

/// Three dots that light up in turn; still under reduce motion.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (index) {
          final lit = (_controller.value * 3).floor() == index;
          return Container(
            width: 8,
            height: 8,
            margin: EdgeInsetsDirectional.only(end: index == 2 ? 0 : 6),
            decoration: BoxDecoration(
              color: lit ? AppTheme.accent : Colors.grey.shade400,
              shape: BoxShape.circle,
            ),
          );
        }),
      ),
    );
  }
}

class _ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final List<String> suggestions;
  final VoidCallback onSend;
  final ValueChanged<String> onSuggestionTap;

  const _ChatInput({
    required this.controller,
    required this.enabled,
    required this.suggestions,
    required this.onSend,
    required this.onSuggestionTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: suggestions
                    .map(
                      (suggestion) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ActionChip(
                          label: Text(suggestion),
                          onPressed: enabled
                              ? () => onSuggestionTap(suggestion)
                              : null,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    // Long enough for any question; keeps a pasted page
                    // from being sent to the AI service.
                    maxLength: 500,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.send,
                    // Keeps the keyboard up, ready for the next question.
                    onEditingComplete: () {},
                    onSubmitted: enabled ? (_) => onSend() : null,
                    decoration: InputDecoration(
                      hintText: context.t('askAi'),
                      counterText: '',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppTheme.accent,
                  child: IconButton(
                    tooltip: context.t('send'),
                    onPressed: enabled ? onSend : null,
                    icon: const Icon(Icons.send, color: Colors.black),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
