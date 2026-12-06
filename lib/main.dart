import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/ad_service.dart';
import 'app/audio_service.dart';
import 'app/review_manager.dart';
import 'data/content_loader.dart';
import 'data/progress.dart';
import 'data/settings.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsStore(prefs);
  final progress = ProgressStore(prefs);
  final audio = AudioService(settings);
  final ads = AdService();
  final reviews = ReviewManager(prefs);
  await ads.initialize();
  final library = await ContentLibrary.load();

  runApp(
    GlimmerDeepApp(
      library: library,
      progress: progress,
      settings: settings,
      audio: audio,
      ads: ads,
      reviews: reviews,
    ),
  );
}

class GlimmerDeepApp extends StatefulWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final SettingsStore settings;
  final AudioService audio;
  final AdService ads;
  final ReviewManager reviews;

  const GlimmerDeepApp({
    super.key,
    required this.library,
    required this.progress,
    required this.settings,
    required this.audio,
    required this.ads,
    required this.reviews,
  });

  @override
  State<GlimmerDeepApp> createState() => _GlimmerDeepAppState();
}

class _GlimmerDeepAppState extends State<GlimmerDeepApp> {
  late bool _showOnboarding = !widget.settings.onboardingSeen;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.ads.prepareAndLoadAds();
    });
  }

  @override
  void dispose() {
    widget.ads.dispose();
    super.dispose();
  }

  static const List<Locale> _supportedLocales = [
    Locale('en', 'US'),
    Locale('en', 'GB'),
    Locale('en', 'AU'),
    Locale('en', 'CA'),
    Locale('ar', 'SA'),
    Locale('ca'),
    Locale('cs'),
    Locale('da'),
    Locale('de', 'DE'),
    Locale('el'),
    Locale('es', 'ES'),
    Locale('es', 'MX'),
    Locale('fi'),
    Locale('fr', 'FR'),
    Locale('fr', 'CA'),
    Locale('he'),
    Locale('hi'),
    Locale('hr'),
    Locale('hu'),
    Locale('id'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('ms'),
    Locale('nl', 'NL'),
    Locale('nb'),
    Locale('pl'),
    Locale('pt', 'BR'),
    Locale('pt', 'PT'),
    Locale('ro'),
    Locale('ru'),
    Locale('sk'),
    Locale('sv'),
    Locale('th'),
    Locale('tr'),
    Locale('uk'),
    Locale('vi'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Krakion: Daily Word Trivia',
      debugShowCheckedModeBanner: false,
      theme: buildGlimmerTheme(),
      supportedLocales: _supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeResolutionCallback: (deviceLocale, supported) {
        if (deviceLocale == null) return const Locale('en', 'US');
        for (final locale in supported) {
          if (locale.languageCode == deviceLocale.languageCode &&
              (locale.countryCode == deviceLocale.countryCode ||
                  locale.scriptCode == deviceLocale.scriptCode)) {
            return locale;
          }
        }
        for (final locale in supported) {
          if (locale.languageCode == deviceLocale.languageCode) {
            return locale;
          }
        }
        return const Locale('en', 'US');
      },
      home: _showOnboarding
          ? OnboardingScreen(
              settings: widget.settings,
              onDone: () => setState(() => _showOnboarding = false),
            )
          : HomeShell(
              library: widget.library,
              progress: widget.progress,
              settings: widget.settings,
              audio: widget.audio,
              ads: widget.ads,
              reviews: widget.reviews,
            ),
    );
  }
}
