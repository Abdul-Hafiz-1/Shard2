import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/shard_style.dart';

class AtmosphericGlow extends StatefulWidget {
  final Widget? child;

  const AtmosphericGlow({Key? key, this.child}) : super(key: key);

  @override
  State<AtmosphericGlow> createState() => _AtmosphericGlowState();
}

class _AtmosphericGlowState extends State<AtmosphericGlow>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            // Pitch Black Base
            Container(color: ShardColors.background(isDark)),

            // Centered Deep Navy/Indigo Radial Glow (Neural Expressive Style)
            Center(
              child: Container(
                width: 750 + 80 * math.sin(_controller.value * 2 * math.pi),
                height: 750 + 80 * math.sin(_controller.value * 2 * math.pi),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF1B224E).withOpacity(
                        0.24 + 0.04 * math.sin(_controller.value * 2 * math.pi),
                      ),
                      const Color(0xFF090B1E).withOpacity(0.06),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.6, 1.0],
                  ),
                ),
              ),
            ),

            // Concentrated Bottom-Center Neural Expressive Input Glow
            Positioned(
              bottom: -200,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 600,
                  height: 500,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF1F2E6F).withOpacity(
                          0.35 +
                              0.05 *
                                  math.sin(
                                    (_controller.value + 0.25) * 2 * math.pi,
                                  ),
                        ),
                        const Color(0xFF0C133A).withOpacity(0.08),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            if (widget.child != null) widget.child!,
          ],
        );
      },
    );
  }
}
