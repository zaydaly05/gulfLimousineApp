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
  int _shownCount = 0;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_followConversation);
  }

  @override
  void dispose() {
    _vm.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Scrolls down when a message arrives or the typing bubble appears.
  void _followConversation() {
    final count = _vm.messages.length + (_vm.isTyping ? 1 : 0);
    if (count > _shownCount) unawaited(_scrollToBottom());
    _shownCount = count;
  }

  Future<void> _scrollToBottom() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _sendMessage(String text) async {
    if (_vm.isTyping || text.trim().isEmpty) return;
    _messageController.clear();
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
                final messages = _vm.messages;
                final isTyping = _vm.isTyping;

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: messages.length + (isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (isTyping && index == messages.length) {
                      return const FadeSlideIn(
                        key: ValueKey('typing'),
                        from: EnterFrom.start,
                        child: _TypingBubble(),
                      );
                    }

                    final bubble = _MessageBubble(
                      message: messages[index],
                      onSuggestionTap: _sendMessage,
                      // Old suggestions are clutter once the chat moved on.
                      showSuggestions:
                          !isTyping && index == messages.length - 1,
                    );
                    // Only the newest message glides in; older ones are
                    // already on screen (and would replay when scrolled
                    // back into view).
                    if (index != messages.length - 1) return bubble;
                    return FadeSlideIn(
                      key: ValueKey('message-$index'),
                      duration: MotionTokens.medium,
                      // Each side's messages come from that side.
                      from: messages[index].isUser
                          ? EnterFrom.end
                          : EnterFrom.start,
                      child: bubble,
                    );
                  },
                );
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
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final ValueChanged<String> onSuggestionTap;

  final bool showSuggestions;

  const _MessageBubble({
    required this.message,
    required this.onSuggestionTap,
    required this.showSuggestions,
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
                  child: SelectableText(
                    message.text,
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
                    enabled: enabled,
                    minLines: 1,
                    maxLines: 4,
                    // Long enough for any question; keeps a pasted page
                    // from being sent to the AI service.
                    maxLength: 500,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.send,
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
