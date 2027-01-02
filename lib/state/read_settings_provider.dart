import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReadingViewMode { full, partial, pinned }

/// Layout for verse actions when verses are selected.
/// - [classic]: compact Apple-style bottom sheet (dock stays 64pt).
/// - [classicInline]: the previous tall in-dock stack (400pt), kept as an
///   option for anyone who preferred the original behaviour.
/// - [horizontal]: minimal single row (default).
/// - [raindrop]: vertical pill beside the FAB.
/// - [radial]: long-press opens a circular ring of actions.
enum VerseActionStyle { classic, classicInline, horizontal, raindrop, radial }

enum ReadingLayout { single, interleaved, sideBySide, chips }

enum SelectorHeight { quarter, half, full }

enum DictionaryScope {
  term,
  termAndTricky,
  everything,
  difficult,
  difficultAndNames
}

/// Underline behavior for non-KJV English versions (BBE, WEB, ...).
/// KJV always follows [DictionaryScope]; other English versions default
/// to contested words only (BBE's Basic-English vocabulary needs almost
/// no archaic-word marking).
enum NonKjvDictionaryMode { followScope, contestedOnly, off }

enum StrongsIndicatorStyle { asterisk, chain, number }

enum PopupStyle { bottomSheet, floating }

/// Size of the "Continue listening" card on Home.
/// - [small]: slim one-row card (default).
/// - [medium]: the previous card's height.
/// - [large]: the tall editorial card.
enum HomePlayerSize { small, medium, large }

/// App screen orientation. [auto] follows the device rotation setting.
enum AppOrientation { auto, portrait, landscape }

/// Look of the commentary surfaces.
/// - [refined]: editorial layout — verse pull-quote card, pill filters and
///   generous prose spacing (default).
/// - [classic]: the previous flat layout, kept as a preset for anyone who
///   prefers it.
enum CommentaryStyle { refined, classic }

class ReadSettingsState {
  final ReadingViewMode readingViewMode;
  final bool isGlowEnabled;
  final VerseActionStyle verseActionStyle;
  final int activeHighlightColorIndex;
  final bool isManualNavHidden;
  // Words of Jesus always render in red; verse numbers always show;
  // cross-references are always available (toggles removed).
  final bool keepScreenAwake;
  final int defaultStartTab; // 0=Home, 1=Read, 2=Search, 3=Study
  final ReadingLayout readingLayout;
  final bool fabLongPressToNav;
  final SelectorHeight selectorHeight;
  final bool syncSavedItemsLanguage;
  final bool showChipsOnSavedItems;
  final bool dictionaryUnderlinesEnabled;
  final DictionaryScope dictionaryScope;
  final NonKjvDictionaryMode nonKjvDictionaryMode;

  final bool showStrongsNumbers;
  final StrongsIndicatorStyle strongsIndicatorStyle;
  final PopupStyle popupStyle;
  final HomePlayerSize homePlayerSize;

  /// Reading speed for plan pace estimates (words per minute).
  /// 100 = relaxed, 130 = standard, 200 = brisk.
  final int readingWpm;

  final CommentaryStyle commentaryStyle;
  final AppOrientation appOrientation;

  const ReadSettingsState({
    this.readingViewMode = ReadingViewMode.pinned,
    this.isGlowEnabled = true,
    this.verseActionStyle = VerseActionStyle.horizontal,
    this.activeHighlightColorIndex = 2,
    this.isManualNavHidden = false,
    this.keepScreenAwake = false,
    this.defaultStartTab = 0,
    this.readingLayout = ReadingLayout.single,
    this.fabLongPressToNav = true,
    // Note: SelectorHeight.half currently maps to initialChildSize 0.75 (labeled "3/4" in UI)
    // Quarter maps to 0.5 ("Half") and Full maps to 1.0.
    this.selectorHeight = SelectorHeight.half,
    this.syncSavedItemsLanguage = true,
    this.showChipsOnSavedItems = false,
    this.dictionaryUnderlinesEnabled = true,
    this.dictionaryScope = DictionaryScope.termAndTricky,
    this.nonKjvDictionaryMode = NonKjvDictionaryMode.contestedOnly,
    this.showStrongsNumbers = false,
    this.strongsIndicatorStyle = StrongsIndicatorStyle.asterisk,
    this.popupStyle = PopupStyle.bottomSheet,
    this.homePlayerSize = HomePlayerSize.small,
    this.readingWpm = 130,
    this.commentaryStyle = CommentaryStyle.refined,
    this.appOrientation = AppOrientation.auto,
  });

