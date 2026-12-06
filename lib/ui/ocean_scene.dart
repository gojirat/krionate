import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/tiers.dart';
import 'theme.dart';

class OceanScene extends StatefulWidget {
  final int depthMeters;
  final Widget child;

  const OceanScene({
    super.key,
    required this.depthMeters,
    required this.child,
  });

  @override
  State<OceanScene> createState() => _OceanSceneState();
}

class _OceanSceneState extends State<OceanScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _primaryCreatureForDepth(int meters) {
    if (meters >= 4500) return 'assets/art/creatures/jelly_violet.png';
    if (meters >= 2800) return 'assets/art/creatures/manta.png';
    if (meters >= 1600) return 'assets/art/creatures/jelly_pink.png';
    if (meters >= 700) return 'assets/art/creatures/turtle.png';
    return 'assets/art/creatures/fish_clown.png';
  }

  String _secondaryCreatureForDepth(int meters) {
    if (meters >= 4000) return 'assets/art/creatures/shark.png';
    if (meters >= 2000) return 'assets/art/creatures/jelly_blue.png';
    if (meters >= 900) return 'assets/art/creatures/fish_angel.png';
    return 'assets/art/creatures/fish_tang.png';
  }

  @override
  Widget build(BuildContext context) {
    final zone = OceanZone.forDepth(widget.depthMeters);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 750),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(zone.topColor, GlimmerColors.abyss, 0.28)!,
            Color.lerp(zone.bottomColor, GlimmerColors.abyss, 0.45)!,
            GlimmerColors.abyss,
          ],
          stops: const [0.0, 0.58, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (zone.farAsset != null)
            Opacity(
              opacity: 0.24,
              child: Image.asset(
                zone.farAsset!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
              ),
            ),
          if (zone.midAsset != null)
            Opacity(
              opacity: 0.30,
              child: Image.asset(
                zone.midAsset!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
              ),
            ),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                return Stack(
                  children: [
                    CustomPaint(
                      size: Size.infinite,
                      painter: _LightRaysPainter(
                        progress: t,
                        intensity: (1.0 - (widget.depthMeters / 6500))
                            .clamp(0.18, 0.85),
                      ),
                    ),
                    _BubbleFloat(
                      progress: t,
                      xFraction: 0.12,
                      phase: 0.08,
                      asset: 'assets/art/effects/bubble_08.png',
                      size: 16,
                    ),
                    _BubbleFloat(
                      progress: t,
                      xFraction: 0.84,
                      phase: 0.42,
                      asset: 'assets/art/effects/bubble_12.png',
                      size: 20,
                    ),
                    _BubbleFloat(
                      progress: t,
                      xFraction: 0.52,
                      phase: 0.68,
                      asset: 'assets/art/effects/bubble_06.png',
                      size: 12,
                    ),
                    _BubbleFloat(
                      progress: t,
                      xFraction: 0.30,
                      phase: 0.85,
                      asset: 'assets/art/effects/bubble_04.png',
                      size: 10,
                    ),
                    _CreatureDrift(
                      progress: t,
                      yFraction: 0.18,
                      asset: _primaryCreatureForDepth(widget.depthMeters),
                      size: 46,
                    ),
                    _CreatureDrift(
                      progress: (t + 0.48) % 1.0,
                      yFraction: 0.74,
                      reverse: true,
                      asset: _secondaryCreatureForDepth(widget.depthMeters),
                      size: 48,
                    ),
                  ],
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

class _LightRaysPainter extends CustomPainter {
  final double progress;
  final double intensity;

  const _LightRaysPainter({
    required this.progress,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sway = math.sin(progress * math.pi * 2) * 24;
    for (var i = 0; i < 3; i++) {
      final baseX = size.width * (0.2 + i * 0.3) + sway * (i.isEven ? 1 : -0.7);
      final path = Path()
        ..moveTo(baseX - 36, 0)
        ..lineTo(baseX + 36, 0)
        ..lineTo(baseX + 110, size.height * 0.68)
        ..lineTo(baseX - 95, size.height * 0.68)
        ..close();

      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            GlimmerColors.cyanBright.withValues(alpha: 0.08 * intensity),
            GlimmerColors.cyanBright.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.7));

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_LightRaysPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.intensity != intensity;
}

class _BubbleFloat extends StatelessWidget {
  final double progress;
  final double xFraction;
  final double phase;
  final String asset;
  final double size;

  const _BubbleFloat({
    required this.progress,
    required this.xFraction,
    required this.phase,
    required this.asset,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final p = (progress + phase) % 1.0;
    final screen = MediaQuery.sizeOf(context);
    final y = screen.height * (1.05 - p * 1.15);
    final x = screen.width * xFraction + math.sin(p * math.pi * 4) * 10;

    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: 0.42,
        child: Image.asset(
          asset,
          width: size,
          height: size,
          filterQuality: FilterQuality.none,
        ),
      ),
    );
  }
}

class _CreatureDrift extends StatelessWidget {
  final double progress;
  final double yFraction;
  final String asset;
  final double size;
  final bool reverse;

  const _CreatureDrift({
    required this.progress,
    required this.yFraction,
    required this.asset,
    required this.size,
    this.reverse = false,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final x = reverse
        ? screen.width * (1.12 - progress * 1.28)
        : screen.width * (-0.16 + progress * 1.28);
    final y = screen.height * yFraction + math.sin(progress * math.pi * 2) * 14;

    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: 0.42,
        child: Transform.flip(
          flipX: reverse,
          child: Image.asset(
            asset,
            width: size,
            height: size,
            filterQuality: FilterQuality.none,
          ),
        ),
      ),
    );
  }
}
