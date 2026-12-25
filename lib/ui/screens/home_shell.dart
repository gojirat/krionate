import 'package:flutter/material.dart';
import '../../app/ad_service.dart';
import '../../app/audio_service.dart';
import '../../app/review_manager.dart';
import '../../core/content.dart';
import '../../core/discoveries.dart';
import '../../core/session.dart';
import '../../core/tiers.dart';
import '../../data/content_loader.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../theme.dart';
import '../vault_scene.dart';
import '../widgets/vault_widgets.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'sonar_rush_screen.dart';
import 'wardrobe_screen.dart';

class HomeShell extends StatefulWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final SettingsStore settings;
  final AudioService audio;
  final AdService ads;
  final ReviewManager reviews;

  const HomeShell({
    super.key,
    required this.library,
    required this.progress,
    required this.settings,
    required this.audio,
    required this.ads,
    required this.reviews,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final Set<String> _sessionUnlockedSets = {};

  bool _isSetUnlocked(DiveMode mode, String setId, int index) {
    if (mode != DiveMode.endless && mode != DiveMode.theme) return true;
    return index == 0 || _sessionUnlockedSets.contains(setId);
  }

  Future<void> _launchOverclockRush() async {
    widget.audio.play('audio/tap.wav');
    final pool = widget.library.promptsById.values.toList();
    if (pool.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SonarRushScreen(
          promptPool: pool,
          progress: widget.progress,
          audio: widget.audio,
          ads: widget.ads,
          reviews: widget.reviews,
        ),
      ),
    );
  }

  Future<void> _launchRun({
    required DiveMode mode,
    required String setId,
    required String title,
    required List<PromptItem> prompts,
    int setIndex = 0,
    int? dailyIndex,
    bool countsForStreak = false,
  }) async {
    if (prompts.isEmpty) return;
    widget.audio.play('audio/tap.wav');

    if (!_isSetUnlocked(mode, setId, setIndex)) {
      final watchAd = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Unlock $title?'),
          content: Text(
            'Watch 1 short video ad to unlock $title for this session.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Watch Ad'),
            ),
          ],
        ),
      );
      if (!mounted || watchAd != true) return;
      final earned = await widget.ads.watchOptInRewarded(
        context,
        actionLabel: title,
      );
      if (!earned || !mounted) return;
      setState(() => _sessionUnlockedSets.add(setId));
    }

    if (mode == DiveMode.endless || mode == DiveMode.theme) {
      await widget.ads.showInterstitialIfReady();
      if (!mounted) return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: mode,
          setId: setId,
          title: title,
          prompts: prompts,
          progress: widget.progress,
          audio: widget.audio,
          ads: widget.ads,
          reviews: widget.reviews,
          dailyIndex: dailyIndex,
          countsForStreak: countsForStreak,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.progress, widget.ads]),
      builder: (context, _) {
        final rank = CipherRank.forXp(widget.progress.totalXp);
        return Scaffold(
          extendBody: true,
          body: VaultScene(
            blocks: _tab * 1300,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 10, 6),
                    child: Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: VaultColors.emerald.withValues(alpha: 0.55),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              'assets/icon.png',
                              width: 38,
                              height: 38,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'VaultKey',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(height: 1.05),
                              ),
                              Text(
                                rank.title,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: rank.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SignalPill(
                          icon: Icons.local_fire_department_rounded,
                          label: '${widget.progress.currentStreak}',
                          color: VaultColors.gold,
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Emblem Rings',
                          onPressed: () {
                            widget.audio.play('audio/tap.wav');
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WardrobeScreen(
                                  progress: widget.progress,
                                  audio: widget.audio,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.palette_rounded),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Settings',
                          onPressed: () {
                            widget.audio.play('audio/tap.wav');
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SettingsScreen(
                                  settings: widget.settings,
                                  progress: widget.progress,
                                  reviews: widget.reviews,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.settings_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _tab,
                      children: [
                        _VaultDeckTab(
                          library: widget.library,
                          progress: widget.progress,
                          isUnlocked: _isSetUnlocked,
                          onLaunch: _launchRun,
                          onLaunchRush: _launchOverclockRush,
                        ),
                        _SectorAtlasTab(
                          library: widget.library,
                          progress: widget.progress,
                          isUnlocked: _isSetUnlocked,
                          onLaunch: _launchRun,
                        ),
                        _RelicsArchiveTab(
                          library: widget.library,
                          progress: widget.progress,
                          onLaunch: _launchRun,
                        ),
                        _ClearanceTab(progress: widget.progress),
                      ],
                    ),
                  ),
                  ?widget.ads.buildBanner(),
                  VaultDockBar(
                    selectedIndex: _tab,
                    onSelect: (i) {
                      widget.audio.play('audio/tap.wav');
                      setState(() => _tab = i);
                    },
                    items: const [
                      (icon: Icons.vpn_key_rounded, label: 'Vault'),
                      (icon: Icons.grid_view_rounded, label: 'Sectors'),
                      (icon: Icons.inventory_2_rounded, label: 'Relics'),
                      (icon: Icons.analytics_rounded, label: 'Stats'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

typedef _LaunchCallback = void Function({
  required DiveMode mode,
  required String setId,
  required String title,
  required List<PromptItem> prompts,
  int setIndex,
  int? dailyIndex,
  bool countsForStreak,
});

typedef _UnlockCheck = bool Function(DiveMode mode, String setId, int index);

class _VaultDeckTab extends StatelessWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _UnlockCheck isUnlocked;
  final _LaunchCallback onLaunch;
  final VoidCallback onLaunchRush;

  const _VaultDeckTab({
    required this.library,
    required this.progress,
    required this.isUnlocked,
    required this.onLaunch,
    required this.onLaunchRush,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayIdx = library.dayIndexForDate(now);
    final todayRecord = progress.recordForDate(now);
    final relicsCount = VaultRelic.unlockedCount(progress);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      children: [
        VaultGlassCard(
          elevatedGlow: true,
          accentColor: todayRecord != null
              ? VaultColors.gold
              : progress.selectedEmblem.auraColor,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: SignalPill(
                      icon: Icons.today_rounded,
                      label: 'DAILY VAULT #${dayIdx + 1}',
                      color: VaultColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SignalPill(
                    icon: Icons.auto_awesome_rounded,
                    label: '$relicsCount/${VaultRelic.catalog.length} Relics',
                    color: VaultColors.gold,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              CipherHalo(
                size: 118,
                color: todayRecord != null
                    ? VaultColors.gold
                    : progress.selectedEmblem.auraColor,
                child: VaultEmblem(
                  size: 88,
                  borderColor: todayRecord != null
                      ? VaultColors.gold
                      : progress.selectedEmblem.auraColor,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                todayRecord != null
                    ? '${todayRecord.score * 10} blk Decrypted Today'
                    : 'Decode Rare. Unlock Deeper.',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                todayRecord != null
                    ? 'Score: ${todayRecord.score} pts • ${todayRecord.apexKeys} Apex Key${todayRecord.apexKeys == 1 ? '' : 's'} found.'
                    : '7 daily prompts with Signal Traces & Combo Chains. Rarer words break deeper security sectors.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: VaultColors.slateLight,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    onLaunch(
                      mode: DiveMode.daily,
                      setId: 'daily_$dayIdx',
                      title: 'Daily Vault #${dayIdx + 1}',
                      prompts: library.dailyPromptsForIndex(dayIdx),
                      dailyIndex: dayIdx,
                      countsForStreak: todayRecord == null,
                    );
                  },
                  icon: Icon(
                    todayRecord != null
                        ? Icons.replay_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    todayRecord != null
                        ? 'Replay Daily Vault'
                        : 'Decrypt Daily Vault',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        VaultGlassCard(
          accentColor: VaultColors.coral,
          elevatedGlow: true,
          padding: const EdgeInsets.all(16),
          onTap: onLaunchRush,
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: VaultColors.coral.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: VaultColors.coral.withValues(alpha: 0.5),
                  ),
                ),
                child: const Icon(
                  Icons.electric_bolt_rounded,
                  color: VaultColors.coral,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Overclock Blitz',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const SignalPill(
                          label: '60s',
                          color: VaultColors.coral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      progress.bestRushScore > 0
                          ? 'Best: ${progress.bestRushScore * 10} blk (${progress.bestRushScore} pts • ${progress.bestRushHits} hits)'
                          : 'Rapid-fire survival — rare hits recharge your CPU clock!',
                      style: const TextStyle(
                        fontSize: 12,
                        color: VaultColors.slateLight,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: VaultColors.coral,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              'Endless Vault Runs',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            Text(
              '${library.manifest.endless.length} sets',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: VaultColors.slateLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < library.manifest.endless.length; i++) ...[
          _EndlessSetTile(
            index: i,
            bestScore: progress.bestScoreForSet('endless_$i'),
            unlocked: isUnlocked(DiveMode.endless, 'endless_$i', i),
            onTap: () {
              onLaunch(
                mode: DiveMode.endless,
                setId: 'endless_$i',
                title: 'Vault Run ${i + 1}',
                prompts: library.endlessPromptsForIndex(i),
                setIndex: i,
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _EndlessSetTile extends StatelessWidget {
  final int index;
  final int? bestScore;
  final bool unlocked;
  final VoidCallback onTap;

  const _EndlessSetTile({
    required this.index,
    required this.bestScore,
    required this.unlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = bestScore != null
        ? VaultColors.gold
        : (unlocked ? VaultColors.emerald : VaultColors.slateLight);

    return VaultGlassCard(
      accentColor: accent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.45)),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vault Run ${index + 1}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  bestScore != null
                      ? 'Best: ${bestScore! * 10} blk ($bestScore pts)'
                      : (unlocked
                          ? '7 prompts • Open to play'
                          : '7 prompts • Watch short ad to unlock'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: VaultColors.slateLight,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            unlocked ? Icons.play_circle_fill_rounded : Icons.lock_outline_rounded,
            color: unlocked ? VaultColors.emerald : VaultColors.gold,
          ),
        ],
      ),
    );
  }
}

class _SectorAtlasTab extends StatelessWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _UnlockCheck isUnlocked;
  final _LaunchCallback onLaunch;

  const _SectorAtlasTab({
    required this.library,
    required this.progress,
    required this.isUnlocked,
    required this.onLaunch,
  });

  ({IconData icon, Color color}) _themeStyle(String key) {
    return switch (key.toLowerCase()) {
      'tech' => (icon: Icons.memory_rounded, color: VaultColors.emerald),
      'science' => (icon: Icons.biotech_rounded, color: VaultColors.cyanPulse),
      'geography' => (icon: Icons.public_rounded, color: VaultColors.mint),
      'cinema' => (icon: Icons.movie_filter_rounded, color: VaultColors.coral),
      'nature' => (icon: Icons.eco_rounded, color: VaultColors.amber),
      'history' => (icon: Icons.account_balance_rounded, color: VaultColors.gold),
      'language' => (icon: Icons.spellcheck_rounded, color: VaultColors.violet),
      _ => (icon: Icons.category_rounded, color: VaultColors.emerald),
    };
  }

  @override
  Widget build(BuildContext context) {
    final themes = library.manifest.themes.entries.toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Security Sectors',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        for (final entry in themes) ...[
          Builder(
            builder: (context) {
              final style = _themeStyle(entry.key);
              final label =
                  '${entry.key[0].toUpperCase()}${entry.key.substring(1)}';
              final completed =
                  progress.completedThemeSets(entry.key, entry.value.length);
              final ratio = entry.value.isEmpty
                  ? 0.0
                  : (completed / entry.value.length).clamp(0.0, 1.0);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: VaultGlassCard(
                  accentColor: style.color,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: style.color.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: style.color.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Icon(style.icon, color: style.color, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '$completed / ${entry.value.length} sectors cleared',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: VaultColors.slateLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SignalPill(
                            label: '${(ratio * 100).round()}%',
                            color: style.color,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 6,
                          backgroundColor:
                              VaultColors.voidBg.withValues(alpha: 0.7),
                          valueColor: AlwaysStoppedAnimation<Color>(style.color),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < entry.value.length; i++)
                            ActionChip(
                              avatar: isUnlocked(
                                DiveMode.theme,
                                'theme_${entry.key}_$i',
                                i,
                              )
                                  ? null
                                  : const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 15,
                                      color: VaultColors.gold,
                                    ),
                              backgroundColor:
                                  VaultColors.voidBg.withValues(alpha: 0.8),
                              side: BorderSide(
                                color: progress.bestScoreForSet(
                                          'theme_${entry.key}_$i',
                                        ) !=
                                        null
                                    ? VaultColors.gold
                                    : style.color.withValues(alpha: 0.35),
                              ),
                              label: Text(
                                progress.bestScoreForSet(
                                          'theme_${entry.key}_$i',
                                        ) !=
                                        null
                                    ? 'Node ${i + 1} (${progress.bestScoreForSet('theme_${entry.key}_$i')} pts)'
                                    : 'Node ${i + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: () {
                                onLaunch(
                                  mode: DiveMode.theme,
                                  setId: 'theme_${entry.key}_$i',
                                  title: '$label • Node ${i + 1}',
                                  prompts: library.themePromptsForIndex(
                                    entry.key,
                                    i,
                                  ),
                                  setIndex: i,
                                );
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _RelicsArchiveTab extends StatefulWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _LaunchCallback onLaunch;

  const _RelicsArchiveTab({
    required this.library,
    required this.progress,
    required this.onLaunch,
  });

  @override
  State<_RelicsArchiveTab> createState() => _RelicsArchiveTabState();
}

class _RelicsArchiveTabState extends State<_RelicsArchiveTab> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final unlocked = VaultRelic.unlockedCount(widget.progress);
    final totalRelics = VaultRelic.catalog.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: VaultColors.panel.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: VaultColors.emerald.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentButton(
                    label: 'Relics ($unlocked/$totalRelics)',
                    selected: _section == 0,
                    onTap: () => setState(() => _section = 0),
                  ),
                ),
                Expanded(
                  child: _SegmentButton(
                    label: 'Archive (${widget.library.manifest.daily.length})',
                    selected: _section == 1,
                    onTap: () => setState(() => _section = 1),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _section == 0
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.84,
                  ),
                  itemCount: VaultRelic.catalog.length,
                  itemBuilder: (context, i) {
                    final item = VaultRelic.catalog[i];
                    final isFound = item.isUnlocked(widget.progress);
                    return VaultGlassCard(
                      accentColor: isFound
                          ? item.accentColor
                          : VaultColors.slateLight.withValues(alpha: 0.3),
                      elevatedGlow: isFound,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: (isFound
                                      ? item.accentColor
                                      : VaultColors.slateLight)
                                  .withValues(alpha: isFound ? 0.16 : 0.08),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: (isFound
                                        ? item.accentColor
                                        : VaultColors.slateLight)
                                    .withValues(alpha: isFound ? 0.55 : 0.2),
                              ),
                            ),
                            child: Icon(
                              isFound ? item.icon : Icons.lock_outline_rounded,
                              size: 30,
                              color: isFound
                                  ? item.accentColor
                                  : VaultColors.slateLight
                                      .withValues(alpha: 0.5),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isFound ? item.name : 'Encrypted Relic',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 14,
                                  color: isFound
                                      ? VaultColors.ice
                                      : VaultColors.slateLight,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isFound ? item.lore : item.requirementText,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: isFound
                                  ? VaultColors.mint
                                  : VaultColors.slateLight
                                      .withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  itemCount: widget.library.manifest.daily.length,
                  itemBuilder: (context, i) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: VaultGlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        onTap: () {
                          widget.onLaunch(
                            mode: DiveMode.archive,
                            setId: 'archive_$i',
                            title: 'Archive Vault #${i + 1}',
                            prompts: widget.library.dailyPromptsForIndex(i),
                            dailyIndex: i,
                            countsForStreak: false,
                          );
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: VaultColors.violet.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.history_rounded,
                                color: VaultColors.violet,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Daily Vault #${i + 1}',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const Text(
                                    '7 prompts • Archive replay',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: VaultColors.slateLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.play_arrow_rounded,
                              color: VaultColors.emerald,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? VaultColors.emerald.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: selected
              ? Border.all(
                  color: VaultColors.emerald.withValues(alpha: 0.55),
                )
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? VaultColors.ice : VaultColors.slateLight,
          ),
        ),
      ),
    );
  }
}

class _ClearanceTab extends StatelessWidget {
  final ProgressStore progress;
  const _ClearanceTab({required this.progress});

  @override
  Widget build(BuildContext context) {
    final rank = CipherRank.forXp(progress.totalXp);
    final nextRank = CipherRank.nextForXp(progress.totalXp);
    final rankProgress = nextRank == null
        ? 1.0
        : ((progress.totalXp - rank.minXp) / (nextRank.minXp - rank.minXp))
            .clamp(0.0, 1.0);

    final tierOrder = [
      Tier.gem,
      Tier.abyssal,
      Tier.pearl,
      Tier.shoal,
      Tier.herring,
      Tier.bubble,
    ];
    final maxTierCount = tierOrder
        .map(progress.countForTier)
        .fold<int>(1, (a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      children: [
        VaultGlassCard(
          elevatedGlow: true,
          accentColor: rank.color,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: rank.color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: rank.color.withValues(alpha: 0.5)),
                    ),
                    child: Icon(rank.icon, color: rank.color, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CLEARANCE RANK',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: VaultColors.slateLight,
                          ),
                        ),
                        Text(
                          rank.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  SignalPill(
                    label: '${progress.totalXp} XP',
                    color: rank.color,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: rankProgress,
                  minHeight: 8,
                  backgroundColor: VaultColors.voidBg.withValues(alpha: 0.7),
                  valueColor: AlwaysStoppedAnimation<Color>(rank.color),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                nextRank != null
                    ? '${nextRank.minXp - progress.totalXp} XP to ${nextRank.title}'
                    : 'Maximum Clearance Achieved!',
                style: const TextStyle(
                  fontSize: 12,
                  color: VaultColors.slateLight,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.75,
          children: [
            _MetricCard(
              icon: Icons.layers_rounded,
              label: 'Peak Decrypt',
              value: '${progress.deepestBlocks} blk',
              color: VaultColors.emerald,
            ),
            _MetricCard(
              icon: Icons.electric_bolt_rounded,
              label: 'Blitz Best',
              value: '${progress.bestRushScore} pts',
              color: VaultColors.coral,
            ),
            _MetricCard(
              icon: Icons.vpn_key_rounded,
              label: 'Apex Keys',
              value: '${progress.totalApexAllModes}',
              color: VaultColors.gold,
            ),
            _MetricCard(
              icon: Icons.local_fire_department_rounded,
              label: 'Best Streak',
              value: '${progress.bestStreak} days',
              color: VaultColors.amber,
            ),
            _MetricCard(
              icon: Icons.check_circle_outline_rounded,
              label: 'Runs Cleared',
              value: '${progress.totalRunsCompleted}',
              color: VaultColors.cyanPulse,
            ),
            _MetricCard(
              icon: Icons.auto_awesome_rounded,
              label: 'Relics Found',
              value:
                  '${VaultRelic.unlockedCount(progress)}/${VaultRelic.catalog.length}',
              color: VaultColors.violet,
            ),
          ],
        ),
        const SizedBox(height: 14),
        VaultGlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Signal Rarity Mastery',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final tier in tierOrder) ...[
                Row(
                  children: [
                    TierBadgeIcon(tier: tier, size: 24),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 82,
                      child: Text(
                        tier.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: tier.color,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress.countForTier(tier) / maxTierCount,
                          minHeight: 8,
                          backgroundColor:
                              VaultColors.voidBg.withValues(alpha: 0.7),
                          valueColor: AlwaysStoppedAnimation<Color>(tier.color),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${progress.countForTier(tier)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return VaultGlassCard(
      accentColor: color,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: VaultColors.slateLight,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: VaultColors.ice),
          ),
        ],
      ),
    );
  }
}
