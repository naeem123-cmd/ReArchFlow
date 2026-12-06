
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AmbientGlowBackground extends StatefulWidget {
  final Widget child;

  const AmbientGlowBackground({
    super.key,
    required this.child,
  });

  @override
  State<AmbientGlowBackground> createState() =>
      _AmbientGlowBackgroundState();
}

class _AmbientGlowBackgroundState
    extends State<AmbientGlowBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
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
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.scaffold),

        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = _controller.value;

              return Stack(
                children: [
                  Positioned(
                    top: -90 + (t * 25),
                    left: -80 + (t * 20),
                    child: _glow(
                      260,
                      AppColors.primary,
                    ),
                  ),
                  Positioned(
                    bottom: -120 - (t * 20),
                    right: -80 + (t * 20),
                    child: _glow(
                      280,
                      const Color(0xFF777777),
                    ),
                  ),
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
