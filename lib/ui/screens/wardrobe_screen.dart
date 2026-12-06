import 'package:flutter/material.dart';
import '../../app/audio_service.dart';
import '../../data/progress.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';

class WardrobeScreen extends StatelessWidget {
  final ProgressStore progress;
  final AudioService audio;

  const WardrobeScreen({
    super.key,
    required this.progress,
    required this.audio,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: 1500,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 16, 8),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Krill Auras',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Spacer(),
                        GlowPill(
                          icon: Icons.local_fire_department_rounded,
                          label: 'Best ${progress.bestStreak}d',
                          color: GlimmerColors.gold,
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Play the Daily Dive each day to build your streak and unlock glowing deep-sea auras for your Krakion icon.',
                      style: TextStyle(color: GlimmerColors.sky, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: GridView.count(
                      padding: const EdgeInsets.all(16),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                      children: [
                        for (final look in PipLook.values)
                          _LookCard(
                            look: look,
                            unlocked: progress.isLookUnlocked(look),
                            selected: progress.selectedLook == look,
                            onTap: () {
                              if (!progress.isLookUnlocked(look)) return;
                              audio.play('audio/tap.wav');
                              progress.selectLook(look);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LookCard extends StatelessWidget {
  final PipLook look;
  final bool unlocked;
  final bool selected;
  final VoidCallback onTap;

  const _LookCard({
    required this.look,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AbyssGlassCard(
      elevatedGlow: selected,
      accentColor: selected
          ? GlimmerColors.gold
          : (unlocked ? GlimmerColors.cyanBright : GlimmerColors.sky),
      padding: const EdgeInsets.all(12),
      onTap: unlocked ? onTap : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Opacity(
            opacity: unlocked ? 1.0 : 0.35,
            child: AppIconMedallion(
              size: 76,
              borderColor: look.auraColor,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            look.label,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          GlowPill(
            label: selected
                ? 'Equipped'
                : unlocked
                    ? 'Tap to equip'
                    : '${look.requiredStreak}-day streak',
            color: selected
                ? GlimmerColors.gold
                : unlocked
                    ? GlimmerColors.cyanBright
                    : GlimmerColors.sky,
          ),
        ],
      ),
    );
  }
}
