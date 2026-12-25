import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/tiers.dart';
import 'theme.dart';

/// Procedural animated cyber-noir background with subtle grid lines,
/// diagonal neon scan beams, and floating data motes. Zero external bitmaps.
class VaultScene extends StatefulWidget {
  final int blocks;
  final Widget child;

  const VaultScene({
    super.key,
    required this.blocks,
    required this.child,
  });

  @override
  State<VaultScene> createState() => _VaultSceneState();
}

class _VaultSceneState extends State<VaultScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layer = SecurityLayer.forBlocks(widget.blocks);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 700),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            layer.topColor,
            VaultColors.voidBg,
            layer.bottomColor,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _NeonGridPainter(
                    progress: _controller.value,
                    accent: layer.accent,
                  ),
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _NeonGridPainter extends CustomPainter {
  final double progress;
  final Color accent;

  const _NeonGridPainter({
    required this.progress,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Soft radial corner glows
    final topGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.14),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.18, size.height * 0.08),
          radius: size.width * 0.72,
        ),
      );
    canvas.drawRect(Offset.zero & size, topGlow);

    final bottomGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          VaultColors.violet.withValues(alpha: 0.12),
          VaultColors.violet.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.85, size.height * 0.90),
          radius: size.width * 0.65,
        ),
      );
    canvas.drawRect(Offset.zero & size, bottomGlow);

    // 2. Subtle architectural grid
    const spacing = 44.0;
    final gridPaint = Paint()
      ..color = accent.withValues(alpha: 0.045)
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    final yOffset = (progress * spacing) % spacing;
    for (double y = -spacing + yOffset; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 3. Slow drifting diagonal neon scan beam
    final beamX = size.width * (-0.3 + progress * 1.6);
    final beamPath = Path()
      ..moveTo(beamX - 40, 0)
      ..lineTo(beamX + 60, 0)
      ..lineTo(beamX - 100, size.height)
      ..lineTo(beamX - 200, size.height)
      ..close();
    final beamPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accent.withValues(alpha: 0.0),
          accent.withValues(alpha: 0.05),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(beamPath, beamPaint);

    // 4. Floating neon signal nodes
    final dotPaint = Paint();
    for (var i = 0; i < 12; i++) {
      final seed = i * 1.37;
      final px = ((i * 0.19 + math.sin(progress * math.pi * 2 + seed) * 0.03) % 1.0) * size.width;
      final py = ((1.0 - ((progress * (0.4 + (i % 3) * 0.2) + i * 0.13) % 1.0))) * size.height;
      final r = 1.6 + (i % 3) * 1.1;
      final c = i.isEven ? accent : VaultColors.violet;
      dotPaint.color = c.withValues(alpha: 0.28 + (i % 3) * 0.1);
      canvas.drawCircle(Offset(px, py), r, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_NeonGridPainter old) =>
      old.progress != progress || old.accent != accent;
}
