// AI ASSISTANT — premium "feels like real AI" upgrade, still FREE (no API
// calls, no cost). Typing indicator, suggested prompts, glowing bot avatar.
// Swap getAIResponse() for a real API call later when ready to spend.

import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_glow_background.dart';

class AIAssistantScreen extends StatefulWidget {
  final String projectId;

  const AIAssistantScreen({super.key, required this.projectId});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen> with SingleTickerProviderStateMixin {
  final TextEditingController controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, String>> messages = [];
  bool isTyping = false;

  late final AnimationController _glowPulse;

  final List<String> suggestedPrompts = [
    "Suggest a modern living room design",
    "What materials work for a budget kitchen?",
    "Estimate cost for a 2BHK interior",
    "Best lighting for a bedroom",
  ];

  @override
  void initState() {
    super.initState();
    _glowPulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowPulse.dispose();
    controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String getAIResponse(String input) {
    input = input.toLowerCase();

    if (input.contains("design")) {
      return "Go with a modern minimal look — neutral tones (warm white, greige), one accent wall, and layered lighting (ambient + task + accent) to add depth without clutter.";
    }
    if (input.contains("material")) {
      return "For durability on a budget: plywood + laminate for cabinetry, vitrified tiles for flooring, and PU paint for a smooth premium finish without solid-wood cost.";
    }
    if (input.contains("cost") || input.contains("budget") || input.contains("estimate")) {
      return "Rough estimate: ₹1,500–₹3,000 per sq ft depending on finish level. A 2BHK (~900 sq ft) typically lands between ₹13.5L–₹27L all-in.";
    }
    if (input.contains("lighting")) {
      return "Layer three types: ambient (ceiling), task (reading/work areas), and accent (warm LED strips along coves or shelves) — this alone makes a space feel premium.";
    }
    if (input.contains("kitchen")) {
      return "For a budget kitchen: modular laminate cabinets, granite or quartz counter, and an L-shaped or parallel layout to maximize a small footprint.";
    }
    if (input.contains("bedroom")) {
      return "Keep bedrooms calm: soft warm lighting, a low-contrast palette, and built-in wardrobes with matte finishes to reduce visual noise.";
    }

    return "Good question — for a more specific answer, tell me the room type, your budget range, and the style you're going for (modern, minimal, traditional, etc).";
  }

  Future<void> sendMessage([String? preset]) async {
    final text = (preset ?? controller.text).trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add({"user": text});
      isTyping = true;
    });
    controller.clear();
    _scrollToBottom();

    // Simulated "thinking" delay so replies feel considered, not instant/fake
    await Future.delayed(Duration(milliseconds: 600 + (text.length * 8).clamp(0, 900)));

    if (!mounted) return;

    setState(() {
      messages.add({"ai": getAIResponse(text)});
      isTyping = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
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
            boxShadow: [BoxShadow(color: AppColors.glowPurple.withOpacity(glow), blurRadius: 16, spreadRadius: 1)],
          ),
          child: child,
        );
      },
      child: Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [AppColors.glowPurple, AppColors.glowBlue]),
        ),
        child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 16),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: AppColors.glass, borderRadius: BorderRadius.circular(16)),
          child: _Dots(),
        ),
      ],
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 18),
                    ),
                    _botAvatar(),
                    const SizedBox(width: 10),
                    const Text("Design AI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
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
                  itemBuilder: (_, i) {
                    if (i == messages.length && isTyping) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Align(alignment: Alignment.centerLeft, child: _typingIndicator()),
                      );
                    }

                    final msg = messages[i];
                    final isUser = msg.containsKey("user");

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (!isUser) ...[_botAvatar(), const SizedBox(width: 8)],
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  gradient: isUser
                                      ? const LinearGradient(colors: [AppColors.primary, Color(0xFFFFA65C)])
                                      : null,
                                  color: isUser ? null : AppColors.glass,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  isUser ? msg["user"]! : msg["ai"]!,
                                  style: TextStyle(color: isUser ? Colors.black : Colors.white, height: 1.4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              if (messages.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestedPrompts.map((p) {
                      return GestureDetector(
                        onTap: () => sendMessage(p),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.glass,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: Text(p, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ),
                      );
                    }).toList(),
                  ),
                ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldDeep,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: "Ask about design, materials, cost...",
                            hintStyle: TextStyle(color: AppColors.textHint),
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => sendMessage(),
                        ),
                      ),
                      Container(
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        child: IconButton(
                          icon: const Icon(Icons.send_rounded, color: Colors.black, size: 20),
                          onPressed: () => sendMessage(),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _botAvatar(),
          const SizedBox(height: 16),
          const Text("Ask me about your interior project", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text("Design ideas, materials, or budget estimates", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
        ],
      ),
    );
  }
}

// Animated three-dot "typing..." indicator
class _Dots extends StatefulWidget {
  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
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
          children: List.generate(3, (i) {
            final t = ((_controller.value * 3) - i) % 3;
            final opacity = (t < 1) ? (0.3 + t * 0.7) : (t < 2 ? 1.0 : 0.3);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Opacity(
                opacity: opacity.clamp(0.3, 1.0),
                child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white70, shape: BoxShape.circle)),
              ),
            );
          }),
        );
      },
    );
  }
}