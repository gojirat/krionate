import 'package:flutter/material.dart';
import '../../core/tiers.dart';
import '../../data/settings.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  final SettingsStore settings;
  final VoidCallback onDone;

  const OnboardingScreen({
    super.key,
    required this.settings,
    required this.onDone,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  static const _pages = [
    (
      'Welcome to Krakion',
      'Seven daily trivia prompts wait below the surface. Name any accepted answer to dive deeper into the abyss.',
      true,
      'DAILY WORD TRIVIA',
    ),
    (
      'Rarer Answers Sink Deeper',
      'Common guesses score Bubble (+10 pts), while obscure treasures score Gem (+100 pts). Chain hits for Current Combos!',
      false,
      'RARITY SCORING',
    ),
    (
      'Sonar Pings & 60s Blitz',
      'Use Sonar Pings for smart non-spoiler clues, survive Sonar Rush Blitz, and unlock 12 deep-sea creatures in your Field Guide.',
      true,
      'EXPLORE & COLLECT',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: _page * 1600,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icon.png',
                        width: 34,
                        height: 34,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Krakion',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () async {
                        await widget.settings.markOnboardingSeen();
                        widget.onDone();
                      },
                      child: const Text('Skip'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final item = _pages[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SonarHalo(
                            size: 162,
                            color: i == 1
                                ? GlimmerColors.gold
                                : GlimmerColors.cyanBright,
                            child: item.$3
                                ? AppIconMedallion(
                                    size: 118,
                                    borderColor: i == 2
                                        ? GlimmerColors.coral
                                        : GlimmerColors.cyanBright,
                                  )
                                : Image.asset(
                                    'assets/art/tiers/badge_t6_100.png',
                                    width: 112,
                                    height: 112,
                                    filterQuality: FilterQuality.none,
                                  ),
                          ),
                          const SizedBox(height: 22),
                          GlowPill(
                            label: item.$4,
                            color: i == 1
                                ? GlimmerColors.gold
                                : GlimmerColors.cyanBright,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            item.$1,
                            style: Theme.of(context).textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            item.$2,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              color: GlimmerColors.sky,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (i == 1) ...[
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                for (final tier in const [
                                  Tier.bubble,
                                  Tier.shoal,
                                  Tier.pearl,
                                  Tier.gem,
                                ])
                                  GlowPill(
                                    label: '${tier.label} +${tier.points}',
                                    color: tier.color,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: i == _page
                            ? GlimmerColors.cyanBright
                            : GlimmerColors.sky.withValues(alpha: 0.3),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (_page + 1 < _pages.length) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      } else {
                        await widget.settings.markOnboardingSeen();
                        widget.onDone();
                      }
                    },
                    child: Text(
                      _page + 1 < _pages.length ? 'Continue' : 'Start Diving',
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
