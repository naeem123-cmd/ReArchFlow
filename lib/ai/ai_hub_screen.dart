
import 'package:flutter/material.dart';

import 'ai_assistant_screen.dart';
import 'ai_chat_history_screen.dart';
import 'ai_project_summary_screen.dart';
import 'ai_remark_to_task_screen.dart';

class AIHubScreen extends StatelessWidget {
  final String projectId;
  final String projectName;

  const AIHubScreen({
    super.key,
    this.projectId = '',
    this.projectName = 'General AI Workspace',
  });

  static const Color gold = Color(0xFFD5B878);
  static const Color background = Color(0xFF080A0C);
  static const Color surface = Color(0xFF151719);

  bool get hasProject => projectId.trim().isNotEmpty;

  void openAssistant(
      BuildContext context, {
        String prompt = '',
      }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AIAssistantScreen(
          projectId: projectId,
          initialPrompt: prompt,
        ),
      ),
    );
  }

  void openHistory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AIChatHistoryScreen(),
      ),
    );
  }

  void openSummary(BuildContext context) {
    if (!hasProject) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AIProjectSummaryScreen(
          projectId: projectId,
          projectName: projectName,
        ),
      ),
    );
  }

  void openRemarkToTask(BuildContext context) {
    if (!hasProject) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AIRemarkToTaskScreen(
          projectId: projectId,
          projectName: projectName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: gold),
            SizedBox(width: 10),
            Text(
              'ReArch AI Hub',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => openHistory(context),
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Chat History',
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 750;

            return SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 28 : 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1150,
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      _hero(context, wide),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: _quickButton(
                              Icons.add_comment_rounded,
                              'New Chat',
                                  () => openAssistant(context),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _quickButton(
                              Icons.history_rounded,
                              'History',
                                  () => openHistory(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'AI WORKSPACE',
                        style: TextStyle(
                          color: gold,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Intelligent tools for your projects',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _tools(context, wide),
                      const SizedBox(height: 22),
                      _projectInfo(),
                      const SizedBox(height: 16),
                      _footer(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, bool wide) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF30271A),
            Color(0xFF191B1D),
            Color(0xFF0D1012),
          ],
        ),
        border: Border.all(
          color: gold.withOpacity(0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: gold.withOpacity(0.08),
            blurRadius: 25,
          ),
        ],
      ),
      child: wide
          ? Row(
        children: [
          Expanded(
            flex: 3,
            child: _heroText(context),
          ),
          const Expanded(
            flex: 2,
            child: ReArchRobot(),
          ),
        ],
      )
          : Column(
        children: [
          const ReArchRobot(),
          const SizedBox(height: 12),
          _heroText(context),
        ],
      ),
    );
  }

  Widget _heroText(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: gold.withOpacity(0.12),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: gold.withOpacity(0.4),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome,
                size: 15,
                color: gold,
              ),
              SizedBox(width: 7),
              Text(
                'INTRODUCING REARCH AI',
                style: TextStyle(
                  color: gold,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Your Intelligent\n'),
              TextSpan(
                text: 'Design Assistant.',
                style: TextStyle(color: gold),
              ),
            ],
          ),
          style: TextStyle(
            color: Colors.white,
            fontSize: 29,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 13),
        const Text(
          'Think smarter. Design better. Build with confidence. '
              'Your AI workspace for architecture, interiors '
              'and construction.',
          style: TextStyle(
            color: Colors.white70,
            height: 1.6,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          projectName,
          style: const TextStyle(
            color: gold,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => openAssistant(context),
            icon: const Icon(Icons.chat_rounded),
            label: const Text('Start chatting with ReArch AI'),
            style: ElevatedButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: const Color(0xFF171717),
              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _quickButton(
      IconData icon,
      String title,
      VoidCallback onTap,
      ) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: gold.withOpacity(0.25),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: gold),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tools(BuildContext context, bool wide) {
    final items = [
      _Tool(
        Icons.smart_toy_rounded,
        'AI Assistant',
        'Ask questions about design and projects.',
        gold,
            () => openAssistant(context),
      ),
      _Tool(
        Icons.lightbulb_outline_rounded,
        'Design Ideas',
        'Explore styles, layouts and concepts.',
        const Color(0xFFE6B86C),
            () => openAssistant(
          context,
          prompt: 'Help me explore architecture and interior design ideas.',
        ),
      ),
      _Tool(
        Icons.layers_rounded,
        'Material Guide',
        'Compare finishes and materials.',
        const Color(0xFF83B8D8),
            () => openAssistant(
          context,
          prompt: 'Help me compare interior materials and finishes.',
        ),
      ),
      _Tool(
        Icons.analytics_rounded,
        'AI Project Summary',
        'Review project progress and updates.',
        const Color(0xFF83CBA5),
            () => openSummary(context),
        enabled: hasProject,
      ),
      _Tool(
        Icons.checklist_rounded,
        'AI Task Planning',
        'Generate project task suggestions.',
        const Color(0xFFE6B86C),
            () => openAssistant(
          context,
          prompt: 'Help me prepare a detailed project task plan.',
        ),
      ),
      _Tool(
        Icons.description_rounded,
        'Meeting Minutes',
        'Organise decisions and action items.',
        const Color(0xFFB7A1E8),
            () => openAssistant(
          context,
          prompt: 'Help me organise meeting minutes and action items.',
        ),
      ),
      _Tool(
        Icons.task_alt_rounded,
        'Remark to Task Ideas',
        'Convert site remarks into task ideas.',
        const Color(0xFFE6B86C),
            () => openRemarkToTask(context),
        enabled: hasProject,
      ),
      _Tool(
        Icons.history_rounded,
        'Chat History',
        'Reopen previous AI conversations.',
        const Color(0xFFB7A1E8),
            () => openHistory(context),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: wide ? 2 : 1,
        mainAxisExtent: 105,
        crossAxisSpacing: 13,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return Opacity(
          opacity: item.enabled ? 1 : 0.4,
          child: Material(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: item.enabled ? item.onTap : null,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: item.color.withOpacity(0.22),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 47,
                      width: 47,
                      decoration: BoxDecoration(
                        color: item.color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        item.icon,
                        color: item.color,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            item.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.white38,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _projectInfo() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: gold.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.architecture_rounded,
            color: gold,
            size: 28,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PROJECT CONTEXT',
                  style: TextStyle(
                    color: gold,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  projectName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            hasProject
                ? Icons.check_circle
                : Icons.info_outline,
            color: hasProject
                ? Colors.greenAccent
                : Colors.white38,
          ),
        ],
      ),
    );
  }

  Widget _footer() {
    return const Padding(
      padding: EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: gold,
            size: 19,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Review AI-generated suggestions before using them '
                  'for actual project decisions.',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tool {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  const _Tool(
      this.icon,
      this.title,
      this.subtitle,
      this.color,
      this.onTap, {
        this.enabled = true,
      });
}

// ============================================================
// REARCH AI ROBOT — DRAWN ENTIRELY IN FLUTTER
// No external image or asset required.
// ============================================================

class ReArchRobot extends StatelessWidget {
  const ReArchRobot({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 255,
      width: double.infinity,
      child: CustomPaint(
        painter: _RobotPainter(),
      ),
    );
  }
}

class _RobotPainter extends CustomPainter {
  static const gold = Color(0xFFD5B878);
  static const dark = Color(0xFF111416);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          gold.withOpacity(0.20),
          gold.withOpacity(0.04),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: center,
          radius: size.height * 0.48,
        ),
      );

    canvas.drawCircle(
      center,
      size.height * 0.48,
      glow,
    );

    final outline = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF41474A),
          Color(0xFF171B1D),
          Color(0xFF090B0D),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(
        Rect.fromCenter(
          center: center,
          width: 170,
          height: 190,
        ),
      );

    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center.translate(0, 42),
        width: 112,
        height: 120,
      ),
      const Radius.circular(32),
    );

    // Body
    canvas.drawRRect(body, bodyPaint);
    canvas.drawRRect(body, outline);

    // Shoulder plates
    final shoulderPaint = Paint()
      ..color = const Color(0xFF242A2D);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(-65, 10),
          width: 34,
          height: 63,
        ),
        const Radius.circular(13),
      ),
      shoulderPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(65, 10),
          width: 34,
          height: 63,
        ),
        const Radius.circular(13),
      ),
      shoulderPaint,
    );

    // Arms
    canvas.drawLine(
      center.translate(-55, 4),
      center.translate(-75, 57),
      outline..strokeWidth = 13,
    );

    canvas.drawLine(
      center.translate(55, 4),
      center.translate(75, 57),
      outline..strokeWidth = 13,
    );

    // Head
    final head = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center.translate(0, -48),
        width: 145,
        height: 100,
      ),
      const Radius.circular(35),
    );

    canvas.drawRRect(head, bodyPaint);
    canvas.drawRRect(head, outline..strokeWidth = 3);

    // Visor
    final visor = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center.translate(0, -48),
        width: 116,
        height: 52,
      ),
      const Radius.circular(22),
    );

    canvas.drawRRect(
      visor,
      Paint()..color = const Color(0xFF030607),
    );

    canvas.drawRRect(
      visor,
      Paint()
        ..color = gold.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Eyes
    final eyePaint = Paint()
      ..color = const Color(0xFFFFD987)
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        8,
      );

    canvas.drawCircle(
      center.translate(-25, -48),
      8,
      eyePaint,
    );

    canvas.drawCircle(
      center.translate(25, -48),
      8,
      eyePaint,
    );

    // Chest emblem
    final emblem = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    canvas.drawCircle(
      center.translate(0, 38),
      22,
      emblem,
    );

    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'R',
        style: TextStyle(
          color: gold,
          fontSize: 27,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    textPainter.paint(
      canvas,
      center.translate(
        -textPainter.width / 2,
        22,
      ),
    );

    // Neck
    canvas.drawRect(
      Rect.fromCenter(
        center: center.translate(0, 5),
        width: 34,
        height: 13,
      ),
      Paint()..color = gold.withOpacity(0.65),
    );

    // Base glow
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 112),
        width: 140,
        height: 13,
      ),
      Paint()
        ..color = gold.withOpacity(0.25)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          10,
        ),
    );

    // Floating particles
    final particle = Paint()..color = gold;

    for (final offset in [
      center.translate(-91, -91),
      center.translate(90, -72),
      center.translate(-95, 62),
      center.translate(97, 35),
    ]) {
      canvas.drawCircle(offset, 2.5, particle);
    }
  }

  @override
  bool shouldRepaint(covariant _RobotPainter oldDelegate) {
    return false;
  }
}