  ReadSettingsState copyWith({
    ReadingViewMode? readingViewMode,
    bool? isGlowEnabled,
    VerseActionStyle? verseActionStyle,
    int? activeHighlightColorIndex,
    bool? isManualNavHidden,
    bool? keepScreenAwake,
    int? defaultStartTab,
    ReadingLayout? readingLayout,
    bool? fabLongPressToNav,
    SelectorHeight? selectorHeight,
    bool? syncSavedItemsLanguage,
    bool? showChipsOnSavedItems,
    bool? dictionaryUnderlinesEnabled,
    DictionaryScope? dictionaryScope,
    NonKjvDictionaryMode? nonKjvDictionaryMode,
    bool? showStrongsNumbers,
    StrongsIndicatorStyle? strongsIndicatorStyle,
    PopupStyle? popupStyle,
    HomePlayerSize? homePlayerSize,
    int? readingWpm,
    CommentaryStyle? commentaryStyle,
    AppOrientation? appOrientation,
  }) {
    return ReadSettingsState(
      readingViewMode: readingViewMode ?? this.readingViewMode,
      isGlowEnabled: isGlowEnabled ?? this.isGlowEnabled,
      verseActionStyle: verseActionStyle ?? this.verseActionStyle,
      activeHighlightColorIndex:
          activeHighlightColorIndex ?? this.activeHighlightColorIndex,
      isManualNavHidden: isManualNavHidden ?? this.isManualNavHidden,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      defaultStartTab: defaultStartTab ?? this.defaultStartTab,
      readingLayout: readingLayout ?? this.readingLayout,
      fabLongPressToNav: fabLongPressToNav ?? this.fabLongPressToNav,
      selectorHeight: selectorHeight ?? this.selectorHeight,
      syncSavedItemsLanguage:
          syncSavedItemsLanguage ?? this.syncSavedItemsLanguage,
      showChipsOnSavedItems:
          showChipsOnSavedItems ?? this.showChipsOnSavedItems,
      dictionaryUnderlinesEnabled:
          dictionaryUnderlinesEnabled ?? this.dictionaryUnderlinesEnabled,
      dictionaryScope: dictionaryScope ?? this.dictionaryScope,
      nonKjvDictionaryMode: nonKjvDictionaryMode ?? this.nonKjvDictionaryMode,
      showStrongsNumbers: showStrongsNumbers ?? this.showStrongsNumbers,
      strongsIndicatorStyle:
          strongsIndicatorStyle ?? this.strongsIndicatorStyle,
      popupStyle: popupStyle ?? this.popupStyle,
      homePlayerSize: homePlayerSize ?? this.homePlayerSize,
      readingWpm: readingWpm ?? this.readingWpm,
      commentaryStyle: commentaryStyle ?? this.commentaryStyle,
      appOrientation: appOrientation ?? this.appOrientation,
    );
  }
}

class ReadSettingsNotifier extends Notifier<ReadSettingsState> {
  static const _readingViewModeKey = 'read_settings_view_mode';
  static const _isGlowEnabledKey = 'read_settings_is_glow_enabled';
  static const _verseActionStyleKey = 'read_settings_verse_action_style';
  static const _activeHighlightColorIndexKey =
      'read_settings_active_highlight_color';
  static const _isManualNavHiddenKey = 'read_settings_is_manual_nav_hidden';
  static const _readingLayoutKey = 'read_settings_reading_layout';
  static const _selectorHeightKey = 'read_settings_selector_height';
  static const _readingWpmKey = 'read_settings_reading_wpm';
  static const _commentaryStyleKey = 'read_settings_commentary_style';
  static const _homePlayerSizeKey = 'read_settings_home_player_size';
  static const _appOrientationKey = 'read_settings_app_orientation';

