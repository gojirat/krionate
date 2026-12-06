import 'package:flutter/material.dart';
import '../theme.dart';

/// Bioluminescent glassmorphic container with subtle top-lit sheen and glow border.
class AbyssGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool elevatedGlow;

  const AbyssGlassCard({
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
    final borderAccent = accentColor ?? GlimmerColors.cyanBright;
    final box = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            GlimmerColors.surfaceGlass.withValues(alpha: 0.88),
            GlimmerColors.trench.withValues(alpha: 0.86),
            GlimmerColors.abyss.withValues(alpha: 0.90),
          ],
        ),
        border: Border.all(
          color: borderAccent.withValues(alpha: elevatedGlow ? 0.55 : 0.28),
          width: elevatedGlow ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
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
    return box;
  }
}

/// Animated concentric sonar ring behind hero mascots or badges.
class SonarHalo extends StatefulWidget {
  final Widget child;
  final Color color;
  final double size;

  const SonarHalo({
    super.key,
    required this.child,
    this.color = GlimmerColors.cyanBright,
    this.size = 112,
  });

  @override
  State<SonarHalo> createState() => _SonarHaloState();
}

class _SonarHaloState extends State<SonarHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final v = _pulse.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 0.72 + v * 0.36,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.color.withValues(alpha: (1 - v) * 0.45),
                      width: 2,
                    ),
                  ),
                ),
              ),
              Container(
                width: widget.size * 0.82,
                height: widget.size * 0.82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      widget.color.withValues(alpha: 0.28),
                      widget.color.withValues(alpha: 0.04),
                    ],
                  ),
                  border: Border.all(
                    color: widget.color.withValues(alpha: 0.32),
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

/// Circular framed medallion displaying the 3D vinyl Krakion app icon.
class AppIconMedallion extends StatelessWidget {
  final double size;
  final Color borderColor;

  const AppIconMedallion({
    super.key,
    this.size = 92,
    this.borderColor = GlimmerColors.cyanBright,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor.withValues(alpha: 0.85),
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

/// Pill-shaped glowing badge used for depth, rank, combo, and status indicators.
class GlowPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;

  const GlowPill({
    super.key,
    this.icon,
    required this.label,
    this.color = GlimmerColors.cyanBright,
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

/// Floating glassmorphic bottom dock navigation bar.
class AbyssDockBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<({IconData icon, String label})> items;

  const AbyssDockBar({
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
            color: GlimmerColors.trench.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: GlimmerColors.cyanBright.withValues(alpha: 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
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
                            ? GlimmerColors.cyanBright.withValues(alpha: 0.18)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: i == selectedIndex
                            ? Border.all(
                                color: GlimmerColors.cyanBright
                                    .withValues(alpha: 0.45),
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
                                ? GlimmerColors.cyanBright
                                : GlimmerColors.sky.withValues(alpha: 0.72),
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
                                  ? GlimmerColors.ice
                                  : GlimmerColors.sky.withValues(alpha: 0.75),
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
