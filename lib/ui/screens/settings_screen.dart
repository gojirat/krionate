import 'package:flutter/material.dart';
import 'package:wortise/wortise.dart';
import '../../app/review_manager.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';
import 'privacy_policy_screen.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsStore settings;
  final ProgressStore progress;
  final ReviewManager reviews;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.progress,
    required this.reviews,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: 600,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: settings,
            builder: (context, _) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Settings',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AbyssGlassCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Sound Effects'),
                          subtitle: const Text(
                            'Bubbles, sonar pings and tier chimes',
                          ),
                          value: settings.soundEnabled,
                          onChanged: settings.setSoundEnabled,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('Haptics'),
                          subtitle: const Text('Tactile feedback on answers'),
                          value: settings.hapticsEnabled,
                          onChanged: settings.setHapticsEnabled,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AbyssGlassCard(
                    accentColor: GlimmerColors.cyanBright,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.privacy_tip_outlined,
                            color: GlimmerColors.cyanBright,
                          ),
                          title: const Text('Privacy Policy'),
                          subtitle: const Text(
                            'Data storage, ads, and privacy contact',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PrivacyPolicyScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.tune_rounded,
                            color: GlimmerColors.foam,
                          ),
                          title: const Text('Ad Privacy Choices'),
                          subtitle: const Text(
                            'Manage personalized ad consent preferences',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () async {
                            try {
                              await ConsentManager.request();
                            } catch (_) {}
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AbyssGlassCard(
                    accentColor: GlimmerColors.gold,
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(
                        Icons.star_rate_rounded,
                        color: GlimmerColors.gold,
                      ),
                      title: const Text('Rate Krakion on App Store'),
                      subtitle: const Text('Share feedback on the App Store'),
                      trailing: const Icon(Icons.open_in_new_rounded),
                      onTap: reviews.openStoreListing,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AbyssGlassCard(
                    accentColor: GlimmerColors.coral,
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(
                        Icons.delete_outline_rounded,
                        color: GlimmerColors.coral,
                      ),
                      title: const Text('Reset Local Progress'),
                      subtitle: const Text(
                        'Clears streaks, scores, ranks, discoveries, and history',
                      ),
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Reset progress?'),
                            content: const Text(
                              'This clears all local daily records, streaks, ranks, discoveries, and set scores.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text(
                                  'Reset',
                                  style: TextStyle(color: GlimmerColors.coral),
                                ),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await progress.resetAll();
                        }
                      },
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
