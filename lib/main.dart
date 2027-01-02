import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:blessed_account/blessed_account.dart';
import 'package:blessed_account/testing.dart' show FakeAuthGateway;
import 'firebase_options.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:io';

import 'data/bible_books.dart';
import 'state/theme_provider.dart';
import 'state/read_settings_provider.dart';
import 'ui/screens/present_screen.dart';
import 'state/surface_style_provider.dart';
import 'theme/app_theme.dart';
import 'ui/screens/main_nav_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;
import 'data/local_storage/preferences_service.dart';
import 'ui/screens/splash_loading_screen.dart';
import 'state/bible_provider.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/widgets/restore_prompt.dart';
import 'state/profile_provider.dart';
import 'theme/design_tokens.dart';

import 'package:flutter/foundation.dart';
import 'ui/widgets/app_error_fallback.dart';

import 'data/credits.dart';
import 'services/firebase_setup.dart';
import 'services/widget_update_service.dart';
import 'sync/bible_sync.dart';
import 'utils/log.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/l10n.dart';
import 'state/locale_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Windows and Linux have no native sqflite plugin; the FFI factory opens
  // the same database files through bundled SQLite.
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Windows and Linux play chapter audio through media_kit (libmpv).
    JustAudioMediaKit.ensureInitialized();
  }
  late final SharedPreferences rawPrefs;
  await Future.wait([
    // Set up background audio before the widget tree can create a player.
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS))
      JustAudioBackground.init(
        androidNotificationChannelId: 'com.baraka.bibleapp.audio',
        androidNotificationChannelName: 'Bible audio',
        androidNotificationOngoing: true,
      ),
    if (cloudFeaturesEnabled) _guardStartup('Firebase setup', _startFirebase),
    SharedPreferences.getInstance().then((p) => rawPrefs = p),
  ]);
  final prefs = PreferencesService(rawPrefs);
  registerFontLicenses();

  // Branded fallback instead of the red error screen in release builds.
  ErrorWidget.builder = (FlutterErrorDetails details) {
    if (kDebugMode) {
      return ErrorWidget(details.exception);
    }
    return AppErrorFallback(details: details);
  };

  // Desktop runs without Firebase, so it gets the package's in-memory gateway:
  // signed out, no account, no cloud sync. Everything else works offline.
  final firebaseGateway = cloudFeaturesEnabled ? FirebaseAuthGateway() : null;
  final AuthGateway authGateway = firebaseGateway ?? FakeAuthGateway();

  runApp(
    ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        authGatewayProvider.overrideWithValue(authGateway),
      ],
      child: const TheBlessedBibleApp(),
    ),
  );

  // Defer Play Integrity / DeviceCheck and Google Sign-In IPC until after
  // Flutter schedules its first frame so the native splash dismisses faster.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future.wait([
      if (cloudFeaturesEnabled)
        _guardStartup('Crash reporting setup',
            () => initCrashReporting(enabled: prefs.crashReportsEnabled)),
      if (cloudFeaturesEnabled) activateAppCheck(),
      if (firebaseGateway != null)
        _guardStartup('Google sign-in setup', firebaseGateway.initialize),
    ]);
  });
}

/// Account, sync and crash reporting all need a Firebase project registered for
/// this platform. Only the phones have one: on desktop the native SDK aborts the
/// process on the placeholder keys it finds, so the desktop build is offline.
final bool cloudFeaturesEnabled = !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

void _applyAppOrientation(AppOrientation orientation) {
  SystemChrome.setPreferredOrientations(switch (orientation) {
    AppOrientation.auto => const [],
    AppOrientation.portrait => const [DeviceOrientation.portraitUp],
    AppOrientation.landscape => const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
  });
}

Future<void> _startFirebase() => Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

Future<void> _guardStartup(String what, Future<void> Function() step) async {
  try {
    await step();
  } catch (e) {
    logDebug('$what failed: $e');
  }
}

/// `BIBLE_PRESENT="John 3:16"` starts the app straight in the projector.
///
/// A church operator pins the Mac to the projector's display and launches it
/// into the verse to show, instead of clicking through the reader first. It is
/// also how the projector screen is screenshotted during development.
final PresentScreen? _launchPresentation = _parsePresentOnLaunch();

PresentScreen? _parsePresentOnLaunch() {
  if (kIsWeb) return null;
  final raw = Platform.environment['BIBLE_PRESENT']?.trim();
  if (raw == null || raw.isEmpty) return null;
  final match = RegExp(r'^(.+?)\s+(\d+)(?::(\d+))?$').firstMatch(raw);
  if (match == null) return null;
  final wanted = match.group(1)!.trim().toLowerCase();
  final bookNumber =
      kBibleBookNames.indexWhere((b) => b.toLowerCase() == wanted) + 1;
  if (bookNumber < 1) return null;
  return PresentScreen(
    bookNumber: bookNumber,
    bookName: kBibleBookNames[bookNumber - 1],
    chapterNumber: int.parse(match.group(2)!),
    startVerse: int.tryParse(match.group(3) ?? '') ?? 1,
  );
}

class TheBlessedBibleApp extends ConsumerStatefulWidget {
  const TheBlessedBibleApp({super.key});

  @override
  ConsumerState<TheBlessedBibleApp> createState() => _TheBlessedBibleAppState();
}

/// Shows the app and, when the operator pinned the Mac to a verse, opens the
/// projector as a route on top of it.
///
/// The projector used to be the root screen in that path, which left Esc with
/// nothing to pop: an operator launching into a verse could not get back to
/// the reader at all.
class _LaunchIntoProjector extends StatefulWidget {
  const _LaunchIntoProjector({required this.child, this.presentation});

  final Widget child;
  final Widget? presentation;

