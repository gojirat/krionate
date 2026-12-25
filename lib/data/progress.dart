import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/session.dart';
import '../core/tiers.dart';
import '../ui/theme.dart';

enum EmblemTheme {
  emerald,
  volt,
  violet,
  coral,
  apexGold;

  String get label => switch (this) {
        EmblemTheme.emerald => 'Emerald Core',
        EmblemTheme.volt => 'Volt Pulse',
        EmblemTheme.violet => 'Ultraviolet',
        EmblemTheme.coral => 'Coral Surge',
        EmblemTheme.apexGold => 'Apex Gold',
      };

  Color get auraColor => switch (this) {
        EmblemTheme.emerald => VaultColors.emerald,
        EmblemTheme.volt => VaultColors.cyanPulse,
        EmblemTheme.violet => VaultColors.violet,
        EmblemTheme.coral => VaultColors.coral,
        EmblemTheme.apexGold => VaultColors.gold,
      };

  int get requiredStreak => switch (this) {
        EmblemTheme.emerald => 0,
        EmblemTheme.volt => 3,
        EmblemTheme.violet => 7,
        EmblemTheme.coral => 14,
        EmblemTheme.apexGold => 30,
      };
}

class DailyRecord {
  final String dateKey;
  final int dayIndex;
  final int score;
  final int apexKeys;

  const DailyRecord({
    required this.dateKey,
    required this.dayIndex,
    required this.score,
    required this.apexKeys,
  });

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'dayIndex': dayIndex,
        'score': score,
        'apexKeys': apexKeys,
      };

  factory DailyRecord.fromJson(Map<String, dynamic> json) => DailyRecord(
        dateKey: json['dateKey'] as String,
        dayIndex: json['dayIndex'] as int,
        score: json['score'] as int,
        apexKeys: json['apexKeys'] as int? ?? json['gems'] as int? ?? 0,
      );
}

class ProgressStore extends ChangeNotifier {
  static const _kDailyRecords = 'nv_daily_records';
  static const _kSetBestScores = 'nv_set_best_scores';
  static const _kCurrentStreak = 'nv_current_streak';
  static const _kBestStreak = 'nv_best_streak';
  static const _kLastDailyDate = 'nv_last_daily_date';
  static const _kSelectedEmblem = 'nv_selected_emblem';
  static const _kTotalXp = 'nv_total_xp';
  static const _kTierCounts = 'nv_tier_counts';
  static const _kBestRushScore = 'nv_best_rush_score';
  static const _kBestRushHits = 'nv_best_rush_hits';

  final SharedPreferences _prefs;

  Map<String, DailyRecord> _dailyRecords = {};
  Map<String, int> _setBestScores = {};
  final Map<Tier, int> _tierCounts = {};
  int _currentStreak = 0;
  int _bestStreak = 0;
  int _totalXp = 0;
  int _bestRushScore = 0;
  int _bestRushHits = 0;
  String? _lastDailyDate;
  EmblemTheme _selectedEmblem = EmblemTheme.emerald;

  ProgressStore(this._prefs) {
    _load();
  }

  Map<String, DailyRecord> get dailyRecords => Map.unmodifiable(_dailyRecords);
  Map<String, int> get setBestScores => Map.unmodifiable(_setBestScores);
  Map<Tier, int> get tierCounts => Map.unmodifiable(_tierCounts);
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;
  int get totalXp => _totalXp;
  int get bestRushScore => _bestRushScore;
  int get bestRushHits => _bestRushHits;
  EmblemTheme get selectedEmblem => _selectedEmblem;

  int get totalRunsCompleted =>
      _dailyRecords.length + _setBestScores.length;

  int get totalApexFound {
    var total = 0;
    for (final r in _dailyRecords.values) {
      total += r.apexKeys;
    }
    return total;
  }

  int get totalApexAllModes {
    final fromTiers = _tierCounts[Tier.gem] ?? 0;
    return fromTiers > totalApexFound ? fromTiers : totalApexFound;
  }

  int get rareHitsCount =>
      (_tierCounts[Tier.pearl] ?? 0) +
      (_tierCounts[Tier.abyssal] ?? 0) +
      (_tierCounts[Tier.gem] ?? 0);

  int countForTier(Tier tier) => _tierCounts[tier] ?? 0;

  int get deepestBlocks {
    var best = _bestRushScore * 10;
    for (final r in _dailyRecords.values) {
      if (r.score * 10 > best) best = r.score * 10;
    }
    for (final s in _setBestScores.values) {
      if (s * 10 > best) best = s * 10;
    }
    return best;
  }

  bool isEmblemUnlocked(EmblemTheme theme) => _bestStreak >= theme.requiredStreak;