  @override
  ReadSettingsState build() {
    _loadSettings();
    return const ReadSettingsState();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final modeString = prefs.getString(_readingViewModeKey);
    final isGlowEnabled = prefs.getBool(_isGlowEnabledKey) ?? true;
    final verseStyleString = prefs.getString(_verseActionStyleKey);
    final activeHighlightIndex = prefs.getInt(_activeHighlightColorIndexKey);
    final isManualNavHidden = prefs.getBool(_isManualNavHiddenKey) ?? false;
    final keepScreenAwake = prefs.getBool('keep_screen_awake') ?? false;
    final defaultStartTab = prefs.getInt('default_start_tab') ?? 0;
    final layoutString = prefs.getString(_readingLayoutKey);
    final fabLongPressToNav = prefs.getBool('fab_long_press_to_nav') ?? true;
    final selectorHeightString = prefs.getString(_selectorHeightKey);
    final syncSavedItemsLanguage =
        prefs.getBool('sync_saved_items_language') ?? true;
    final showChipsOnSavedItems =
        prefs.getBool('show_chips_on_saved_items') ?? false;
    final dictionaryUnderlinesEnabled =
        prefs.getBool('dictionaryUnderlinesEnabled') ?? true;
    final dictScopeString = prefs.getString('dictionaryScope');
    final showStrongsNumbers = prefs.getBool('show_strongs_numbers') ?? false;
    DictionaryScope dictScope = DictionaryScope.termAndTricky;
    if (dictScopeString != null) {
      dictScope = DictionaryScope.values.firstWhere(
        (e) => e.name == dictScopeString,
        orElse: () => DictionaryScope.termAndTricky,
      );
    }
    NonKjvDictionaryMode nonKjvMode = NonKjvDictionaryMode.contestedOnly;
    final nonKjvString = prefs.getString('nonKjvDictionaryMode');
    if (nonKjvString != null) {
      nonKjvMode = NonKjvDictionaryMode.values.firstWhere(
        (e) => e.name == nonKjvString,
        orElse: () => NonKjvDictionaryMode.contestedOnly,
      );
    }

    ReadingViewMode mode = ReadingViewMode.pinned;
    if (modeString != null) {
      mode = ReadingViewMode.values.firstWhere(
        (e) => e.name == modeString,
        orElse: () => ReadingViewMode.pinned,
      );
    }

    VerseActionStyle verseStyle = VerseActionStyle.horizontal;
    if (verseStyleString != null) {
      verseStyle = VerseActionStyle.values.firstWhere(
        (e) => e.name == verseStyleString,
        orElse: () => VerseActionStyle.horizontal,
      );
    }

    ReadingLayout layout = ReadingLayout.single;
    if (layoutString != null) {
      layout = ReadingLayout.values.firstWhere(
        (e) => e.name == layoutString,
        orElse: () => ReadingLayout.single,
      );
    }

    // Default to 'half', which maps to 0.75 (3/4) height in the UI
    SelectorHeight selectorHeight = SelectorHeight.half;
    if (selectorHeightString != null) {
      selectorHeight = SelectorHeight.values.firstWhere(
        (e) => e.name == selectorHeightString,
        orElse: () => SelectorHeight.half,
      );
    }

    final strongsStyleString = prefs.getString('strongs_indicator_style');
    StrongsIndicatorStyle strongsStyle = StrongsIndicatorStyle.asterisk;
    if (strongsStyleString != null) {
      strongsStyle = StrongsIndicatorStyle.values.firstWhere(
        (e) => e.name == strongsStyleString,
        orElse: () => StrongsIndicatorStyle.asterisk,
      );
    }

    final commentaryStyleString = prefs.getString(_commentaryStyleKey);
    CommentaryStyle commentaryStyle = CommentaryStyle.refined;
    if (commentaryStyleString != null) {
      commentaryStyle = CommentaryStyle.values.firstWhere(
        (e) => e.name == commentaryStyleString,
        orElse: () => CommentaryStyle.refined,
      );
    }

    final homePlayerString = prefs.getString(_homePlayerSizeKey);
    HomePlayerSize homePlayerSize = HomePlayerSize.small;
    if (homePlayerString != null) {
      homePlayerSize = HomePlayerSize.values.firstWhere(
        (e) => e.name == homePlayerString,
        orElse: () => HomePlayerSize.small,
      );
    }

    final orientationString = prefs.getString(_appOrientationKey);
    AppOrientation appOrientation = AppOrientation.auto;
    if (orientationString != null) {
      appOrientation = AppOrientation.values.firstWhere(
        (e) => e.name == orientationString,
        orElse: () => AppOrientation.auto,
      );
    }

    final popupStyleString = prefs.getString('popup_style');
    PopupStyle popupStyle = PopupStyle.bottomSheet;
    if (popupStyleString != null) {
      popupStyle = PopupStyle.values.firstWhere(
        (e) => e.name == popupStyleString,
        orElse: () => PopupStyle.bottomSheet,
      );
    }

    state = state.copyWith(
      readingViewMode: mode,
      isGlowEnabled: isGlowEnabled,
      verseActionStyle: verseStyle,
      activeHighlightColorIndex: activeHighlightIndex ?? 2,
      isManualNavHidden: isManualNavHidden,
      keepScreenAwake: keepScreenAwake,
      defaultStartTab: defaultStartTab,
      readingLayout: layout,
      fabLongPressToNav: fabLongPressToNav,
      selectorHeight: selectorHeight,
      syncSavedItemsLanguage: syncSavedItemsLanguage,
      showChipsOnSavedItems: showChipsOnSavedItems,
      dictionaryUnderlinesEnabled: dictionaryUnderlinesEnabled,
      dictionaryScope: dictScope,
      nonKjvDictionaryMode: nonKjvMode,
      showStrongsNumbers: showStrongsNumbers,
      strongsIndicatorStyle: strongsStyle,
      popupStyle: popupStyle,
      homePlayerSize: homePlayerSize,
      readingWpm: prefs.getInt(_readingWpmKey) ?? 130,
      commentaryStyle: commentaryStyle,
      appOrientation: appOrientation,
    );
  }

