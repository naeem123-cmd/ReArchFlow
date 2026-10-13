// AMBIENT GLOW BACKGROUND — FIX: background layer now uses Positioned.fill
// so it truly fills the entire screen. Previously the plain Container had no
// width/height, so under loose Stack constraints it could collapse to zero
// size, letting Scaffold's default white show through as edges/borders.

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AmbientGlowBackground extends StatefulWidget {
  final Widget child;

  const AmbientGlowBackground({super.key, required this.child});

  @override
  State<AmbientGlowBackground> createState() => _AmbientGlowBackgroundState();
}

class _AmbientGlowBackgroundState extends State<AmbientGlowBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color.withOpacity(0.35), color.withOpacity(0.0)]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand, // 🔧 FIX: force this Stack to fill all available space
      children: [
        // 🔧 FIX: Positioned.fill guarantees full coverage regardless of constraints
        const Positioned.fill(
          child: ColoredBox(color: AppColors.scaffoldDeep),
        ),

        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              return Stack(
                children: [
                  Positioned(top: -80 + (t * 30), left: -60 - (t * 20), child: _glow(220, AppColors.glowBlue)),
                  Positioned(top: 120 - (t * 20), right: -90 + (t * 30), child: _glow(260, AppColors.glowPurple)),
                  Positioned(bottom: -100 - (t * 20), left: 40 + (t * 30), child: _glow(240, AppColors.glowTeal)),
                ],
              );
            },
          ),
        ),

        widget.child,
      ],
    );
  }
}