  static String dateKeyFor(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  bool hasCompletedToday(DateTime now) =>
      _dailyRecords.containsKey(dateKeyFor(now));

  DailyRecord? recordForDate(DateTime date) =>
      _dailyRecords[dateKeyFor(date)];

  int? bestScoreForSet(String setId) => _setBestScores[setId];

  int completedThemeSets(String themeKey, int totalSets) {
    var count = 0;
    for (var i = 0; i < totalSets; i++) {
      if (_setBestScores.containsKey('theme_${themeKey}_$i')) {
        count += 1;
      }
    }
    return count;
  }

  void _load() {
    final rawDaily = _prefs.getString(_kDailyRecords);
    if (rawDaily != null) {
      final decoded = jsonDecode(rawDaily) as Map<String, dynamic>;
      _dailyRecords = decoded.map(
        (k, v) => MapEntry(k, DailyRecord.fromJson(v as Map<String, dynamic>)),
      );
    }

    final rawSets = _prefs.getString(_kSetBestScores);
    if (rawSets != null) {
      final decoded = jsonDecode(rawSets) as Map<String, dynamic>;
      _setBestScores = decoded.map((k, v) => MapEntry(k, v as int));
    }

    final rawTiers = _prefs.getString(_kTierCounts);
    if (rawTiers != null) {
      final decoded = jsonDecode(rawTiers) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final tier = Tier.fromKey(entry.key);
        if (tier != null) {
          _tierCounts[tier] = entry.value as int;
        }
      }
    }

    _currentStreak = _prefs.getInt(_kCurrentStreak) ?? 0;
    _bestStreak = _prefs.getInt(_kBestStreak) ?? 0;
    _totalXp = _prefs.getInt(_kTotalXp) ?? 0;
    _bestRushScore = _prefs.getInt(_kBestRushScore) ?? 0;
    _bestRushHits = _prefs.getInt(_kBestRushHits) ?? 0;
    _lastDailyDate = _prefs.getString(_kLastDailyDate);

    final emblemName = _prefs.getString(_kSelectedEmblem);
    if (emblemName != null) {
      _selectedEmblem = EmblemTheme.values.firstWhere(
        (e) => e.name == emblemName,
        orElse: () => EmblemTheme.emerald,
      );
    }
  }

  Future<void> _recordOutcomesAndXp(
    int score,
    List<PromptOutcome> outcomes,
  ) async {
    if (score > 0) {
      _totalXp += score;
      await _prefs.setInt(_kTotalXp, _totalXp);
    }
    if (outcomes.isNotEmpty) {
      var changed = false;
      for (final o in outcomes) {
        final t = o.tier;
        if (t != null) {
          _tierCounts[t] = (_tierCounts[t] ?? 0) + 1;
          changed = true;
        }
      }
      if (changed) {
        await _prefs.setString(
          _kTierCounts,
          jsonEncode(_tierCounts.map((k, v) => MapEntry(k.name, v))),
        );
      }
    }
  }

  Future<void> recordDailyRun({
    required DateTime date,
    required int dayIndex,
    required int score,
    required int apexKeys,
    required bool countsForStreak,
    List<PromptOutcome> outcomes = const [],
  }) async {
    final key = dateKeyFor(date);
    final existing = _dailyRecords[key];
    if (existing == null || score > existing.score) {
      _dailyRecords[key] = DailyRecord(
        dateKey: key,
        dayIndex: dayIndex,
        score: score,
        apexKeys: apexKeys,
      );
      await _prefs.setString(
        _kDailyRecords,
        jsonEncode(_dailyRecords.map((k, v) => MapEntry(k, v.toJson()))),
      );
    }

    if (countsForStreak && _lastDailyDate != key) {
      final yesterday = dateKeyFor(date.subtract(const Duration(days: 1)));
      if (_lastDailyDate == yesterday) {
        _currentStreak += 1;
      } else {
        _currentStreak = 1;
      }
      if (_currentStreak > _bestStreak) {
        _bestStreak = _currentStreak;
      }
      _lastDailyDate = key;
      await _prefs.setInt(_kCurrentStreak, _currentStreak);
      await _prefs.setInt(_kBestStreak, _bestStreak);
      await _prefs.setString(_kLastDailyDate, key);
    }

    await _recordOutcomesAndXp(score, outcomes);
    notifyListeners();
  }

  Future<void> recordSetRun({
    required String setId,
    required int score,
    List<PromptOutcome> outcomes = const [],
  }) async {
    final prev = _setBestScores[setId] ?? -1;
    if (score > prev) {
      _setBestScores[setId] = score;
      await _prefs.setString(_kSetBestScores, jsonEncode(_setBestScores));
    }
    await _recordOutcomesAndXp(score, outcomes);
    notifyListeners();
  }

  Future<void> recordOverclockRush({
    required int score,
    required int hits,
    List<PromptOutcome> outcomes = const [],
  }) async {
    if (score > _bestRushScore) {
      _bestRushScore = score;
      await _prefs.setInt(_kBestRushScore, _bestRushScore);
    }
    if (hits > _bestRushHits) {
      _bestRushHits = hits;
      await _prefs.setInt(_kBestRushHits, _bestRushHits);
    }
    await _recordOutcomesAndXp(score, outcomes);
    notifyListeners();
  }

  Future<void> selectEmblem(EmblemTheme theme) async {
    _selectedEmblem = theme;
    await _prefs.setString(_kSelectedEmblem, theme.name);
    notifyListeners();
  }

  Future<void> resetAll() async {
    _dailyRecords.clear();
    _setBestScores.clear();
    _tierCounts.clear();
    _currentStreak = 0;
    _bestStreak = 0;
    _totalXp = 0;
    _bestRushScore = 0;
    _bestRushHits = 0;
    _lastDailyDate = null;
    _selectedEmblem = EmblemTheme.emerald;
    await _prefs.remove(_kDailyRecords);
    await _prefs.remove(_kSetBestScores);
    await _prefs.remove(_kTierCounts);
    await _prefs.remove(_kCurrentStreak);
    await _prefs.remove(_kBestStreak);
    await _prefs.remove(_kTotalXp);
    await _prefs.remove(_kBestRushScore);
    await _prefs.remove(_kBestRushHits);
    await _prefs.remove(_kLastDailyDate);
    await _prefs.remove(_kSelectedEmblem);
    notifyListeners();
  }
}