  Future<void> setAppOrientation(AppOrientation orientation) async {
    state = state.copyWith(appOrientation: orientation);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_appOrientationKey, orientation.name);
  }

  Future<void> setCommentaryStyle(CommentaryStyle style) async {
    state = state.copyWith(commentaryStyle: style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_commentaryStyleKey, style.name);
  }

  Future<void> setHomePlayerSize(HomePlayerSize size) async {
    state = state.copyWith(homePlayerSize: size);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_homePlayerSizeKey, size.name);
  }

  Future<void> setPopupStyle(PopupStyle style) async {
    state = state.copyWith(popupStyle: style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('popup_style', style.name);
  }

  Future<void> setFabLongPressToNav(bool value) async {
    state = state.copyWith(fabLongPressToNav: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('fab_long_press_to_nav', value);
  }

  Future<void> setReadingLayout(ReadingLayout layout) async {
    state = state.copyWith(readingLayout: layout);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_readingLayoutKey, layout.name);
  }

  Future<void> setReadingViewMode(ReadingViewMode mode) async {
    state = state.copyWith(
        readingViewMode: mode,
        isManualNavHidden:
            mode == ReadingViewMode.full || mode == ReadingViewMode.partial
                ? false
                : state.isManualNavHidden);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_readingViewModeKey, mode.name);
    if (mode == ReadingViewMode.full || mode == ReadingViewMode.partial) {
      await prefs.setBool(_isManualNavHiddenKey, false);
    }
  }

  Future<void> setGlowEnabled(bool isEnabled) async {
    state = state.copyWith(isGlowEnabled: isEnabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isGlowEnabledKey, isEnabled);
  }

  Future<void> setVerseActionStyle(VerseActionStyle style) async {
    state = state.copyWith(verseActionStyle: style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_verseActionStyleKey, style.name);
  }

  /// Steps to the next highlight colour (wraps). Used by the compact
  /// verse-action sheet, which has no room for a full swatch strip.
  Future<void> cycleHighlightColor() async {
    const count = 5;
    final next = (state.activeHighlightColorIndex + 1) % count;
    await setActiveHighlightColorIndex(next);
  }

  Future<void> setActiveHighlightColorIndex(int index) async {
    state = state.copyWith(activeHighlightColorIndex: index);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_activeHighlightColorIndexKey, index);
  }

  Future<void> setManualNavHidden(bool isHidden) async {
    state = state.copyWith(isManualNavHidden: isHidden);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isManualNavHiddenKey, isHidden);
  }

  Future<void> setKeepScreenAwake(bool value) async {
    state = state.copyWith(keepScreenAwake: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('keep_screen_awake', value);
  }

  Future<void> setDefaultStartTab(int index) async {
    state = state.copyWith(defaultStartTab: index);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('default_start_tab', index);
  }

  Future<void> setSelectorHeight(SelectorHeight height) async {
    state = state.copyWith(selectorHeight: height);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectorHeightKey, height.name);
  }

  Future<void> setSyncSavedItemsLanguage(bool value) async {
    state = state.copyWith(syncSavedItemsLanguage: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sync_saved_items_language', value);
  }

  Future<void> setDictionaryUnderlinesEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dictionaryUnderlinesEnabled', value);
    state = state.copyWith(dictionaryUnderlinesEnabled: value);
  }

  Future<void> setDictionaryScope(DictionaryScope scope) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dictionaryScope', scope.name);
    state = state.copyWith(dictionaryScope: scope);
  }

  Future<void> setNonKjvDictionaryMode(NonKjvDictionaryMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nonKjvDictionaryMode', mode.name);
    state = state.copyWith(nonKjvDictionaryMode: mode);
  }

  Future<void> setShowChipsOnSavedItems(bool value) async {
    state = state.copyWith(showChipsOnSavedItems: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_chips_on_saved_items', value);
  }

  Future<void> setStrongsIndicatorStyle(StrongsIndicatorStyle style) async {
    state = state.copyWith(strongsIndicatorStyle: style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('strongs_indicator_style', style.name);
  }

  Future<void> setShowStrongsNumbers(bool value) async {
    state = state.copyWith(showStrongsNumbers: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_strongs_numbers', value);
  }

  /// Reading speed preset for plan pace estimates. Clamped to 60..300 wpm.
  Future<void> setReadingWpm(int value) async {
    final wpm = value.clamp(60, 300);
    state = state.copyWith(readingWpm: wpm);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_readingWpmKey, wpm);
  }
}

final readSettingsProvider =
    NotifierProvider<ReadSettingsNotifier, ReadSettingsState>(
        ReadSettingsNotifier.new);
