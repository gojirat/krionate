import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App Store-compliant review manager (Guideline 5.6.1 / HIG):
/// - Uses Apple's native SKStoreReviewController (`requestReview`) exclusively
///   for automatic prompts — never custom star dialogs or pre-prompt gates.
/// - Triggers only after completed positive milestones (never on launch or
///   mid-gameplay) with local cooldown and annual cap mirroring OS limits.
/// - Opens the App Store review page directly via `openStoreListing` when the
///   user taps the explicit "Rate Krakion on App Store" button in Settings.
class ReviewManager {
  static const String appStoreId = '6843716361';
  static const String _kPromptTimestampsMs = 'gd_review_prompt_timestamps_ms';
  static const String _kCompletedDives = 'gd_review_completed_dives';
  static const int _minCompletedDives = 2;
  static const int _maxPromptsPerYear = 3;
  static const Duration _cooldown = Duration(days: 60);
  static const Duration _annualWindow = Duration(days: 365);

  final SharedPreferences _prefs;
  final InAppReview _inAppReview = InAppReview.instance;

  ReviewManager(this._prefs);

  bool get _isSupported =>
      !kIsWeb && (Platform.isIOS || Platform.isMacOS || Platform.isAndroid);

  /// Records a completed dive and requests the native OS review dialog if
  /// the user has reached a positive milestone and cooldown/quota rules pass.
  Future<void> maybeRequestReview({
    required int totalDivesCompleted,
    required int lastScore,
  }) async {
    if (!_isSupported) return;

    final recorded = (_prefs.getInt(_kCompletedDives) ?? 0) + 1;
    await _prefs.setInt(_kCompletedDives, recorded);
    final effectiveDives =
        recorded > totalDivesCompleted ? recorded : totalDivesCompleted;

    if (effectiveDives < _minCompletedDives || lastScore <= 0) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final cutoffMs = nowMs - _annualWindow.inMilliseconds;
    final recentPrompts = (_prefs.getStringList(_kPromptTimestampsMs) ?? [])
        .map(int.tryParse)
        .whereType<int>()
        .where((ts) => ts >= cutoffMs)
        .toList()
      ..sort();

    if (recentPrompts.length >= _maxPromptsPerYear) return;
    if (recentPrompts.isNotEmpty &&
        nowMs - recentPrompts.last < _cooldown.inMilliseconds) {
      return;
    }

    if (await _inAppReview.isAvailable()) {
      recentPrompts.add(nowMs);
      await _prefs.setStringList(
        _kPromptTimestampsMs,
        recentPrompts.map((ts) => ts.toString()).toList(),
      );
      await _inAppReview.requestReview();
    }
  }

  /// Opens the App Store listing directly when tapped by the user in Settings.
  Future<void> openStoreListing() async {
    if (!_isSupported) return;
    await _inAppReview.openStoreListing(appStoreId: appStoreId);
  }
}
