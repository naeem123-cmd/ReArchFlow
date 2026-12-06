
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'ai_chat_history_store.dart';
import 'ai_chat_history_screen.dart';

import '../theme/app_colors.dart';
import '../widgets/ambient_glow_background.dart';

class AIAssistantScreen extends StatefulWidget {
  final String projectId;
  final String initialPrompt;
  final String? conversationId;

  const AIAssistantScreen({
    super.key,
    required this.projectId,
    this.initialPrompt = '',
    this.conversationId,
  });

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, String>> messages = [];

  bool isTyping = false;
  bool _initialPromptSent = false;
  late String _conversationId;
  bool _historyLoaded = false;

  String? errorMessage;
  String? _lastFailedMessage;

  late final AnimationController _glowPulse;

  final List<String> suggestedPrompts = const [
    'Suggest a modern living room design',
    'What materials work for a budget kitchen?',
    'Estimate cost for a 2BHK interior',
    'Best lighting for a bedroom',
  ];

  @override
  void initState() {
    super.initState();

    controller.text = widget.initialPrompt;
    _conversationId = widget.conversationId ??
        '${DateTime.now().microsecondsSinceEpoch}_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}';
    _loadSavedConversation();

    _glowPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    if (widget.initialPrompt.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _initialPromptSent) return;

        _initialPromptSent = true;
        _sendInitialPromptWhenReady();
      });
    }
  }

  Future<void> _sendInitialPromptWhenReady() async {
    while (mounted && !_historyLoaded) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    if (!mounted || messages.isNotEmpty) return;
    await sendMessage(widget.initialPrompt);
  }

  Future<void> _loadSavedConversation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && widget.conversationId != null) {
      final saved = await AIChatHistoryStore.load(user.uid, _conversationId);
      if (mounted && saved != null) {
        final raw = saved['messages'];
        if (raw is List) {
          messages
            ..clear()
            ..addAll(raw.whereType<Map>().map((item) => Map<String, String>.from(
              item.map((key, value) => MapEntry(key.toString(), value.toString())),
            )));
        }
        if (mounted) setState(() {});
        _scrollToBottom();
      }
    }
    _historyLoaded = true;
  }

  Future<void> _saveConversation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || messages.isEmpty) return;
    String title = 'New conversation';
    for (final message in messages) {
      if (message['user']?.trim().isNotEmpty == true) {
        title = message['user']!.trim();
        if (title.length > 48) title = '${title.substring(0, 48)}…';
        break;
      }
    }
    try {
      await AIChatHistoryStore.save(user.uid, {
        'id': _conversationId,
        'title': title,
        'projectId': widget.projectId,
        'updatedAt': DateTime.now().toIso8601String(),
        'messages': messages.map((item) => Map<String, String>.from(item)).toList(),
      });
    } catch (_) {
      // Keep the current conversation visible if Firestore is temporarily unavailable.
    }
  }

  Future<void> _openHistory() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await _saveConversation();
    if (!mounted) return;
    final selected = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => const AIChatHistoryScreen(),
      ),
    );
    if (!mounted || selected == null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AIAssistantScreen(
          projectId: (selected['projectId'] ?? '').toString(),
          conversationId: (selected['id'] ?? '').toString(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _glowPulse.dispose();
    controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<String> _streamAIResponse() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Please log in again to use ReArch AI.');

    final firebaseProjectId = Firebase.app().options.projectId;
    if (firebaseProjectId.isEmpty) throw Exception('Firebase project configuration is missing.');

    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Could not verify your session. Please log in again.');
    }

    final uri = Uri.parse('https://us-central1-$firebaseProjectId.cloudfunctions.net/askDesignAI');
    final history = <Map<String, String>>[];
    final recentMessages = messages.length > 24 ? messages.sublist(messages.length - 24) : messages;
    for (final message in recentMessages) {
      if (message['user']?.isNotEmpty == true) {
        history.add({'role': 'user', 'content': message['user']!});
      } else if (message['ai']?.isNotEmpty == true) {
        history.add({'role': 'assistant', 'content': message['ai']!});
      }
    }

    final request = http.Request('POST', uri)
      ..headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
        'Accept': 'text/event-stream',
      })
      ..body = jsonEncode({'projectId': widget.projectId, 'messages': history, 'stream': true});

    final client = http.Client();
    var fullReply = '';
    try {
      final streamed = await client.send(request).timeout(const Duration(seconds: 60));
      if (streamed.statusCode != 200) {
        final body = await streamed.stream.bytesToString();
        Map<String, dynamic> data = <String, dynamic>{};
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map<String, dynamic>) data = decoded;
        } catch (_) {}
        if (streamed.statusCode == 401) throw Exception('Your session expired. Please log in again.');
        if (streamed.statusCode == 403) throw Exception('You do not have access to this project.');
        if (streamed.statusCode == 404) throw Exception('AI service not found. Check the deployed endpoint.');
        if (streamed.statusCode == 429) throw Exception('Too many requests. Please wait and try again.');
        throw Exception((data['error'] ?? 'AI is temporarily unavailable (${streamed.statusCode}).').toString());
      }

      await for (final line in streamed.stream.transform(utf8.decoder).transform(const LineSplitter())) {
        if (!line.startsWith('data:')) continue;
        final payload = line.substring(5).trim();
        if (payload.isEmpty || payload == '[DONE]') continue;
        final event = jsonDecode(payload);
        if (event is! Map<String, dynamic>) continue;
        if (event['error'] is String) throw Exception(event['error']);
        final delta = event['delta'];
        if (delta is String && delta.isNotEmpty) {
          fullReply += delta;
          if (mounted) {
            setState(() {
              if (messages.isNotEmpty && messages.last.containsKey('ai')) {
                messages[messages.length - 1]['ai'] = fullReply;
              }
            });
            _scrollToBottom();
          }
        }
      }
    } on TimeoutException {
      throw Exception('The AI request timed out. Please try again.');
    } on http.ClientException {
      throw Exception('Unable to connect to ReArch AI. Check your internet connection.');
    } finally {
      client.close();
    }

    if (fullReply.trim().isEmpty) throw Exception('The AI returned an empty response.');
    return fullReply.trim();
  }

  Future<void> sendMessage([String? preset]) async {
    if (isTyping) return;
    final text = (preset ?? controller.text).trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add({'user': text});
      messages.add({'ai': ''});
      isTyping = true;
      errorMessage = null;
      _lastFailedMessage = null;
    });
    controller.clear();
    await _saveConversation();
    _scrollToBottom();

    try {
      final reply = await _streamAIResponse();
      if (!mounted) return;
      setState(() {
        if (messages.isNotEmpty && messages.last.containsKey('ai')) {
          messages[messages.length - 1]['ai'] = reply;
        }
        isTyping = false;
      });
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      setState(() {
        if (messages.isNotEmpty && messages.last.containsKey('ai')) {
          messages.removeLast();
        }
        isTyping = false;
        errorMessage = message;
        _lastFailedMessage = text;
      });
    }
    await _saveConversation();
    _scrollToBottom();
  }

  Future<void> _retryLastMessage() async {
    if (isTyping) return;

    final failedMessage = _lastFailedMessage;
    if (failedMessage == null || failedMessage.isEmpty) return;

    setState(() {
      if (messages.isNotEmpty &&
          messages.last['user'] == failedMessage) {
        messages.removeLast();
      }

      errorMessage = null;
      _lastFailedMessage = null;
    });

    await sendMessage(failedMessage);
  }

  void _startNewConversation() {
    if (isTyping) return;

    setState(() {
      _conversationId = '${DateTime.now().microsecondsSinceEpoch}_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}';
      messages.clear();
      errorMessage = null;
      _lastFailedMessage = null;
      controller.clear();
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _botAvatar() {
    return AnimatedBuilder(
      animation: _glowPulse,
      builder: (context, child) {
        final glow = 0.3 + (_glowPulse.value * 0.3);

        return Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.glowPurple.withValues(alpha: glow),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          child: child,
        );
      },
      child: Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [AppColors.glowPurple, AppColors.glowBlue],
          ),
        ),
        child: const Icon(
          Icons.auto_awesome_rounded,
          color: Colors.white,
          size: 16,
        ),
      ),
    );
  }

  Widget _typingIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _botAvatar(),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const _Dots(),
        ),
      ],
    );
  }

  Widget _messageBubble(Map<String, String> message) {
    final isUser = message.containsKey('user');
    final text = isUser ? message['user']! : message['ai']!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            _botAvatar(),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.76,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                gradient: isUser
                    ? const LinearGradient(
                  colors: [
                    AppColors.primary,
                    Color(0xFFFFA65C),
                  ],
                )
                    : null,
                color: isUser ? null : AppColors.glass,
                borderRadius: BorderRadius.circular(16),
                border: isUser
                    ? null
                    : Border.all(color: AppColors.glassBorder),
              ),
              child: SelectableText(
                text,
                style: TextStyle(
                  color: isUser ? Colors.black : Colors.white,
                  height: 1.5,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _botAvatar(),
            const SizedBox(height: 18),
            const Text(
              'Your ReArch AI Assistant',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ask about interiors, materials, budgets, planning and project ideas.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: suggestedPrompts.map((prompt) {
                return ActionChip(
                  label: Text(prompt),
                  onPressed: isTyping ? null : () => sendMessage(prompt),
                  backgroundColor: AppColors.glass,
                  side: BorderSide(color: AppColors.glassBorder),
                  labelStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBanner() {
    if (errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.redAccent.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.redAccent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              errorMessage!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
          if (_lastFailedMessage != null)
            TextButton(
              onPressed: isTyping ? null : _retryLastMessage,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ),
                    _botAvatar(),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ReArch AI',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Architecture • Interior • Planning',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Chat history',
                      onPressed: isTyping ? null : _openHistory,
                      icon: const Icon(
                        Icons.history_rounded,
                        color: Colors.white70,
                      ),
                    ),
                    IconButton(
                      tooltip: 'New conversation',
                      onPressed: isTyping ? null : _startNewConversation,
                      icon: const Icon(
                        Icons.add_comment_outlined,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: messages.isEmpty
                    ? _emptyState()
                    : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length + (isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == messages.length && isTyping) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _typingIndicator(),
                        ),
                      );
                    }

                    return _messageBubble(messages[index]);
                  },
                ),
              ),
              _errorBanner(),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldDeep,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                  border: Border(
                    top: BorderSide(color: AppColors.glassBorder),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        enabled: !isTyping,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(color: Colors.white),
                        onSubmitted: (_) => sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Ask ReArch AI anything...',
                          hintStyle: TextStyle(color: AppColors.textHint),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        tooltip: 'Send message',
                        onPressed: isTyping ? null : () => sendMessage(),
                        icon: Icon(
                          isTyping
                              ? Icons.hourglass_top_rounded
                              : Icons.send_rounded,
                          color: Colors.black,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatefulWidget {
  const _Dots();

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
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
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final t = ((_controller.value * 3) - index) % 3;
            final opacity =
            t < 1 ? (0.3 + t * 0.7) : (t < 2 ? 1.0 : 0.3);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Opacity(
                opacity: opacity.clamp(0.3, 1.0),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.white70,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

