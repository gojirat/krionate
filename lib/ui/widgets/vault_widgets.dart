import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/tiers.dart';
import '../theme.dart';

/// Sleek cyber-noir glass card with neon rim border and subtle depth shadow.
class VaultGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool elevatedGlow;

  const VaultGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.accentColor,
    this.borderRadius = 22,
    this.onTap,
    this.elevatedGlow = false,
  });

  @override
  Widget build(BuildContext context) {
    final borderAccent = accentColor ?? VaultColors.emerald;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VaultColors.glass.withValues(alpha: 0.90),
            VaultColors.panel.withValues(alpha: 0.88),
            VaultColors.voidBg.withValues(alpha: 0.92),
          ],
        ),
        border: Border.all(
          color: borderAccent.withValues(alpha: elevatedGlow ? 0.58 : 0.28),
          width: elevatedGlow ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          if (elevatedGlow)
            BoxShadow(
              color: borderAccent.withValues(alpha: 0.16),
              blurRadius: 22,
              spreadRadius: 1,
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Rotating cryptographic halo behind the app emblem or result badge.
class CipherHalo extends StatefulWidget {
  final Widget child;
  final Color color;
  final double size;

  const CipherHalo({
    super.key,
    required this.child,
    this.color = VaultColors.emerald,
    this.size = 112,
  });

  @override
  State<CipherHalo> createState() => _CipherHaloState();
}

class _CipherHaloState extends State<CipherHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _spin,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: _spin.value * math.pi * 2,
                child: CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _DashedRingPainter(color: widget.color),
                ),
              ),
              Container(
                width: widget.size * 0.84,
                height: widget.size * 0.84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      widget.color.withValues(alpha: 0.25),
                      widget.color.withValues(alpha: 0.03),
                    ],
                  ),
                ),
              ),
              child!,
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final Color color;
  const _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(3, 3, size.width - 6, size.height - 6);
    const segments = 8;
    const sweep = (math.pi * 2 / segments) * 0.56;
    for (var i = 0; i < segments; i++) {
      final start = i * (math.pi * 2 / segments);
      canvas.drawArc(rect, start, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter old) => old.color != color;
}

/// Circular glowing emblem displaying the user's kept 3D vinyl shrimp icon.
class VaultEmblem extends StatelessWidget {
  final double size;
  final Color borderColor;

  const VaultEmblem({
    super.key,
    this.size = 86,
    this.borderColor = VaultColors.emerald,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor.withValues(alpha: 0.88),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: 0.35),
            blurRadius: 16,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

/// Crisp vector badge representing a rarity tier (replaces old pixel-art PNGs).
class TierBadgeIcon extends StatelessWidget {
  final Tier tier;
  final double size;

  const TierBadgeIcon({
    super.key,
    required this.tier,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tier.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(
          color: tier.color.withValues(alpha: 0.65),
          width: 1.4,
        ),
        boxShadow: tier == Tier.gem
            ? [
                BoxShadow(
                  color: tier.color.withValues(alpha: 0.32),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Icon(
        tier.icon,
        color: tier.color,
        size: size * 0.56,
      ),
    );
  }
}

/// Ellipsis-safe glowing pill badge used for status, combos, and metadata.
class SignalPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;

  const SignalPill({
    super.key,
    this.icon,
    required this.label,
    this.color = VaultColors.emerald,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.48)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating neon-glass bottom dock navigation bar.
class VaultDockBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<({IconData icon, String label})> items;

  const VaultDockBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: VaultColors.panel.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: VaultColors.emerald.withValues(alpha: 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.48),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: i == selectedIndex
                            ? VaultColors.emerald.withValues(alpha: 0.16)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: i == selectedIndex
                            ? Border.all(
                                color: VaultColors.emerald
                                    .withValues(alpha: 0.48),
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            items[i].icon,
                            size: 22,
                            color: i == selectedIndex
                                ? VaultColors.emerald
                                : VaultColors.slateLight.withValues(alpha: 0.72),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: i == selectedIndex
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: i == selectedIndex
                                  ? VaultColors.ice
                                  : VaultColors.slateLight
                                      .withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