  @override
  State<_LaunchIntoProjector> createState() => _LaunchIntoProjectorState();
}

class _LaunchIntoProjectorState extends State<_LaunchIntoProjector> {
  @override
  void initState() {
    super.initState();
    final presentation = widget.presentation;
    if (presentation == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => presentation,
      ));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _TheBlessedBibleAppState extends ConsumerState<TheBlessedBibleApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyAppOrientation(ref.read(readSettingsProvider).appOrientation);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasCompletedOnboarding = ref.watch(onboardingCompleteProvider);

    // Onboarding needs none of this: the whole-KJV load, the home-screen
    // widget syncs and the account listeners are pure background cost, and
    // starting them at launch makes the first taps stutter on a cold device.
    // They start together with the splash that waits for the Bible instead.
    final bool isBibleLoading;
    if (hasCompletedOnboarding) {
      ref.watch(widgetUpdateServiceProvider);
      // Account sync (bookmarks, highlights, notes): kept alive for the app's
      // lifetime without rebuilding it on every status change.
      ref.listen(syncControllerProvider, (_, __) {});
      isBibleLoading = ref.watch(bibleProvider.select((s) => s.isLoading));
    } else {
      isBibleLoading = false;
    }

    ref.listen<AppOrientation>(
      readSettingsProvider.select((s) => s.appOrientation),
      (_, next) => _applyAppOrientation(next),
    );

    final themeMode = ref.watch(themeProvider);
    // The theme on screen. For Daily rotation this is today's theme, picked
    // from the light or dark pool to match the phone's setting.
    final resolvedTheme = ref.watch(resolvedThemeProvider);
    final surfaceStyle = ref.watch(surfaceStyleProvider);

    ThemeData lightBase = resolvedTheme == AppThemeMode.lilies
        ? AppTheme.liliesTheme(14.0)
        : resolvedTheme == AppThemeMode.roses
            ? AppTheme.rosesTheme(14.0)
            : resolvedTheme == AppThemeMode.olives
                ? AppTheme.olivesTheme(14.0)
                : resolvedTheme == AppThemeMode.priestlyPurple
                    ? AppTheme.priestlyPurpleTheme(14.0)
                    : resolvedTheme == AppThemeMode.galileeBlue
                        ? AppTheme.galileeBlueTheme(14.0)
                        : resolvedTheme == AppThemeMode.scarletRed
                            ? AppTheme.scarletRedTheme(14.0)
                            : resolvedTheme == AppThemeMode.sepia
                                ? AppTheme.sepiaTheme(14.0)
                                : resolvedTheme == AppThemeMode.dawn
                                    ? AppTheme.dawnTheme(14.0)
                                    : resolvedTheme == AppThemeMode.fresh
                                        ? AppTheme.freshTheme(14.0)
                                        : AppTheme.lightTheme(14.0);

    ThemeData darkBase = resolvedTheme == AppThemeMode.dawn
        ? AppTheme.dawnTheme(14.0)
        : resolvedTheme == AppThemeMode.dusk
            ? AppTheme.duskTheme(14.0)
            : resolvedTheme == AppThemeMode.fresh
                ? AppTheme.freshTheme(14.0)
                : resolvedTheme == AppThemeMode.oled
                    ? AppTheme.darkTheme(14.0, isAmoled: true)
                    : AppTheme.darkTheme(14.0);

    final prefsService = ref.watch(preferencesProvider);
    final hasExplicitSurface =
        prefsService.prefs.containsKey('app_surface_style');
    final applyPaperlikeToLight = surfaceStyle == SurfaceStyle.paperlike;
    final applyPaperlikeToDark = surfaceStyle == SurfaceStyle.paperlike ||
        (themeMode == AppThemeMode.automatic && !hasExplicitSurface);

    if (applyPaperlikeToLight) {
      lightBase = lightBase.applyPaperlike();
    }

    if (applyPaperlikeToDark) {
      darkBase = resolvedTheme == AppThemeMode.fresh
          ? darkBase.applyFreshPaperlike()
          : darkBase.applyPaperlike();
    }

    final locale = ref.watch(appLocaleProvider);

    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeListResolutionCallback: resolveAppLocale,
      debugShowCheckedModeBanner: false,
      // Onboarding keeps its own fixed colours, so a theme picked there
      // only needs to switch, not lerp: animating it rebuilt the whole
      // onboarding tree every frame for 600 ms and made the taps stutter.
      themeAnimationDuration: hasCompletedOnboarding
          ? const Duration(milliseconds: 600)
          : Duration.zero,
      themeAnimationCurve: Curves.easeInOut,
      // Always the resolved theme's own brightness. Daily rotation used to
      // map to ThemeMode.system, so a light theme of the day on a phone in
      // dark mode showed the plain dark theme instead (and the reverse),
      // while screens drew that day's backgrounds on top.
      themeMode: resolvedTheme.isDark ? ThemeMode.dark : ThemeMode.light,
      theme: lightBase,
      darkTheme: darkBase,
      // One gate for the whole app: onboarding, then the splash until the
      // offline Bible is ready, then home. Screens flip these states
      // instead of replacing the root route, so there is always a page.
      // The projector opens over the app's own pages even when the operator
      // launched straight into it, so escaping it leaves them in the reader
      // instead of a stranded root screen.
      home: _LaunchIntoProjector(
        presentation: _launchPresentation,
        child: AnimatedSwitcher(
          duration: Motion.of(context, Motion.fast),
          child: !hasCompletedOnboarding
              ? const OnboardingScreen(key: ValueKey('onboarding'))
              : (isBibleLoading
                  ? const SplashLoadingScreen(key: ValueKey('splash'))
                  : const RestorePromptHost(
                      key: ValueKey('home'), child: MainNavScreen())),
        ),
      ),
    );
  }
}
