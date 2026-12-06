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
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';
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

  Future<void> _launchSonarRush() async {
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

  Future<void> _launchDive({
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
        final rank = DiverRank.forXp(widget.progress.totalXp);
        return Scaffold(
          extendBody: true,
          body: OceanScene(
            depthMeters: _tab * 1100,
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
                              color: GlimmerColors.cyanBright
                                  .withValues(alpha: 0.5),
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
                                'Krakion',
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
                        GlowPill(
                          icon: Icons.local_fire_department_rounded,
                          label: '${widget.progress.currentStreak}',
                          color: GlimmerColors.gold,
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Wardrobe',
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
                          icon: const Icon(Icons.checkroom_rounded),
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
                        _DiveCommandTab(
                          library: widget.library,
                          progress: widget.progress,
                          isUnlocked: _isSetUnlocked,
                          onLaunch: _launchDive,
                          onLaunchRush: _launchSonarRush,
                        ),
                        _ThemeAtlasTab(
                          library: widget.library,
                          progress: widget.progress,
                          isUnlocked: _isSetUnlocked,
                          onLaunch: _launchDive,
                        ),
                        _FieldGuideTab(
                          library: widget.library,
                          progress: widget.progress,
                          onLaunch: _launchDive,
                        ),
                        _LogbookTab(progress: widget.progress),
                      ],
                    ),
                  ),
                  ?widget.ads.buildBanner(),
                  AbyssDockBar(
                    selectedIndex: _tab,
                    onSelect: (i) {
                      widget.audio.play('audio/tap.wav');
                      setState(() => _tab = i);
                    },
                    items: const [
                      (icon: Icons.scuba_diving_rounded, label: 'Dive'),
                      (icon: Icons.explore_rounded, label: 'Atlas'),
                      (icon: Icons.menu_book_rounded, label: 'Guide'),
                      (icon: Icons.military_tech_rounded, label: 'Logbook'),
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

class _DiveCommandTab extends StatelessWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _UnlockCheck isUnlocked;
  final _LaunchCallback onLaunch;
  final VoidCallback onLaunchRush;

  const _DiveCommandTab({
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
    final discoveriesCount = ReefDiscovery.unlockedCount(progress);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      children: [
        AbyssGlassCard(
          elevatedGlow: true,
          accentColor: todayRecord != null
              ? GlimmerColors.gold
              : GlimmerColors.cyanBright,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GlowPill(
                    icon: Icons.today_rounded,
                    label: 'DAILY EXPEDITION #${dayIdx + 1}',
                    color: GlimmerColors.cyanBright,
                  ),
                  GlowPill(
                    icon: Icons.auto_awesome_rounded,
                    label:
                        '$discoveriesCount/${ReefDiscovery.catalog.length} Found',
                    color: GlimmerColors.gold,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SonarHalo(
                size: 118,
                color: todayRecord != null
                    ? GlimmerColors.gold
                    : progress.selectedLook.auraColor,
                child: AppIconMedallion(
                  size: 88,
                  borderColor: todayRecord != null
                      ? GlimmerColors.gold
                      : progress.selectedLook.auraColor,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                todayRecord != null
                    ? '${todayRecord.score * 10} m Reached Today'
                    : 'Think Rare. Dive Deeper.',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                todayRecord != null
                    ? 'Score: ${todayRecord.score} pts • ${todayRecord.gems} Gem${todayRecord.gems == 1 ? '' : 's'} discovered. Replay to sink even deeper!'
                    : '7 global prompts with Sonar Pings & Combo Currents. The rarer your word, the deeper Pip dives.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: GlimmerColors.sky),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    onLaunch(
                      mode: DiveMode.daily,
                      setId: 'daily_$dayIdx',
                      title: 'Daily Dive #${dayIdx + 1}',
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
                        ? 'Replay Daily Dive'
                        : 'Start Daily Dive',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AbyssGlassCard(
          accentColor: GlimmerColors.coral,
          elevatedGlow: true,
          padding: const EdgeInsets.all(16),
          onTap: onLaunchRush,
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: GlimmerColors.coral.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: GlimmerColors.coral.withValues(alpha: 0.5),
                  ),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: GlimmerColors.coral,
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
                        Text(
                          'Sonar Rush Blitz',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(width: 8),
                        const GlowPill(
                          label: '60s',
                          color: GlimmerColors.coral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      progress.bestRushScore > 0
                          ? 'Best: ${progress.bestRushScore * 10} m (${progress.bestRushScore} pts • ${progress.bestRushHits} hits)'
                          : 'Rapid-fire trivia survival — rare answers refill your O₂ tank!',
                      style: const TextStyle(
                        fontSize: 12,
                        color: GlimmerColors.sky,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: GlimmerColors.coral,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              'Endless Expeditions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            Text(
              '${library.manifest.endless.length} sets',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: GlimmerColors.sky,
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
                title: 'Endless Set ${i + 1}',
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
        ? GlimmerColors.gold
        : (unlocked ? GlimmerColors.cyanBright : GlimmerColors.sky);

    return AbyssGlassCard(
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
                  'Endless Set ${index + 1}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  bestScore != null
                      ? 'Best: ${bestScore! * 10} m ($bestScore pts)'
                      : (unlocked
                          ? '7 prompts • Open to dive'
                          : '7 prompts • Watch short ad to unlock'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: GlimmerColors.sky,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            unlocked ? Icons.play_circle_fill_rounded : Icons.lock_outline_rounded,
            color: unlocked ? GlimmerColors.cyanBright : GlimmerColors.gold,
          ),
        ],
      ),
    );
  }
}

class _ThemeAtlasTab extends StatelessWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _UnlockCheck isUnlocked;
  final _LaunchCallback onLaunch;

  const _ThemeAtlasTab({
    required this.library,
    required this.progress,
    required this.isUnlocked,
    required this.onLaunch,
  });

  ({IconData icon, Color color}) _themeStyle(String key) {
    return switch (key.toLowerCase()) {
      'nature' => (icon: Icons.eco_rounded, color: GlimmerColors.cyanBright),
      'geography' => (icon: Icons.public_rounded, color: GlimmerColors.foam),
      'movies' => (icon: Icons.movie_filter_rounded, color: GlimmerColors.coral),
      'sports' => (icon: Icons.sports_soccer_rounded, color: GlimmerColors.amber),
      'science' => (icon: Icons.biotech_rounded, color: GlimmerColors.violet),
      'history' => (icon: Icons.account_balance_rounded, color: GlimmerColors.gold),
      'words' => (icon: Icons.spellcheck_rounded, color: GlimmerColors.magenta),
      _ => (icon: Icons.category_rounded, color: GlimmerColors.cyanBright),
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
            'Theme Biomes Atlas',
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
                child: AbyssGlassCard(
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
                                  '$completed / ${entry.value.length} sets explored',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: GlimmerColors.sky,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GlowPill(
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
                              GlimmerColors.abyss.withValues(alpha: 0.7),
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
                                      color: GlimmerColors.gold,
                                    ),
                              backgroundColor: GlimmerColors.abyss
                                  .withValues(alpha: 0.8),
                              side: BorderSide(
                                color: progress.bestScoreForSet(
                                          'theme_${entry.key}_$i',
                                        ) !=
                                        null
                                    ? GlimmerColors.gold
                                    : style.color.withValues(alpha: 0.35),
                              ),
                              label: Text(
                                progress.bestScoreForSet(
                                          'theme_${entry.key}_$i',
                                        ) !=
                                        null
                                    ? 'Set ${i + 1} (${progress.bestScoreForSet('theme_${entry.key}_$i')} pts)'
                                    : 'Set ${i + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: () {
                                onLaunch(
                                  mode: DiveMode.theme,
                                  setId: 'theme_${entry.key}_$i',
                                  title: '$label • Set ${i + 1}',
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

class _FieldGuideTab extends StatefulWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _LaunchCallback onLaunch;

  const _FieldGuideTab({
    required this.library,
    required this.progress,
    required this.onLaunch,
  });

  @override
  State<_FieldGuideTab> createState() => _FieldGuideTabState();
}

class _FieldGuideTabState extends State<_FieldGuideTab> {
  int _section = 0; // 0 = Discoveries, 1 = Daily Archive

  @override
  Widget build(BuildContext context) {
    final unlocked = ReefDiscovery.unlockedCount(widget.progress);
    final totalDiscoveries = ReefDiscovery.catalog.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: GlimmerColors.trench.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: GlimmerColors.cyanBright.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentButton(
                    label: 'Discoveries ($unlocked/$totalDiscoveries)',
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
                    childAspectRatio: 0.80,
                  ),
                  itemCount: ReefDiscovery.catalog.length,
                  itemBuilder: (context, i) {
                    final item = ReefDiscovery.catalog[i];
                    final isFound = item.isUnlocked(widget.progress);
                    return AbyssGlassCard(
                      accentColor: isFound
                          ? item.accentColor
                          : GlimmerColors.sky.withValues(alpha: 0.35),
                      elevatedGlow: isFound,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Opacity(
                            opacity: isFound ? 1.0 : 0.26,
                            child: Image.asset(
                              item.asset,
                              width: 62,
                              height: 62,
                              filterQuality: FilterQuality.none,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isFound ? item.name : 'Undiscovered',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 14,
                                  color: isFound
                                      ? GlimmerColors.ice
                                      : GlimmerColors.sky,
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
                                  ? GlimmerColors.foam
                                  : GlimmerColors.sky.withValues(alpha: 0.8),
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
                      child: AbyssGlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        onTap: () {
                          widget.onLaunch(
                            mode: DiveMode.archive,
                            setId: 'archive_$i',
                            title: 'Archive Daily #${i + 1}',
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
                                color: GlimmerColors.oceanDeep,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.anchor_rounded,
                                color: GlimmerColors.foam,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Daily Dive #${i + 1}',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const Text(
                                    '7 prompts • Archive replay',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: GlimmerColors.sky,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.play_arrow_rounded,
                              color: GlimmerColors.cyanBright,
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
              ? GlimmerColors.cyanBright.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: selected
              ? Border.all(
                  color: GlimmerColors.cyanBright.withValues(alpha: 0.55),
                )
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? GlimmerColors.ice : GlimmerColors.sky,
          ),
        ),
      ),
    );
  }
}

class _LogbookTab extends StatelessWidget {
  final ProgressStore progress;
  const _LogbookTab({required this.progress});

  @override
  Widget build(BuildContext context) {
    final rank = DiverRank.forXp(progress.totalXp);
    final nextRank = DiverRank.nextForXp(progress.totalXp);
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
        AbyssGlassCard(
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
                          'DIVER RANK',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: GlimmerColors.sky,
                          ),
                        ),
                        Text(
                          rank.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  GlowPill(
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
                  backgroundColor: GlimmerColors.abyss.withValues(alpha: 0.7),
                  valueColor: AlwaysStoppedAnimation<Color>(rank.color),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                nextRank != null
                    ? '${nextRank.minXp - progress.totalXp} XP to ${nextRank.title}'
                    : 'Maximum Diver Rank Achieved!',
                style: const TextStyle(fontSize: 12, color: GlimmerColors.sky),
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
              icon: Icons.arrow_downward_rounded,
              label: 'Deepest Dive',
              value: '${progress.deepestMeters} m',
              color: GlimmerColors.cyanBright,
            ),
            _MetricCard(
              icon: Icons.bolt_rounded,
              label: 'Rush Best',
              value: '${progress.bestRushScore} pts',
              color: GlimmerColors.coral,
            ),
            _MetricCard(
              icon: Icons.diamond_rounded,
              label: 'Gems Found',
              value: '${progress.totalGemsAllModes}',
              color: GlimmerColors.gold,
            ),
            _MetricCard(
              icon: Icons.local_fire_department_rounded,
              label: 'Best Streak',
              value: '${progress.bestStreak} days',
              color: GlimmerColors.amber,
            ),
            _MetricCard(
              icon: Icons.scuba_diving_rounded,
              label: 'Sets Explored',
              value: '${progress.totalDivesCompleted}',
              color: GlimmerColors.foam,
            ),
            _MetricCard(
              icon: Icons.auto_awesome_rounded,
              label: 'Discoveries',
              value:
                  '${ReefDiscovery.unlockedCount(progress)}/${ReefDiscovery.catalog.length}',
              color: GlimmerColors.violet,
            ),
          ],
        ),
        const SizedBox(height: 14),
        AbyssGlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Answer Rarity Mastery',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final tier in tierOrder) ...[
                Row(
                  children: [
                    Image.asset(
                      tier.chipAsset,
                      width: 20,
                      height: 20,
                      filterQuality: FilterQuality.none,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 86,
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
                              GlimmerColors.abyss.withValues(alpha: 0.7),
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
    return AbyssGlassCard(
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
                    color: GlimmerColors.sky,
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
                ?.copyWith(color: GlimmerColors.ice),
          ),
        ],
      ),
    );
  }
}
