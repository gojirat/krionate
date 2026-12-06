import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  static const String contactEmail = 'admin@one-nation.co.uk';

  const PrivacyPolicyScreen({super.key});

  static const _sections = [
    (
      '1. Overview',
      'Krakion: Daily Word Trivia (dive.krion) does not require accounts or sign-in, and we do not operate backend servers that collect personal information. All gameplay progress stays locally on your device. To keep the app free, we show ads via the Wortise SDK and its mediated ad partners.',
    ),
    (
      '2. Local On-Device Storage',
      'Your Daily Dive records, streaks, Endless & Theme best scores, Sonar Rush scores, Diver Rank XP, Reef Discoveries, Krill Aura selection, and sound/haptics settings are stored strictly on your device. You can erase everything at any time in Settings → Reset Local Progress or by uninstalling the app.',
    ),
    (
      '3. Advertising & Mediated Partners',
      'We use the Wortise SDK to display Banner, Interstitial, Rewarded Video (opt-in unlocks, extra oxygen, and extra Sonar Pings), and App Open ads. Subject to your consent choices, Wortise and its mediated networks (Google AdMob/UMP, Meta Audience Network, BidMachine, DT Exchange/Fyber, InMobi, Pangle, Unity Ads, and Liftoff/Vungle) may process device metadata, approximate IP-based location, ad interaction diagnostics, and advertising identifiers (IDFA only if authorized via Apple ATT).',
    ),
    (
      '4. Your Privacy & Consent Choices',
      'On iOS, you choose whether to allow tracking via Apple App Tracking Transparency (ATT) and can update this anytime in iOS Settings → Privacy & Security → Tracking. Users in the EEA, UK, and Switzerland can also manage GDPR ad consent via Settings → Ad Privacy Choices. California and US state residents may opt out of personalized ads via ATT or by contacting us.',
    ),
    (
      '5. App Store Ratings & No In-App Purchases',
      'Rating prompts use Apple\'s native SKStoreReviewController directly; we do not collect personal data from reviews. Krakion does not offer in-app purchases or subscriptions and collects no payment information.',
    ),
    (
      '6. Children\'s Privacy',
      'Krakion is designed for a general audience and is not directed to children under 13 (or the minimum digital consent age in your region). We do not knowingly collect personal data from children.',
    ),
    (
      '7. Contact Us',
      'For any privacy questions or data requests, email us at admin@one-nation.co.uk.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: 1200,
        child: SafeArea(
          child: Column(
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Privacy Policy',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const Text(
                            'Effective December 6, 2026 • dive.krion',
                            style: TextStyle(
                              fontSize: 12,
                              color: GlimmerColors.sky,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    for (final section in _sections)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AbyssGlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section.$1,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(color: GlimmerColors.cyanBright),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                section.$2,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: GlimmerColors.ice,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: contactEmail),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied $contactEmail to clipboard'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.mail_outline_rounded, size: 18),
                      label: const Text('Copy Contact Email ($contactEmail)'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
