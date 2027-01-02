import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ro.dart';
import 'app_localizations_sw.dart';
import 'app_localizations_tl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt'),
    Locale('ro'),
    Locale('sw'),
    Locale('tl')
  ];

  /// No description provided for @a11yTextSmaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get a11yTextSmaller;

  /// No description provided for @a11yTextLarger.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get a11yTextLarger;

  /// No description provided for @a11yNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get a11yNotifications;

  /// No description provided for @a11yShowNav.
  ///
  /// In en, this message translates to:
  /// **'Show navigation'**
  String get a11yShowNav;

  /// No description provided for @a11yHideNav.
  ///
  /// In en, this message translates to:
  /// **'Hide navigation'**
  String get a11yHideNav;

  /// No description provided for @a11yVersesSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse selected} other{{count} verses selected}}'**
  String a11yVersesSelected(int count);

  /// No description provided for @a11yMakePrimary.
  ///
  /// In en, this message translates to:
  /// **'Make main translation'**
  String get a11yMakePrimary;

  /// No description provided for @a11yPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get a11yPreviousWeek;

  /// No description provided for @a11yNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get a11yNextWeek;

  /// No description provided for @a11yRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get a11yRead;

  /// No description provided for @accountEditName.
  ///
  /// In en, this message translates to:
  /// **'Edit display name'**
  String get accountEditName;

  /// No description provided for @accountChooseName.
  ///
  /// In en, this message translates to:
  /// **'Choose display name'**
  String get accountChooseName;

  /// No description provided for @accountNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your display name'**
  String get accountNameHint;

  /// No description provided for @accountSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get accountSave;

  /// No description provided for @accountNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Display name updated.'**
  String get accountNameUpdated;

  /// No description provided for @studyVerseOfTheDayHistory.
  ///
  /// In en, this message translates to:
  /// **'Verse of the day history'**
  String get studyVerseOfTheDayHistory;

  /// No description provided for @studyWordOfTheDayHistory.
  ///
  /// In en, this message translates to:
  /// **'Word of the day history'**
  String get studyWordOfTheDayHistory;

  /// No description provided for @studyRecentWords.
  ///
  /// In en, this message translates to:
  /// **'Recent words'**
  String get studyRecentWords;

  /// No description provided for @accountAddName.
  ///
  /// In en, this message translates to:
  /// **'Add your name'**
  String get accountAddName;

  /// No description provided for @accountNameSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your name. Check your connection and try again.'**
  String get accountNameSaveFailed;

  /// No description provided for @accountSignOutSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Your data stays safe in your account. Choose what this device keeps.'**
  String get accountSignOutSheetBody;

  /// No description provided for @accountKeepStudyData.
  ///
  /// In en, this message translates to:
  /// **'Keep my study data on this device'**
  String get accountKeepStudyData;

  /// No description provided for @accountKeepStudyDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks, highlights, notes, plans and progress'**
  String get accountKeepStudyDataSubtitle;

  /// No description provided for @accountKeepName.
  ///
  /// In en, this message translates to:
  /// **'Keep my name on this device'**
  String get accountKeepName;

  /// No description provided for @accountKeepNameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ll show as \"{name}\" instead of \"Guest\"'**
  String accountKeepNameSubtitle(String name);

  /// No description provided for @accountSigningOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out…'**
  String get accountSigningOut;

  /// No description provided for @accountSignedOutAs.
  ///
  /// In en, this message translates to:
  /// **'Signed out. You\'re using the app as {name}.'**
  String accountSignedOutAs(String name);

  /// No description provided for @accountSignedOutGuest.
  ///
  /// In en, this message translates to:
  /// **'Signed out. You\'re using the app as a guest.'**
  String get accountSignedOutGuest;

  /// No description provided for @accountResetDevice.
  ///
  /// In en, this message translates to:
  /// **'Reset this device'**
  String get accountResetDevice;

  /// No description provided for @accountResetDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Erase study data on this device only'**
  String get accountResetDeviceSubtitle;

  /// No description provided for @accountResetErases.
  ///
  /// In en, this message translates to:
  /// **'Erases on this device:'**
  String get accountResetErases;

  /// No description provided for @accountResetEraseItems.
  ///
  /// In en, this message translates to:
  /// **'• Bookmarks, highlights, notes and journal\n• Reading plans, progress and streaks\n• Downloaded translations'**
  String get accountResetEraseItems;

  /// No description provided for @accountResetStays.
  ///
  /// In en, this message translates to:
  /// **'Stays: settings, theme, your name, the offline Bible and your account\'s cloud data.'**
  String get accountResetStays;

  /// No description provided for @accountResetSignOutOption.
  ///
  /// In en, this message translates to:
  /// **'Sign out and reset'**
  String get accountResetSignOutOption;

  /// No description provided for @accountResetSignOutOptionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your data stays in your account. Sign in again to bring it back.'**
  String get accountResetSignOutOptionSubtitle;

  /// No description provided for @accountResetStayOption.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in and re-download'**
  String get accountResetStayOption;

  /// No description provided for @accountResetStayOptionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clears this device, then downloads a fresh copy from your account.'**
  String get accountResetStayOptionSubtitle;

  /// No description provided for @accountResetDeleteCloud.
  ///
  /// In en, this message translates to:
  /// **'Also delete my cloud data'**
  String get accountResetDeleteCloud;

  /// No description provided for @accountResetDeleteCloudSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Removes this app\'s bookmarks, highlights, notes and plans from your account for good. Your account and Blessed Arcade stay.'**
  String get accountResetDeleteCloudSubtitle;

  /// No description provided for @accountResetAndDeleteCloud.
  ///
  /// In en, this message translates to:
  /// **'Reset and delete cloud data'**
  String get accountResetAndDeleteCloud;

  /// No description provided for @accountDeleteCloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your cloud data?'**
  String get accountDeleteCloudTitle;

  /// No description provided for @accountDeleteCloudWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get accountDeleteCloudWord;

  /// No description provided for @accountDeleteCloudBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes this app\'s synced data from your account, on every device. It can\'t be undone.\n\nType {word} to confirm.'**
  String accountDeleteCloudBody(String word);

  /// No description provided for @accountDeleteCloudAction.
  ///
  /// In en, this message translates to:
  /// **'Delete cloud data'**
  String get accountDeleteCloudAction;

  /// No description provided for @accountResetting.
  ///
  /// In en, this message translates to:
  /// **'Resetting…'**
  String get accountResetting;

  /// No description provided for @accountResetDeviceDone.
  ///
  /// In en, this message translates to:
  /// **'This device has been reset.'**
  String get accountResetDeviceDone;

  /// No description provided for @accountCloudDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your cloud data, so nothing was erased. Check your connection and try again.'**
  String get accountCloudDeleteFailed;

  /// No description provided for @accountDeletingAccount.
  ///
  /// In en, this message translates to:
  /// **'Deleting account…'**
  String get accountDeletingAccount;

  /// No description provided for @audioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No recording for this chapter'**
  String get audioUnavailable;

  /// No description provided for @audioNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the audio. Check your connection.'**
  String get audioNetworkError;

  /// No description provided for @audioSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get audioSpeed;

  /// No description provided for @audioOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get audioOffline;

  /// No description provided for @audioDownload.
  ///
  /// In en, this message translates to:
  /// **'Download {book} {chapter}'**
  String audioDownload(String book, String chapter);

  /// No description provided for @audioClearDownloads.
  ///
  /// In en, this message translates to:
  /// **'Clear downloads'**
  String get audioClearDownloads;

  /// No description provided for @audioStreamNote.
  ///
  /// In en, this message translates to:
  /// **'Streams while you listen · about 1 MB a chapter'**
  String get audioStreamNote;

  /// No description provided for @audioListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get audioListen;

  /// No description provided for @audioPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get audioPlay;

  /// No description provided for @audioPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get audioPause;

  /// No description provided for @audioNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Verse {verse}'**
  String audioNowPlaying(Object verse);

  /// No description provided for @audioFollow.
  ///
  /// In en, this message translates to:
  /// **'Scroll with the audio'**
  String get audioFollow;

  /// No description provided for @audioFollowPaused.
  ///
  /// In en, this message translates to:
  /// **'Scroll paused'**
  String get audioFollowPaused;

  /// No description provided for @audioBackToVerse.
  ///
  /// In en, this message translates to:
  /// **'Back to the playing verse'**
  String get audioBackToVerse;

  /// No description provided for @audioSleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get audioSleepTimer;

  /// No description provided for @audioSleepOff.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer off'**
  String get audioSleepOff;

  /// No description provided for @audioSleepRemaining.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String audioSleepRemaining(Object time);

  /// No description provided for @audioDownloadBook.
  ///
  /// In en, this message translates to:
  /// **'Download all of {book}'**
  String audioDownloadBook(String book);

  /// No description provided for @audioChaptersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String audioChaptersCount(int count);

  /// No description provided for @audioBookDownloading.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} chapters'**
  String audioBookDownloading(Object done, Object total);

  /// No description provided for @audioListenInWeb.
  ///
  /// In en, this message translates to:
  /// **'Read along in WEB'**
  String get audioListenInWeb;

  /// No description provided for @audioSyncApprox.
  ///
  /// In en, this message translates to:
  /// **'Verse sync is estimated. Tap a verse to correct it.'**
  String get audioSyncApprox;

  /// No description provided for @audioPlayFromVerse.
  ///
  /// In en, this message translates to:
  /// **'Play from this verse'**
  String get audioPlayFromVerse;

  /// No description provided for @audioAdvanceTitle.
  ///
  /// In en, this message translates to:
  /// **'When a chapter ends'**
  String get audioAdvanceTitle;

  /// No description provided for @audioAdvanceChapter.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get audioAdvanceChapter;

  /// No description provided for @audioAdvanceBook.
  ///
  /// In en, this message translates to:
  /// **'Stop at the end of the book'**
  String get audioAdvanceBook;

  /// No description provided for @audioAdvanceOff.
  ///
  /// In en, this message translates to:
  /// **'Stop at the end of the chapter'**
  String get audioAdvanceOff;

  /// No description provided for @audioDownloadPause.
  ///
  /// In en, this message translates to:
  /// **'Pause download'**
  String get audioDownloadPause;

  /// No description provided for @audioDownloadResume.
  ///
  /// In en, this message translates to:
  /// **'Resume download'**
  String get audioDownloadResume;

  /// No description provided for @audioDownloadCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get audioDownloadCancel;

  /// No description provided for @audioDownloadPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get audioDownloadPaused;

  /// No description provided for @audioAnchorFromHere.
  ///
  /// In en, this message translates to:
  /// **'Sync the audio from here'**
  String get audioAnchorFromHere;

  /// No description provided for @audioContinueListening.
  ///
  /// In en, this message translates to:
  /// **'Continue listening'**
  String get audioContinueListening;

  /// No description provided for @audioPausedAt.
  ///
  /// In en, this message translates to:
  /// **'Paused at {time}'**
  String audioPausedAt(Object time);

  /// No description provided for @audioPlayChapter.
  ///
  /// In en, this message translates to:
  /// **'Play {book} {chapter}'**
  String audioPlayChapter(String book, String chapter);

  /// No description provided for @audioNowPlayingLabel.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get audioNowPlayingLabel;

  /// No description provided for @audioReturnTo.
  ///
  /// In en, this message translates to:
  /// **'Back to {book} {chapter} · {time}'**
  String audioReturnTo(String book, String chapter, String time);

  /// No description provided for @studyWordStudy.
  ///
  /// In en, this message translates to:
  /// **'Word study'**
  String get studyWordStudy;

  /// No description provided for @studyTermsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 term} other{{count} terms}}'**
  String studyTermsCount(int count);

  /// No description provided for @studyShowMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show more} other{Show {count} more}}'**
  String studyShowMore(int count);

  /// No description provided for @studyAllVerses.
  ///
  /// In en, this message translates to:
  /// **'All verses'**
  String get studyAllVerses;

  /// No description provided for @studyGreekLabel.
  ///
  /// In en, this message translates to:
  /// **'Gk'**
  String get studyGreekLabel;

  /// No description provided for @studyHebrewLabel.
  ///
  /// In en, this message translates to:
  /// **'Hb'**
  String get studyHebrewLabel;

  /// No description provided for @studyNoWordStudyYet.
  ///
  /// In en, this message translates to:
  /// **'No word study terms for this verse.'**
  String get studyNoWordStudyYet;

  /// No description provided for @studyStrongsChip.
  ///
  /// In en, this message translates to:
  /// **'Strong\'s {id}'**
  String studyStrongsChip(String id);

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'The Blessed Bible'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get commonSkip;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get commonShare;

  /// No description provided for @commonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as device'**
  String get languageSystem;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The language of menus and buttons. Your Bible translation is chosen separately.'**
  String get languageSubtitle;

  /// No description provided for @homeWotdUnavailableNow.
  ///
  /// In en, this message translates to:
  /// **'Word of the day is unavailable right now.'**
  String get homeWotdUnavailableNow;

  /// No description provided for @spaceCouldNotFinishPlain.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish that. Please try again.'**
  String get spaceCouldNotFinishPlain;

  /// No description provided for @readTranslationsLoadErrorPlain.
  ///
  /// In en, this message translates to:
  /// **'Could not load translations.'**
  String get readTranslationsLoadErrorPlain;

  /// No description provided for @readDeleteTranslationBody.
  ///
  /// In en, this message translates to:
  /// **'You can get it again from the translations list at any time.'**
  String get readDeleteTranslationBody;

  /// No description provided for @readDeleteFailedPlain.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete it. Please try again.'**
  String get readDeleteFailedPlain;

  /// No description provided for @readCrossRefsLoadErrorPlain.
  ///
  /// In en, this message translates to:
  /// **'Could not load cross-references.'**
  String get readCrossRefsLoadErrorPlain;

  /// No description provided for @readVerseLoadErrorPlain.
  ///
  /// In en, this message translates to:
  /// **'Could not load this verse.'**
  String get readVerseLoadErrorPlain;

  /// No description provided for @searchClearRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear recent searches?'**
  String get searchClearRecentTitle;

  /// No description provided for @searchClearRecentBody.
  ///
  /// In en, this message translates to:
  /// **'Your recent searches will be removed from this device.'**
  String get searchClearRecentBody;

  /// No description provided for @searchClearRecentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClearRecentConfirm;

  /// No description provided for @readHighlightsRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Highlight removed} other{{count} highlights removed}}'**
  String readHighlightsRemoved(int count);

  /// No description provided for @readVersesHighlighted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Verse highlighted} other{{count} verses highlighted}}'**
  String readVersesHighlighted(int count);

  /// No description provided for @readBookmarksRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Bookmark removed} other{{count} bookmarks removed}}'**
  String readBookmarksRemoved(int count);

  /// No description provided for @readVersesBookmarked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Verse bookmarked} other{{count} verses bookmarked}}'**
  String readVersesBookmarked(int count);

  /// No description provided for @storiesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load stories.'**
  String get storiesLoadFailed;

  /// No description provided for @studyEntriesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load entries.'**
  String get studyEntriesLoadFailed;

  /// No description provided for @studyDictionaryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the dictionary.'**
  String get studyDictionaryLoadFailed;

  /// No description provided for @studyEntryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this entry.'**
  String get studyEntryLoadFailed;

  /// No description provided for @studyOpenScreenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open that screen.'**
  String get studyOpenScreenFailed;

  /// No description provided for @studyWordUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Removed from saved words'**
  String get studyWordUnsaved;

  /// No description provided for @plansBuilderSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save plan.'**
  String get plansBuilderSaveFailed;

  /// No description provided for @plansBuilderLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not set up the plan builder.'**
  String get plansBuilderLoadFailed;

  /// No description provided for @plansDetailLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this plan.'**
  String get plansDetailLoadFailed;

  /// No description provided for @plansTrackRemoved.
  ///
  /// In en, this message translates to:
  /// **'Track removed'**
  String get plansTrackRemoved;

  /// No description provided for @yourSpaceBookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get yourSpaceBookmarkRemoved;

  /// No description provided for @yourSpaceHighlightRemoved.
  ///
  /// In en, this message translates to:
  /// **'Highlight removed'**
  String get yourSpaceHighlightRemoved;

  /// No description provided for @settingsStretchHome.
  ///
  /// In en, this message translates to:
  /// **'Stretch home to the window'**
  String get settingsStretchHome;

  /// No description provided for @settingsStretchHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off keeps a readable column; on fills the whole width of a wide screen.'**
  String get settingsStretchHomeSubtitle;

  /// No description provided for @onboardingTagline.
  ///
  /// In en, this message translates to:
  /// **'Scripture, without distraction.'**
  String get onboardingTagline;

  /// No description provided for @onboardingPickLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get onboardingPickLanguage;

  /// No description provided for @onboardingLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'You can change this any time in Settings.'**
  String get onboardingLanguageHint;

  /// No description provided for @onboardingBibleTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Bible'**
  String get onboardingBibleTitle;

  /// No description provided for @onboardingBibleBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the translation you read most. You can show a second one side by side.'**
  String get onboardingBibleBody;

  /// No description provided for @onboardingParallel.
  ///
  /// In en, this message translates to:
  /// **'Also show {name} alongside'**
  String onboardingParallel(String name);

  /// No description provided for @onboardingPrimaryVersion.
  ///
  /// In en, this message translates to:
  /// **'Main translation'**
  String get onboardingPrimaryVersion;

  /// No description provided for @onboardingSecondaryVersion.
  ///
  /// In en, this message translates to:
  /// **'Second translation'**
  String get onboardingSecondaryVersion;

  /// No description provided for @onboardingSecondaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Shown alongside your main Bible in parallel view'**
  String get onboardingSecondaryDesc;

  /// No description provided for @onboardingLookTitle.
  ///
  /// In en, this message translates to:
  /// **'Make it comfortable'**
  String get onboardingLookTitle;

  /// No description provided for @onboardingLookBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a page color, font and text size. Everything can be fine-tuned later.'**
  String get onboardingLookBody;

  /// No description provided for @onboardingThemeDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily rotation'**
  String get onboardingThemeDaily;

  /// No description provided for @onboardingThemeDailyDesc.
  ///
  /// In en, this message translates to:
  /// **'Changes daily to reflect the rich themes of Scripture'**
  String get onboardingThemeDailyDesc;

  /// No description provided for @onboardingFontFamily.
  ///
  /// In en, this message translates to:
  /// **'Font style'**
  String get onboardingFontFamily;

  /// No description provided for @onboardingShuffleHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to shuffle'**
  String get onboardingShuffleHint;

  /// No description provided for @onboardingThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get onboardingThemeLight;

  /// No description provided for @onboardingThemeSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get onboardingThemeSepia;

  /// No description provided for @onboardingThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get onboardingThemeDark;

  /// No description provided for @onboardingTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get onboardingTextSize;

  /// No description provided for @onboardingPreviewVerse.
  ///
  /// In en, this message translates to:
  /// **'In the beginning was the Word, and the Word was with God, and the Word was God.'**
  String get onboardingPreviewVerse;

  /// No description provided for @onboardingPreviewRef.
  ///
  /// In en, this message translates to:
  /// **'John 1:1'**
  String get onboardingPreviewRef;

  /// No description provided for @onboardingFeaturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything for your daily walk'**
  String get onboardingFeaturesTitle;

  /// No description provided for @onboardingFeatureWordTitle.
  ///
  /// In en, this message translates to:
  /// **'The Pure Word'**
  String get onboardingFeatureWordTitle;

  /// No description provided for @onboardingFeatureWordBody.
  ///
  /// In en, this message translates to:
  /// **'Read without distraction, with highlights, notes and bookmarks.'**
  String get onboardingFeatureWordBody;

  /// No description provided for @onboardingFeaturePlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading plans'**
  String get onboardingFeaturePlansTitle;

  /// No description provided for @onboardingFeaturePlansBody.
  ///
  /// In en, this message translates to:
  /// **'Chronological, thematic or your own — with gentle reminders.'**
  String get onboardingFeaturePlansBody;

  /// No description provided for @onboardingFeatureStudyTitle.
  ///
  /// In en, this message translates to:
  /// **'Deep study'**
  String get onboardingFeatureStudyTitle;

  /// No description provided for @onboardingFeatureStudyBody.
  ///
  /// In en, this message translates to:
  /// **'Commentary, dictionary, Strong\'s and maps, right beside the text.'**
  String get onboardingFeatureStudyBody;

  /// No description provided for @onboardingFeatureSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Kept safe'**
  String get onboardingFeatureSyncTitle;

  /// No description provided for @onboardingFeatureSyncBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in any time to sync across your devices. No account needed to read.'**
  String get onboardingFeatureSyncBody;

  /// No description provided for @onboardingBegin.
  ///
  /// In en, this message translates to:
  /// **'Begin reading'**
  String get onboardingBegin;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStep(int current, int total);

  /// No description provided for @onboardingReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'A gentle daily reminder'**
  String get onboardingReminderTitle;

  /// No description provided for @onboardingReminderBody.
  ///
  /// In en, this message translates to:
  /// **'A short nudge at the time you choose helps build a daily habit. We only notify you for reading — never ads.'**
  String get onboardingReminderBody;

  /// No description provided for @onboardingReminderToggle.
  ///
  /// In en, this message translates to:
  /// **'Remind me to read each day'**
  String get onboardingReminderToggle;

  /// No description provided for @onboardingReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get onboardingReminderTime;

  /// No description provided for @onboardingReminderPermission.
  ///
  /// In en, this message translates to:
  /// **'Your phone will ask permission to show notifications. You can change this later in Settings.'**
  String get onboardingReminderPermission;

  /// No description provided for @onboardingAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your notes safe'**
  String get onboardingAccountTitle;

  /// No description provided for @onboardingAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Signing in is optional. The app works fully offline without an account. With one, your highlights, notes, bookmarks and plans are backed up and kept in step across your devices.'**
  String get onboardingAccountBody;

  /// No description provided for @onboardingSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String onboardingSignedInAs(String name);

  /// No description provided for @onboardingNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get onboardingNotNow;

  /// No description provided for @planFlowEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Read the Bible with a plan'**
  String get planFlowEmptyTitle;

  /// No description provided for @planFlowEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A few chapters a day, at your own pace.'**
  String get planFlowEmptyBody;

  /// No description provided for @planFlowPickPlan.
  ///
  /// In en, this message translates to:
  /// **'Pick a plan'**
  String get planFlowPickPlan;

  /// No description provided for @planFlowAllPlans.
  ///
  /// In en, this message translates to:
  /// **'All plans'**
  String get planFlowAllPlans;

  /// No description provided for @planFlowYourPlans.
  ///
  /// In en, this message translates to:
  /// **'Your plans · {count} active'**
  String planFlowYourPlans(int count);

  /// No description provided for @planFlowTodayDay.
  ///
  /// In en, this message translates to:
  /// **'Today · Day {day}'**
  String planFlowTodayDay(int day);

  /// No description provided for @planFlowCatchUpDay.
  ///
  /// In en, this message translates to:
  /// **'Catch up · Day {day}'**
  String planFlowCatchUpDay(int day);

  /// No description provided for @planFlowDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done for today ✓'**
  String get planFlowDoneToday;

  /// No description provided for @planFlowNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next · Day {day}'**
  String planFlowNextDay(int day);

  /// No description provided for @planFlowReadToday.
  ///
  /// In en, this message translates to:
  /// **'Read today'**
  String get planFlowReadToday;

  /// No description provided for @planFlowReadDay.
  ///
  /// In en, this message translates to:
  /// **'Read day {day}'**
  String planFlowReadDay(int day);

  /// No description provided for @planFlowReadAhead.
  ///
  /// In en, this message translates to:
  /// **'Read ahead'**
  String get planFlowReadAhead;

  /// No description provided for @planFlowPlanComplete.
  ///
  /// In en, this message translates to:
  /// **'Plan complete'**
  String get planFlowPlanComplete;

  /// No description provided for @planFlowPlanCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ve read every day of this plan.'**
  String get planFlowPlanCompleteBody;

  /// No description provided for @planFlowStartAndRead.
  ///
  /// In en, this message translates to:
  /// **'Start & read day 1'**
  String get planFlowStartAndRead;

  /// No description provided for @planFlowStartOn.
  ///
  /// In en, this message translates to:
  /// **'Start on {date}'**
  String planFlowStartOn(String date);

  /// No description provided for @planFlowStartsToday.
  ///
  /// In en, this message translates to:
  /// **'Starts today'**
  String get planFlowStartsToday;

  /// No description provided for @planFlowStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String planFlowStartsOn(String date);

  /// No description provided for @planFlowChangeDate.
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get planFlowChangeDate;

  /// No description provided for @planFlowShowEarlier.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 earlier day} other{Show {count} earlier days}}'**
  String planFlowShowEarlier(int count);

  /// No description provided for @planFlowPace.
  ///
  /// In en, this message translates to:
  /// **'Pace'**
  String get planFlowPace;

  /// No description provided for @planFlowFinishDay.
  ///
  /// In en, this message translates to:
  /// **'Finish day {day}'**
  String planFlowFinishDay(int day);

  /// No description provided for @planFlowMarkDayComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark day complete'**
  String get planFlowMarkDayComplete;

  /// No description provided for @planFlowUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next: {label}'**
  String planFlowUpNext(String label);

  /// No description provided for @planFlowReaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Day {day} · {plan}'**
  String planFlowReaderSubtitle(int day, String plan);

  /// No description provided for @planFlowPassages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passage} other{{count} passages}}'**
  String planFlowPassages(int count);

  /// No description provided for @planFlowMyPlans.
  ///
  /// In en, this message translates to:
  /// **'My Plans'**
  String get planFlowMyPlans;

  /// No description provided for @plansContinueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get plansContinueReading;

  /// No description provided for @plansResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get plansResume;

  /// No description provided for @plansDayCompleteCelebration.
  ///
  /// In en, this message translates to:
  /// **'Reading Plan\nDay {day} Complete!'**
  String plansDayCompleteCelebration(int day);

  /// No description provided for @plansCalendarDayComplete.
  ///
  /// In en, this message translates to:
  /// **'{label}, reading complete'**
  String plansCalendarDayComplete(String label);

  /// No description provided for @plansCalendarDayToday.
  ///
  /// In en, this message translates to:
  /// **'{label}, today'**
  String plansCalendarDayToday(String label);

  /// No description provided for @plansDailyVerses.
  ///
  /// In en, this message translates to:
  /// **'Daily verses'**
  String get plansDailyVerses;

  /// No description provided for @plansToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get plansToday;

  /// No description provided for @plansYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get plansYesterday;

  /// No description provided for @plansDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String plansDaysAgo(int count);

  /// No description provided for @plansHello.
  ///
  /// In en, this message translates to:
  /// **'Hello,'**
  String get plansHello;

  /// No description provided for @plansSlotsFull.
  ///
  /// In en, this message translates to:
  /// **'All {count} plan slots are in use. Pause a plan to free a slot — progress is kept.'**
  String plansSlotsFull(int count);

  /// No description provided for @plansPausedSnack.
  ///
  /// In en, this message translates to:
  /// **'Plan paused — all progress is kept.'**
  String get plansPausedSnack;

  /// No description provided for @plansBrowseToStart.
  ///
  /// In en, this message translates to:
  /// **'Browse Reading to start your first plan.'**
  String get plansBrowseToStart;

  /// No description provided for @plansFriend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get plansFriend;

  /// No description provided for @plansTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plansTitle;

  /// No description provided for @plansTabReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get plansTabReading;

  /// No description provided for @plansTabBooks.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get plansTabBooks;

  /// No description provided for @plansTabMyPlans.
  ///
  /// In en, this message translates to:
  /// **'My Plans ({count})'**
  String plansTabMyPlans(int count);

  /// No description provided for @plansNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get plansNotStarted;

  /// No description provided for @plansPercentDone.
  ///
  /// In en, this message translates to:
  /// **'{percent}% done'**
  String plansPercentDone(int percent);

  /// No description provided for @plansOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get plansOpen;

  /// No description provided for @plansPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get plansPaused;

  /// No description provided for @plansStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get plansStarted;

  /// No description provided for @plansDaysBehind.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day behind} other{{count} days behind}}'**
  String plansDaysBehind(int count);

  /// No description provided for @plansCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'Caught up'**
  String get plansCaughtUp;

  /// No description provided for @plansComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get plansComplete;

  /// No description provided for @plansDayOfTotalLeft.
  ///
  /// In en, this message translates to:
  /// **'Day {current} of {total} · {left} left'**
  String plansDayOfTotalLeft(int current, int total, int left);

  /// No description provided for @plansPauseKeepsProgress.
  ///
  /// In en, this message translates to:
  /// **'Pause (keeps progress)'**
  String get plansPauseKeepsProgress;

  /// No description provided for @plansStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get plansStart;

  /// No description provided for @plansPresetBookTitle.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{{book} in 1 day} other{{book} in {days} days}}'**
  String plansPresetBookTitle(String book, int days);

  /// No description provided for @plansPresetGospelsTitle.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Gospels in 1 day} other{Gospels in {days} days}}'**
  String plansPresetGospelsTitle(int days);

  /// No description provided for @plansPresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day · tap to build} other{{days} days · tap to build}}'**
  String plansPresetSubtitle(int days);

  /// No description provided for @plansYourCustomPlans.
  ///
  /// In en, this message translates to:
  /// **'YOUR CUSTOM PLANS'**
  String get plansYourCustomPlans;

  /// No description provided for @plansDayOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}'**
  String plansDayOfTotal(int day, int total);

  /// No description provided for @plansCustomPlan.
  ///
  /// In en, this message translates to:
  /// **'Custom plan'**
  String get plansCustomPlan;

  /// No description provided for @plansNoActivePlans.
  ///
  /// In en, this message translates to:
  /// **'No active plans'**
  String get plansNoActivePlans;

  /// No description provided for @plansNoActivePlansBody.
  ///
  /// In en, this message translates to:
  /// **'Browse Reading or Books to start your first plan.'**
  String get plansNoActivePlansBody;

  /// No description provided for @plansLetsRead.
  ///
  /// In en, this message translates to:
  /// **'Let\'s read'**
  String get plansLetsRead;

  /// No description provided for @plansVerseOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Verse of the day'**
  String get plansVerseOfTheDay;

  /// No description provided for @plansOpenTodaysReading.
  ///
  /// In en, this message translates to:
  /// **'Open today\'s reading'**
  String get plansOpenTodaysReading;

  /// No description provided for @plansLastDayOfYear.
  ///
  /// In en, this message translates to:
  /// **'Last day of the year'**
  String get plansLastDayOfYear;

  /// No description provided for @plansDaysLeftInYear.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left in the year} other{{count} days left in the year}}'**
  String plansDaysLeftInYear(int count);

  /// No description provided for @plansCustomPlanDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom plan'**
  String get plansCustomPlanDefaultTitle;

  /// No description provided for @plansCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get plansCustom;

  /// No description provided for @plansBookRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String plansBookRange(String start, String end);

  /// No description provided for @plansBuilderTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom plan builder'**
  String get plansBuilderTitle;

  /// No description provided for @plansPlanName.
  ///
  /// In en, this message translates to:
  /// **'Plan name'**
  String get plansPlanName;

  /// No description provided for @plansPlanNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Genesis in 30 days'**
  String get plansPlanNameHint;

  /// No description provided for @plansReadingTracks.
  ///
  /// In en, this message translates to:
  /// **'Reading tracks'**
  String get plansReadingTracks;

  /// No description provided for @plansAddTrack.
  ///
  /// In en, this message translates to:
  /// **'Add track'**
  String get plansAddTrack;

  /// No description provided for @plansTracksOverlap.
  ///
  /// In en, this message translates to:
  /// **'Tracks overlap — shared verses are counted once in the preview below.'**
  String get plansTracksOverlap;

  /// No description provided for @plansDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get plansDuration;

  /// No description provided for @plansDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String plansDays(int count);

  /// No description provided for @plansDaysSuffix.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get plansDaysSuffix;

  /// No description provided for @plansStartRestReminder.
  ///
  /// In en, this message translates to:
  /// **'Start, rest & reminder'**
  String get plansStartRestReminder;

  /// No description provided for @plansStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get plansStartDate;

  /// No description provided for @plansRestDaysNeutral.
  ///
  /// In en, this message translates to:
  /// **'Rest days (neutral)'**
  String get plansRestDaysNeutral;

  /// No description provided for @plansNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get plansNone;

  /// No description provided for @plansDailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get plansDailyReminder;

  /// No description provided for @plansReminderAt.
  ///
  /// In en, this message translates to:
  /// **'At {time}'**
  String plansReminderAt(String time);

  /// No description provided for @plansOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get plansOff;

  /// No description provided for @plansLivePreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get plansLivePreview;

  /// No description provided for @plansPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add at least one track above to preview the word-balanced schedule.'**
  String get plansPreviewEmpty;

  /// No description provided for @plansWordBalanced.
  ///
  /// In en, this message translates to:
  /// **'Word-balanced · pericope-aware'**
  String get plansWordBalanced;

  /// No description provided for @plansPreviewSummary.
  ///
  /// In en, this message translates to:
  /// **'{days} days · {readingDays} reading days'**
  String plansPreviewSummary(int days, int readingDays);

  /// No description provided for @plansClampedNotice.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{The gentlest pace for this selection is 1 day. Title updated to the real day count.} other{The gentlest pace for this selection is {days} days. Title updated to the real day count.}}'**
  String plansClampedNotice(int days);

  /// No description provided for @plansPreviewDay.
  ///
  /// In en, this message translates to:
  /// **'Day {day}: {portions}'**
  String plansPreviewDay(int day, String portions);

  /// No description provided for @plansMoreBalancedDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more balanced day} other{{count} more balanced days}}'**
  String plansMoreBalancedDays(int count);

  /// No description provided for @plansSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get plansSaving;

  /// No description provided for @plansGenerateAndSave.
  ///
  /// In en, this message translates to:
  /// **'Generate & save plan →'**
  String get plansGenerateAndSave;

  /// No description provided for @plansNameAndTrackHint.
  ///
  /// In en, this message translates to:
  /// **'Name the plan and add at least one track to continue.'**
  String get plansNameAndTrackHint;

  /// No description provided for @plansStartEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Start…'**
  String get plansStartEllipsis;

  /// No description provided for @plansEndEllipsis.
  ///
  /// In en, this message translates to:
  /// **'End…'**
  String get plansEndEllipsis;

  /// No description provided for @plansStartLabel.
  ///
  /// In en, this message translates to:
  /// **'START'**
  String get plansStartLabel;

  /// No description provided for @plansEndLabel.
  ///
  /// In en, this message translates to:
  /// **'END'**
  String get plansEndLabel;

  /// No description provided for @plansRemoveTrack.
  ///
  /// In en, this message translates to:
  /// **'Remove track'**
  String get plansRemoveTrack;

  /// No description provided for @plansRestChip.
  ///
  /// In en, this message translates to:
  /// **'Rest {days}'**
  String plansRestChip(String days);

  /// No description provided for @plansRebasedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Schedule shifted by 1 reading day. Completed days untouched.} other{Schedule shifted by {count} reading days. Completed days untouched.}}'**
  String plansRebasedSnack(int count);

  /// No description provided for @plansPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get plansPlan;

  /// No description provided for @plansNoReadingsYet.
  ///
  /// In en, this message translates to:
  /// **'This plan has no readings yet.'**
  String get plansNoReadingsYet;

  /// No description provided for @plansReadingDaysWeeks.
  ///
  /// In en, this message translates to:
  /// **'{days} reading days · ~{weeks} weeks'**
  String plansReadingDaysWeeks(int days, int weeks);

  /// No description provided for @plansBeginPlan.
  ///
  /// In en, this message translates to:
  /// **'Begin plan'**
  String get plansBeginPlan;

  /// No description provided for @plansStartDayOne.
  ///
  /// In en, this message translates to:
  /// **'Start day 1 →'**
  String get plansStartDayOne;

  /// No description provided for @plansStartDateNote.
  ///
  /// In en, this message translates to:
  /// **'Your plan begins on the date you choose.'**
  String get plansStartDateNote;

  /// No description provided for @plansScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'SCHEDULE'**
  String get plansScheduleLabel;

  /// No description provided for @plansNoReadings.
  ///
  /// In en, this message translates to:
  /// **'No readings'**
  String get plansNoReadings;

  /// No description provided for @plansPercentComplete.
  ///
  /// In en, this message translates to:
  /// **'{percent}% complete'**
  String plansPercentComplete(int percent);

  /// No description provided for @plansFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get plansFlexible;

  /// No description provided for @plansScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get plansScheduled;

  /// No description provided for @plansBehindChip.
  ///
  /// In en, this message translates to:
  /// **'{count} behind'**
  String plansBehindChip(int count);

  /// No description provided for @plansOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get plansOnTrack;

  /// No description provided for @plansFlexibleHelp.
  ///
  /// In en, this message translates to:
  /// **'Flexible: read the oldest unread day first. Missed days don\'t add up.'**
  String get plansFlexibleHelp;

  /// No description provided for @plansScheduledHelp.
  ///
  /// In en, this message translates to:
  /// **'Scheduled: each date has its reading day. Missed days count as behind — catch up below.'**
  String get plansScheduledHelp;

  /// No description provided for @plansCatchUp.
  ///
  /// In en, this message translates to:
  /// **'Catch up'**
  String get plansCatchUp;

  /// No description provided for @plansBehindBy.
  ///
  /// In en, this message translates to:
  /// **'Behind by {count} — oldest unread is Day {day}.'**
  String plansBehindBy(int count, int day);

  /// No description provided for @plansCatchUpHelp.
  ///
  /// In en, this message translates to:
  /// **'Marking days done records progress. Shifting moves the rest of the schedule forward instead.'**
  String get plansCatchUpHelp;

  /// No description provided for @plansGoToOldest.
  ///
  /// In en, this message translates to:
  /// **'Go to oldest'**
  String get plansGoToOldest;

  /// No description provided for @plansMarkOldestDone.
  ///
  /// In en, this message translates to:
  /// **'Mark oldest done'**
  String get plansMarkOldestDone;

  /// No description provided for @plansAllPreviousDone.
  ///
  /// In en, this message translates to:
  /// **'Everything before today is already done.'**
  String get plansAllPreviousDone;

  /// No description provided for @plansPreviousMarked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 previous day marked as read.} other{{count} previous days marked as read.}}'**
  String plansPreviousMarked(int count);

  /// No description provided for @plansMarkAllPrevious.
  ///
  /// In en, this message translates to:
  /// **'Mark all previous done'**
  String get plansMarkAllPrevious;

  /// No description provided for @plansRebaseDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Shift +1 day} other{Shift +{count} days}}'**
  String plansRebaseDays(int count);

  /// No description provided for @plansReadingsHeader.
  ///
  /// In en, this message translates to:
  /// **'READINGS · {count} DAYS'**
  String plansReadingsHeader(int count);

  /// No description provided for @plansJourneyMap.
  ///
  /// In en, this message translates to:
  /// **'Journey map view'**
  String get plansJourneyMap;

  /// No description provided for @plansJumpToToday.
  ///
  /// In en, this message translates to:
  /// **'Jump to today'**
  String get plansJumpToToday;

  /// No description provided for @plansDayN.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String plansDayN(int day);

  /// No description provided for @plansLegendDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get plansLegendDone;

  /// No description provided for @plansLegendToday.
  ///
  /// In en, this message translates to:
  /// **'Today = ring'**
  String get plansLegendToday;

  /// No description provided for @plansLegendMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get plansLegendMissed;

  /// No description provided for @plansReminderAtTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder · {time}'**
  String plansReminderAtTime(String time);

  /// No description provided for @plansReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Reminder off'**
  String get plansReminderOff;

  /// No description provided for @plansReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Per-plan notification — skips rest days automatically.'**
  String get plansReminderHelp;

  /// No description provided for @plansRestDays.
  ///
  /// In en, this message translates to:
  /// **'Rest days'**
  String get plansRestDays;

  /// No description provided for @plansNoRestDays.
  ///
  /// In en, this message translates to:
  /// **'No rest days'**
  String get plansNoRestDays;

  /// No description provided for @plansSettings.
  ///
  /// In en, this message translates to:
  /// **'Plan settings'**
  String get plansSettings;

  /// No description provided for @plansAboutEllipsis.
  ///
  /// In en, this message translates to:
  /// **'About this plan…'**
  String get plansAboutEllipsis;

  /// No description provided for @plansAbout.
  ///
  /// In en, this message translates to:
  /// **'About this plan'**
  String get plansAbout;

  /// No description provided for @plansChangeStartDate.
  ///
  /// In en, this message translates to:
  /// **'Change start date…'**
  String get plansChangeStartDate;

  /// No description provided for @plansRestDaysValue.
  ///
  /// In en, this message translates to:
  /// **'Rest days: {days}'**
  String plansRestDaysValue(String days);

  /// No description provided for @plansRestDaysHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose any weekdays'**
  String get plansRestDaysHelp;

  /// No description provided for @plansRestartFromDayOne.
  ///
  /// In en, this message translates to:
  /// **'Restart from day 1…'**
  String get plansRestartFromDayOne;

  /// No description provided for @plansRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart plan?'**
  String get plansRestartTitle;

  /// No description provided for @plansRestartBody.
  ///
  /// In en, this message translates to:
  /// **'Completed days will be cleared.'**
  String get plansRestartBody;

  /// No description provided for @plansRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get plansRestart;

  /// No description provided for @plansMarkUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark unread'**
  String get plansMarkUnread;

  /// No description provided for @plansMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark read'**
  String get plansMarkRead;

  /// No description provided for @plansRestAndReflect.
  ///
  /// In en, this message translates to:
  /// **'Rest & reflect'**
  String get plansRestAndReflect;

  /// No description provided for @plansRestDayBody.
  ///
  /// In en, this message translates to:
  /// **'A day of rest — no reading assigned today.'**
  String get plansRestDayBody;

  /// No description provided for @plansDayDetailHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a passage to open it. Check each one off as you read.'**
  String get plansDayDetailHelp;

  /// No description provided for @plansMilestone.
  ///
  /// In en, this message translates to:
  /// **'{count} readings completed — keep going!'**
  String plansMilestone(int count);

  /// No description provided for @plansCompletedTapToUndo.
  ///
  /// In en, this message translates to:
  /// **'Completed — tap to undo'**
  String get plansCompletedTapToUndo;

  /// No description provided for @plansMarkDayRead.
  ///
  /// In en, this message translates to:
  /// **'Mark Day {day} as Read ✓ ({checked}/{total} passages)'**
  String plansMarkDayRead(int day, int checked, int total);

  /// No description provided for @todayGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get todayGoodMorning;

  /// No description provided for @todayGoodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get todayGoodAfternoon;

  /// No description provided for @todayGoodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get todayGoodEvening;

  /// No description provided for @todayGoodNight.
  ///
  /// In en, this message translates to:
  /// **'Good night'**
  String get todayGoodNight;

  /// No description provided for @todaySectionResume.
  ///
  /// In en, this message translates to:
  /// **'RESUME'**
  String get todaySectionResume;

  /// No description provided for @todaySectionStreak.
  ///
  /// In en, this message translates to:
  /// **'READING STREAK'**
  String get todaySectionStreak;

  /// No description provided for @todaySectionLatestNote.
  ///
  /// In en, this message translates to:
  /// **'LATEST NOTE'**
  String get todaySectionLatestNote;

  /// No description provided for @todaySectionQuickActions.
  ///
  /// In en, this message translates to:
  /// **'QUICK ACTIONS'**
  String get todaySectionQuickActions;

  /// No description provided for @todaySectionReminders.
  ///
  /// In en, this message translates to:
  /// **'DAILY REMINDERS'**
  String get todaySectionReminders;

  /// No description provided for @todayTagline.
  ///
  /// In en, this message translates to:
  /// **'Your daily moment of peace.'**
  String get todayTagline;

  /// No description provided for @todayNoNotesYet.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get todayNoNotesYet;

  /// No description provided for @todayWriteFirstNote.
  ///
  /// In en, this message translates to:
  /// **'Write your first note to see it here.'**
  String get todayWriteFirstNote;

  /// No description provided for @todayViewAllNotes.
  ///
  /// In en, this message translates to:
  /// **'View all notes'**
  String get todayViewAllNotes;

  /// No description provided for @todayStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day streak} other{{count} day streak}}'**
  String todayStreakDays(int count);

  /// No description provided for @todayDaysRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day of the year remaining.} other{{count} days of the year remaining.}}'**
  String todayDaysRemaining(int count);

  /// No description provided for @todayActionRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get todayActionRead;

  /// No description provided for @todayActionSurprise.
  ///
  /// In en, this message translates to:
  /// **'Surprise Me'**
  String get todayActionSurprise;

  /// No description provided for @todayActionReadingPlan.
  ///
  /// In en, this message translates to:
  /// **'Reading plan'**
  String get todayActionReadingPlan;

  /// No description provided for @todayActionYourSpace.
  ///
  /// In en, this message translates to:
  /// **'Your Space'**
  String get todayActionYourSpace;

  /// No description provided for @todayVotdArchive.
  ///
  /// In en, this message translates to:
  /// **'Verse of the day archive'**
  String get todayVotdArchive;

  /// No description provided for @todayVotdArchiveBody.
  ///
  /// In en, this message translates to:
  /// **'Catch up on verses from days you missed.'**
  String get todayVotdArchiveBody;

  /// No description provided for @todayVotdArchiveExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore your past daily verses'**
  String get todayVotdArchiveExplore;

  /// No description provided for @plansSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search plans'**
  String get plansSearchHint;

  /// No description provided for @plansFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get plansFilterAll;

  /// No description provided for @plansFilterShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get plansFilterShort;

  /// No description provided for @plansFilterYear.
  ///
  /// In en, this message translates to:
  /// **'One year'**
  String get plansFilterYear;

  /// No description provided for @plansNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No plans match your search.'**
  String get plansNoMatches;

  /// No description provided for @plansEndsOn.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String plansEndsOn(String date);

  /// No description provided for @plansReadOn.
  ///
  /// In en, this message translates to:
  /// **'Read {date}'**
  String plansReadOn(String date);

  /// No description provided for @plansShiftScheduleToToday.
  ///
  /// In en, this message translates to:
  /// **'Shift schedule to today'**
  String get plansShiftScheduleToToday;

  /// No description provided for @plansChangePlanLength.
  ///
  /// In en, this message translates to:
  /// **'Change plan length…'**
  String get plansChangePlanLength;

  /// No description provided for @plansChangePlanLengthTitle.
  ///
  /// In en, this message translates to:
  /// **'Change plan length'**
  String get plansChangePlanLengthTitle;

  /// No description provided for @plansChangePlanLengthHelp.
  ///
  /// In en, this message translates to:
  /// **'Re-balance remaining passages across a new day count. Completed readings stay intact.'**
  String get plansChangePlanLengthHelp;

  /// No description provided for @plansPlanLengthUpdated.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Plan adjusted to 1 day — progress preserved.} other{Plan adjusted to {days} days — progress preserved.}}'**
  String plansPlanLengthUpdated(int days);

  /// No description provided for @plansPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get plansPreviousWeek;

  /// No description provided for @plansNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get plansNextWeek;

  /// No description provided for @plansEstMinutes.
  ///
  /// In en, this message translates to:
  /// **'~{minutes} min'**
  String plansEstMinutes(int minutes);

  /// No description provided for @plansListenToday.
  ///
  /// In en, this message translates to:
  /// **'Listen to today\'s reading'**
  String get plansListenToday;

  /// No description provided for @plansCreateCustom.
  ///
  /// In en, this message translates to:
  /// **'Create custom plan'**
  String get plansCreateCustom;

  /// No description provided for @plansMakePrimary.
  ///
  /// In en, this message translates to:
  /// **'Make primary'**
  String get plansMakePrimary;

  /// No description provided for @plansFilterWholeBible.
  ///
  /// In en, this message translates to:
  /// **'Whole Bible'**
  String get plansFilterWholeBible;

  /// No description provided for @plansFilterGospelsNt.
  ///
  /// In en, this message translates to:
  /// **'Gospels & NT'**
  String get plansFilterGospelsNt;

  /// No description provided for @plansFilterWisdom.
  ///
  /// In en, this message translates to:
  /// **'Wisdom'**
  String get plansFilterWisdom;

  /// No description provided for @plansFilterTopical.
  ///
  /// In en, this message translates to:
  /// **'Topical'**
  String get plansFilterTopical;

  /// No description provided for @plansScopeWholeBible.
  ///
  /// In en, this message translates to:
  /// **'Whole Bible'**
  String get plansScopeWholeBible;

  /// No description provided for @plansScopeNewTestament.
  ///
  /// In en, this message translates to:
  /// **'New Testament'**
  String get plansScopeNewTestament;

  /// No description provided for @plansScopeGospels.
  ///
  /// In en, this message translates to:
  /// **'Gospels'**
  String get plansScopeGospels;

  /// No description provided for @plansScopePsalmsProverbs.
  ///
  /// In en, this message translates to:
  /// **'Psalms & Proverbs'**
  String get plansScopePsalmsProverbs;

  /// No description provided for @plansRestFiveDayWeek.
  ///
  /// In en, this message translates to:
  /// **'Sat & Sun (5/wk)'**
  String get plansRestFiveDayWeek;

  /// No description provided for @presentOpen.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get presentOpen;

  /// No description provided for @presentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This passage is not available offline.'**
  String get presentUnavailable;

  /// No description provided for @presentKeysHint.
  ///
  /// In en, this message translates to:
  /// **'← → verse    B black    R reference    F full screen    + − size    esc back'**
  String get presentKeysHint;

  /// No description provided for @readActionBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get readActionBookmark;

  /// No description provided for @readActionNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get readActionNote;

  /// No description provided for @readActionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get readActionNotes;

  /// No description provided for @readActionEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get readActionEditNote;

  /// No description provided for @readActionCommentary.
  ///
  /// In en, this message translates to:
  /// **'Commentary'**
  String get readActionCommentary;

  /// No description provided for @readActionRelated.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get readActionRelated;

  /// No description provided for @readActionHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get readActionHighlight;

  /// No description provided for @readActionStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get readActionStudy;

  /// No description provided for @readActionSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get readActionSaved;

  /// No description provided for @readActionSelectText.
  ///
  /// In en, this message translates to:
  /// **'Select text'**
  String get readActionSelectText;

  /// No description provided for @readVerseActions.
  ///
  /// In en, this message translates to:
  /// **'Verse actions'**
  String get readVerseActions;

  /// No description provided for @readVersesSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse selected} other{{count} verses selected}} · {where}'**
  String readVersesSelected(int count, String where);

  /// No description provided for @readCommentaryHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the bulb icon next to a verse for commentary'**
  String get readCommentaryHint;

  /// No description provided for @readPassageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Passage not found.'**
  String get readPassageNotFound;

  /// No description provided for @readChapterCommentary.
  ///
  /// In en, this message translates to:
  /// **'Read commentary on this chapter'**
  String get readChapterCommentary;

  /// Closes a chapter in the reader. {reference} is an already localized book name and chapter, e.g. "Genèse 1".
  ///
  /// In en, this message translates to:
  /// **'· End of {reference} ·'**
  String readEndOfChapter(String reference);

  /// No description provided for @readPreviousChapter.
  ///
  /// In en, this message translates to:
  /// **'‹ Previous'**
  String get readPreviousChapter;

  /// No description provided for @readNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next ›'**
  String get readNextChapter;

  /// No description provided for @readPlanDay.
  ///
  /// In en, this message translates to:
  /// **'Reading Plan · Day {day}'**
  String readPlanDay(int day);

  /// No description provided for @readPlanCompleted.
  ///
  /// In en, this message translates to:
  /// **'Plan completed! Congratulations! 🎉'**
  String get readPlanCompleted;

  /// No description provided for @readMarkDoneContinue.
  ///
  /// In en, this message translates to:
  /// **'Mark {book} {chapter} done & continue'**
  String readMarkDoneContinue(String book, int chapter);

  /// No description provided for @readNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get readNone;

  /// No description provided for @readBookFallback.
  ///
  /// In en, this message translates to:
  /// **'Book {number}'**
  String readBookFallback(int number);

  /// No description provided for @readRelatedVerses.
  ///
  /// In en, this message translates to:
  /// **'Related verses'**
  String get readRelatedVerses;

  /// No description provided for @readNoCrossRefs.
  ///
  /// In en, this message translates to:
  /// **'No cross-references found for this verse.'**
  String get readNoCrossRefs;

  /// No description provided for @readVerseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Verse not available'**
  String get readVerseUnavailable;

  /// No description provided for @readLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get readLoading;

  /// No description provided for @readVerseNotFound.
  ///
  /// In en, this message translates to:
  /// **'Verse not found.'**
  String get readVerseNotFound;

  /// No description provided for @readBookOrChapterNotFound.
  ///
  /// In en, this message translates to:
  /// **'Book or chapter not found.'**
  String get readBookOrChapterNotFound;

  /// No description provided for @readOpenInRead.
  ///
  /// In en, this message translates to:
  /// **'Open in Read'**
  String get readOpenInRead;

  /// No description provided for @readBookNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not find the referenced book.'**
  String get readBookNotFound;

  /// No description provided for @readTestament.
  ///
  /// In en, this message translates to:
  /// **'Testament'**
  String get readTestament;

  /// No description provided for @readBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get readBook;

  /// No description provided for @readChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get readChapter;

  /// No description provided for @readVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get readVerse;

  /// No description provided for @readSelectBook.
  ///
  /// In en, this message translates to:
  /// **'Select book'**
  String get readSelectBook;

  /// No description provided for @readOtShort.
  ///
  /// In en, this message translates to:
  /// **'OT'**
  String get readOtShort;

  /// No description provided for @readNtShort.
  ///
  /// In en, this message translates to:
  /// **'NT'**
  String get readNtShort;

  /// No description provided for @readOldTestament.
  ///
  /// In en, this message translates to:
  /// **'Old Testament'**
  String get readOldTestament;

  /// No description provided for @readNewTestament.
  ///
  /// In en, this message translates to:
  /// **'New Testament'**
  String get readNewTestament;

  /// No description provided for @readOldTestamentTwoLine.
  ///
  /// In en, this message translates to:
  /// **'Old\nTestament'**
  String get readOldTestamentTwoLine;

  /// No description provided for @readNewTestamentTwoLine.
  ///
  /// In en, this message translates to:
  /// **'New\nTestament'**
  String get readNewTestamentTwoLine;

  /// No description provided for @readStoriesSections.
  ///
  /// In en, this message translates to:
  /// **'Stories & sections'**
  String get readStoriesSections;

  /// No description provided for @readAllVerses.
  ///
  /// In en, this message translates to:
  /// **'All verses'**
  String get readAllVerses;

  /// No description provided for @readTranslationTitle.
  ///
  /// In en, this message translates to:
  /// **'Bible translation'**
  String get readTranslationTitle;

  /// No description provided for @readLayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading layout'**
  String get readLayoutTitle;

  /// No description provided for @readLayoutSingle.
  ///
  /// In en, this message translates to:
  /// **'Single'**
  String get readLayoutSingle;

  /// No description provided for @readLayoutBilingual.
  ///
  /// In en, this message translates to:
  /// **'Bilingual'**
  String get readLayoutBilingual;

  /// No description provided for @readLayoutParallel.
  ///
  /// In en, this message translates to:
  /// **'Parallel'**
  String get readLayoutParallel;

  /// No description provided for @readLayoutChips.
  ///
  /// In en, this message translates to:
  /// **'Chips'**
  String get readLayoutChips;

  /// No description provided for @readLayoutSingleDesc.
  ///
  /// In en, this message translates to:
  /// **'One translation'**
  String get readLayoutSingleDesc;

  /// No description provided for @readLayoutBilingualDesc.
  ///
  /// In en, this message translates to:
  /// **'Two translations stacked per verse'**
  String get readLayoutBilingualDesc;

  /// No description provided for @readLayoutParallelDesc.
  ///
  /// In en, this message translates to:
  /// **'Two translations in side-by-side columns'**
  String get readLayoutParallelDesc;

  /// No description provided for @readLayoutChipsDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap a verse to switch its translation'**
  String get readLayoutChipsDesc;

  /// No description provided for @readPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get readPrimary;

  /// No description provided for @readSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get readSecondary;

  /// No description provided for @readTranslationDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted.'**
  String readTranslationDeleted(String name);

  /// No description provided for @readDeleteTranslation.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String readDeleteTranslation(String name);

  /// No description provided for @readKjvAlwaysAvailable.
  ///
  /// In en, this message translates to:
  /// **'Always available · app backbone'**
  String get readKjvAlwaysAvailable;

  /// No description provided for @readCannotDeleteBackbone.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete — app backbone'**
  String get readCannotDeleteBackbone;

  /// No description provided for @readAvailableToAdd.
  ///
  /// In en, this message translates to:
  /// **'AVAILABLE TO ADD'**
  String get readAvailableToAdd;

  /// No description provided for @readNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection — try again when online.'**
  String get readNoInternet;

  /// No description provided for @readRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed'**
  String get readRestoreFailed;

  /// No description provided for @readDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get readDownloadFailed;

  /// No description provided for @readRestoreOffline.
  ///
  /// In en, this message translates to:
  /// **'restore offline'**
  String get readRestoreOffline;

  /// No description provided for @homeVerseOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'VERSE OF THE DAY'**
  String get homeVerseOfTheDay;

  /// No description provided for @homeDevotional.
  ///
  /// In en, this message translates to:
  /// **'DEVOTIONAL'**
  String get homeDevotional;

  /// No description provided for @homeCommentary.
  ///
  /// In en, this message translates to:
  /// **'COMMENTARY'**
  String get homeCommentary;

  /// No description provided for @homeGoDeeper.
  ///
  /// In en, this message translates to:
  /// **'Go deeper'**
  String get homeGoDeeper;

  /// No description provided for @homeReadFullDefinition.
  ///
  /// In en, this message translates to:
  /// **'Read full definition'**
  String get homeReadFullDefinition;

  /// No description provided for @homeWordOfTheDayHeading.
  ///
  /// In en, this message translates to:
  /// **'WORD OF THE DAY'**
  String get homeWordOfTheDayHeading;

  /// No description provided for @homeWordOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Word of the day'**
  String get homeWordOfTheDay;

  /// No description provided for @homeWotdEmpty.
  ///
  /// In en, this message translates to:
  /// **'No word picked for today yet — try again later.'**
  String get homeWotdEmpty;

  /// No description provided for @homeStoryOfTheDayHeading.
  ///
  /// In en, this message translates to:
  /// **'STORY OF THE DAY'**
  String get homeStoryOfTheDayHeading;

  /// No description provided for @homeStoryOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Story of the day'**
  String get homeStoryOfTheDay;

  /// No description provided for @homeReadStory.
  ///
  /// In en, this message translates to:
  /// **'Read story'**
  String get homeReadStory;

  /// No description provided for @homeStoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No story available for today.'**
  String get homeStoryEmpty;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get navRead;

  /// No description provided for @navStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get navStudy;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navExitTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit The Blessed Bible?'**
  String get navExitTitle;

  /// No description provided for @navExitMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to exit the app?'**
  String get navExitMessage;

  /// No description provided for @navExit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get navExit;

  /// No description provided for @navCastLotsError.
  ///
  /// In en, this message translates to:
  /// **'Could not cast lots — please try again.'**
  String get navCastLotsError;

  /// No description provided for @navCastingLots.
  ///
  /// In en, this message translates to:
  /// **'Casting lots...'**
  String get navCastingLots;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search verses, commentary…'**
  String get searchHint;

  /// No description provided for @searchAllBooks.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get searchAllBooks;

  /// No description provided for @searchFilterMyNotes.
  ///
  /// In en, this message translates to:
  /// **'My notes'**
  String get searchFilterMyNotes;

  /// No description provided for @searchEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Search the Bible, commentary\nand your notes'**
  String get searchEmptyPrompt;

  /// No description provided for @searchRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'RECENT SEARCHES'**
  String get searchRecentSearches;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'CLEAR'**
  String get searchClear;

  /// No description provided for @searchRecentPlaces.
  ///
  /// In en, this message translates to:
  /// **'RECENT PLACES'**
  String get searchRecentPlaces;

  /// No description provided for @searchMostRead.
  ///
  /// In en, this message translates to:
  /// **'MOST READ'**
  String get searchMostRead;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get searchNoResults;

  /// No description provided for @searchTopResults.
  ///
  /// In en, this message translates to:
  /// **'Showing top 100 results'**
  String get searchTopResults;

  /// No description provided for @searchResultsFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result found} other{{count} results found}}'**
  String searchResultsFound(int count);

  /// No description provided for @searchSectionDictionary.
  ///
  /// In en, this message translates to:
  /// **'DICTIONARY ({count})'**
  String searchSectionDictionary(int count);

  /// No description provided for @searchSectionStories.
  ///
  /// In en, this message translates to:
  /// **'STORIES ({count})'**
  String searchSectionStories(int count);

  /// No description provided for @searchSectionJumpTo.
  ///
  /// In en, this message translates to:
  /// **'JUMP TO ({count})'**
  String searchSectionJumpTo(int count);

  /// No description provided for @searchSectionVerses.
  ///
  /// In en, this message translates to:
  /// **'VERSES ({count})'**
  String searchSectionVerses(int count);

  /// No description provided for @searchSectionCommentary.
  ///
  /// In en, this message translates to:
  /// **'COMMENTARY ({count})'**
  String searchSectionCommentary(int count);

  /// No description provided for @searchSectionMyNotes.
  ///
  /// In en, this message translates to:
  /// **'MY NOTES ({count})'**
  String searchSectionMyNotes(int count);

  /// No description provided for @searchCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get searchCopied;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsTabGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsTabGeneral;

  /// No description provided for @settingsTabNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get settingsTabNavigation;

  /// No description provided for @settingsTabReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsTabReminders;

  /// No description provided for @settingsTabInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get settingsTabInfo;

  /// No description provided for @settingsWidgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets'**
  String get settingsWidgetsTitle;

  /// No description provided for @settingsWidgetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customize gradients, transparency, and live preview'**
  String get settingsWidgetsSubtitle;

  /// No description provided for @settingsStartPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Default start page'**
  String get settingsStartPageTitle;

  /// No description provided for @settingsStartPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose which page the app opens to on launch'**
  String get settingsStartPageSubtitle;

  /// No description provided for @settingsPageHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get settingsPageHome;

  /// No description provided for @settingsPageRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get settingsPageRead;

  /// No description provided for @settingsPageStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get settingsPageStudy;

  /// No description provided for @settingsPageSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get settingsPageSearch;

  /// No description provided for @settingsImmersiveReading.
  ///
  /// In en, this message translates to:
  /// **'Immersive reading'**
  String get settingsImmersiveReading;

  /// No description provided for @settingsImmersiveOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Anchored (off)'**
  String get settingsImmersiveOffTitle;

  /// No description provided for @settingsImmersiveOffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Navigation remains visible at all times'**
  String get settingsImmersiveOffSubtitle;

  /// No description provided for @settingsImmersivePartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Guided (partial)'**
  String get settingsImmersivePartialTitle;

  /// No description provided for @settingsImmersivePartialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-hides main navigation, but leaves the book & chapter pill'**
  String get settingsImmersivePartialSubtitle;

  /// No description provided for @settingsImmersiveFullTitle.
  ///
  /// In en, this message translates to:
  /// **'Deep Waters (Full)'**
  String get settingsImmersiveFullTitle;

  /// No description provided for @settingsImmersiveFullSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Total immersion. All menus hide when scrolling'**
  String get settingsImmersiveFullSubtitle;

  /// No description provided for @settingsShowStrongs.
  ///
  /// In en, this message translates to:
  /// **'Show Strong\'s numbers'**
  String get settingsShowStrongs;

  /// No description provided for @settingsShowStrongsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Displays original Hebrew/Greek identifiers alongside KJV text for deep word study'**
  String get settingsShowStrongsSubtitle;

  /// No description provided for @settingsStrongsGetIt.
  ///
  /// In en, this message translates to:
  /// **'Get it'**
  String get settingsStrongsGetIt;

  /// No description provided for @settingsStrongsMarkerAsterisk.
  ///
  /// In en, this message translates to:
  /// **'Asterisk (*)'**
  String get settingsStrongsMarkerAsterisk;

  /// No description provided for @settingsStrongsMarkerChain.
  ///
  /// In en, this message translates to:
  /// **'Chain (🔗)'**
  String get settingsStrongsMarkerChain;

  /// No description provided for @settingsStrongsMarkerNumber.
  ///
  /// In en, this message translates to:
  /// **'Number (H1234)'**
  String get settingsStrongsMarkerNumber;

  /// No description provided for @settingsReadingSpeed.
  ///
  /// In en, this message translates to:
  /// **'Reading speed'**
  String get settingsReadingSpeed;

  /// No description provided for @settingsReadingSpeedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pace estimates for plans (words per minute)'**
  String get settingsReadingSpeedSubtitle;

  /// No description provided for @settingsSpeedRelaxed.
  ///
  /// In en, this message translates to:
  /// **'Relaxed'**
  String get settingsSpeedRelaxed;

  /// No description provided for @settingsSpeedStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get settingsSpeedStandard;

  /// No description provided for @settingsSpeedBrisk.
  ///
  /// In en, this message translates to:
  /// **'Brisk'**
  String get settingsSpeedBrisk;

  /// No description provided for @settingsDictUnderlines.
  ///
  /// In en, this message translates to:
  /// **'Dictionary underlines'**
  String get settingsDictUnderlines;

  /// No description provided for @settingsDictUnderlinesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Dotted underlines on biblical terms and archaic words'**
  String get settingsDictUnderlinesSubtitle;

  /// No description provided for @settingsUnderlineScope.
  ///
  /// In en, this message translates to:
  /// **'Underline scope'**
  String get settingsUnderlineScope;

  /// No description provided for @settingsScopeNamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Names & terms only'**
  String get settingsScopeNamesTitle;

  /// No description provided for @settingsScopeNamesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Proper nouns and specific biblical concepts'**
  String get settingsScopeNamesSubtitle;

  /// No description provided for @settingsScopeTrickyTitle.
  ///
  /// In en, this message translates to:
  /// **'Names + tricky words (recommended)'**
  String get settingsScopeTrickyTitle;

  /// No description provided for @settingsScopeTrickySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Includes archaic words with changed meanings (e.g., let, prevent)'**
  String get settingsScopeTrickySubtitle;

  /// No description provided for @settingsScopeEverythingTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get settingsScopeEverythingTitle;

  /// No description provided for @settingsScopeEverythingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Highlights all archaic grammar (e.g., thee, thou, hath, unto)'**
  String get settingsScopeEverythingSubtitle;

  /// No description provided for @settingsScopeDifficultTitle.
  ///
  /// In en, this message translates to:
  /// **'Difficult words only'**
  String get settingsScopeDifficultTitle;

  /// No description provided for @settingsScopeDifficultSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Archaic, misleading and contested words — easy words like god and son stay unmarked'**
  String get settingsScopeDifficultSubtitle;

  /// No description provided for @settingsScopeDifficultNamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Difficult + names'**
  String get settingsScopeDifficultNamesTitle;

  /// No description provided for @settingsScopeDifficultNamesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adds people and places (e.g., David, Jerusalem) to difficult words'**
  String get settingsScopeDifficultNamesSubtitle;

  /// No description provided for @settingsOtherEnglishVersions.
  ///
  /// In en, this message translates to:
  /// **'Other English versions'**
  String get settingsOtherEnglishVersions;

  /// No description provided for @settingsContestedOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Contested words only'**
  String get settingsContestedOnlyTitle;

  /// No description provided for @settingsContestedOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'BBE, WEB and other English versions mark disputed words (e.g., hell, baptism)'**
  String get settingsContestedOnlySubtitle;

  /// No description provided for @settingsFollowScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Follow underline scope'**
  String get settingsFollowScopeTitle;

  /// No description provided for @settingsFollowScopeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Same marking as KJV in every English version'**
  String get settingsFollowScopeSubtitle;

  /// No description provided for @settingsNoUnderlinesTitle.
  ///
  /// In en, this message translates to:
  /// **'No underlines'**
  String get settingsNoUnderlinesTitle;

  /// No description provided for @settingsNoUnderlinesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Other English versions show no dictionary marks'**
  String get settingsNoUnderlinesSubtitle;

  /// No description provided for @settingsPopupStyle.
  ///
  /// In en, this message translates to:
  /// **'Popup style'**
  String get settingsPopupStyle;

  /// No description provided for @settingsPopupStyleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How dictionary definitions and Strong\'s numbers are displayed'**
  String get settingsPopupStyleSubtitle;

  /// No description provided for @settingsPopupFloating.
  ///
  /// In en, this message translates to:
  /// **'Floating'**
  String get settingsPopupFloating;

  /// No description provided for @settingsPopupBottomSheet.
  ///
  /// In en, this message translates to:
  /// **'Bottom sheet'**
  String get settingsPopupBottomSheet;

  /// No description provided for @settingsSavedInMyLanguage.
  ///
  /// In en, this message translates to:
  /// **'Show saved items in my language'**
  String get settingsSavedInMyLanguage;

  /// No description provided for @settingsSavedInMyLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display Bookmarks, Highlights, and Commentary verses in your active primary translation'**
  String get settingsSavedInMyLanguageSubtitle;

  /// No description provided for @settingsTranslationChips.
  ///
  /// In en, this message translates to:
  /// **'Show translation options on saved items'**
  String get settingsTranslationChips;

  /// No description provided for @settingsTranslationChipsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adds a compact translation chip row to view saved verses in other translations'**
  String get settingsTranslationChipsSubtitle;

  /// No description provided for @settingsVerseActionStyle.
  ///
  /// In en, this message translates to:
  /// **'Verse action style'**
  String get settingsVerseActionStyle;

  /// No description provided for @settingsVerseActionStyleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sheet (compact) or Classic (tall dock) when verses are selected; Radial moves the long-press menu to a circular ring'**
  String get settingsVerseActionStyleSubtitle;

  /// No description provided for @settingsCommentaryStyle.
  ///
  /// In en, this message translates to:
  /// **'Commentary look'**
  String get settingsCommentaryStyle;

  /// No description provided for @settingsCommentaryStyleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How commentary pages are laid out. Classic keeps the previous design.'**
  String get settingsCommentaryStyleSubtitle;

  /// No description provided for @settingsCommentaryRefined.
  ///
  /// In en, this message translates to:
  /// **'Refined'**
  String get settingsCommentaryRefined;

  /// No description provided for @settingsCommentaryClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get settingsCommentaryClassic;

  /// No description provided for @settingsActionSheet.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get settingsActionSheet;

  /// No description provided for @settingsActionClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get settingsActionClassic;

  /// No description provided for @settingsActionMinimal.
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get settingsActionMinimal;

  /// No description provided for @settingsActionRaindrop.
  ///
  /// In en, this message translates to:
  /// **'Raindrop'**
  String get settingsActionRaindrop;

  /// No description provided for @settingsActionRadial.
  ///
  /// In en, this message translates to:
  /// **'Radial'**
  String get settingsActionRadial;

  /// No description provided for @settingsHomePlayer.
  ///
  /// In en, this message translates to:
  /// **'Home player'**
  String get settingsHomePlayer;

  /// No description provided for @settingsHomePlayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Size of the Continue listening card on Home'**
  String get settingsHomePlayerSubtitle;

  /// No description provided for @settingsHomePlayerSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get settingsHomePlayerSmall;

  /// No description provided for @settingsHomePlayerMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get settingsHomePlayerMedium;

  /// No description provided for @settingsHomePlayerLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get settingsHomePlayerLarge;

  /// No description provided for @settingsKeepAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep screen awake'**
  String get settingsKeepAwake;

  /// No description provided for @settingsKeepAwakeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prevent device from sleeping while reading'**
  String get settingsKeepAwakeSubtitle;

  /// No description provided for @settingsOrientationTitle.
  ///
  /// In en, this message translates to:
  /// **'Screen rotation'**
  String get settingsOrientationTitle;

  /// No description provided for @settingsOrientationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the app in one orientation, or follow your phone.'**
  String get settingsOrientationSubtitle;

  /// No description provided for @settingsOrientationAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get settingsOrientationAuto;

  /// No description provided for @settingsOrientationPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get settingsOrientationPortrait;

  /// No description provided for @settingsOrientationLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get settingsOrientationLandscape;

  /// No description provided for @settingsRestartOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Restart onboarding'**
  String get settingsRestartOnboarding;

  /// No description provided for @settingsRestartOnboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Replay the first-time setup'**
  String get settingsRestartOnboardingSubtitle;

  /// No description provided for @settingsRestartOnboardingDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart onboarding?'**
  String get settingsRestartOnboardingDialogTitle;

  /// No description provided for @settingsRestartOnboardingDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This will replay the first-time setup. Your current theme, font, and translation stay unless you change them.'**
  String get settingsRestartOnboardingDialogBody;

  /// No description provided for @settingsRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get settingsRestart;

  /// No description provided for @settingsAppearanceText.
  ///
  /// In en, this message translates to:
  /// **'Appearance & text'**
  String get settingsAppearanceText;

  /// No description provided for @settingsAppearanceTextSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Theme, fonts, sizes and reading colors'**
  String get settingsAppearanceTextSubtitle;

  /// No description provided for @settingsSabbathTitle.
  ///
  /// In en, this message translates to:
  /// **'Friday sunset reminder'**
  String get settingsSabbathTitle;

  /// No description provided for @settingsSabbathSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome the Sabbath at your local sunset time.'**
  String get settingsSabbathSubtitle;

  /// No description provided for @settingsLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get settingsLocation;

  /// No description provided for @settingsLocationNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set (tap to set)'**
  String get settingsLocationNotSet;

  /// No description provided for @settingsDailyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily reading reminder'**
  String get settingsDailyReminderTitle;

  /// No description provided for @settingsDailyReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A daily nudge to spend time in the Word.'**
  String get settingsDailyReminderSubtitle;

  /// No description provided for @settingsTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get settingsTime;

  /// No description provided for @settingsWeeklyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom weekly reminder'**
  String get settingsWeeklyReminderTitle;

  /// No description provided for @settingsWeeklyReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set a specific day and time each week for deeper study.'**
  String get settingsWeeklyReminderSubtitle;

  /// No description provided for @settingsDayAndTime.
  ///
  /// In en, this message translates to:
  /// **'Day & time'**
  String get settingsDayAndTime;

  /// No description provided for @settingsChooseDay.
  ///
  /// In en, this message translates to:
  /// **'Choose day'**
  String get settingsChooseDay;

  /// No description provided for @settingsShowReadingTips.
  ///
  /// In en, this message translates to:
  /// **'Show reading tips'**
  String get settingsShowReadingTips;

  /// No description provided for @settingsShowReadingTipsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show guided hints for reading actions like highlighting and swiping'**
  String get settingsShowReadingTipsSubtitle;

  /// No description provided for @settingsNavSteps.
  ///
  /// In en, this message translates to:
  /// **'Navigation steps'**
  String get settingsNavSteps;

  /// No description provided for @settingsNavStepsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How many steps to reach a verse. 2-step: Book → Chapter. 3-step: Book → Chapter → Verse. 4-step: Testament → Book → Chapter → Verse.'**
  String get settingsNavStepsSubtitle;

  /// No description provided for @settingsAutoClose.
  ///
  /// In en, this message translates to:
  /// **'Auto-close sheet on final selection'**
  String get settingsAutoClose;

  /// No description provided for @settingsAutoCloseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically dismiss the picker after the last step'**
  String get settingsAutoCloseSubtitle;

  /// No description provided for @settingsSelectorHeight.
  ///
  /// In en, this message translates to:
  /// **'Book selector height'**
  String get settingsSelectorHeight;

  /// No description provided for @settingsSelectorHeightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Control how far up the book/chapter sheet opens'**
  String get settingsSelectorHeightSubtitle;

  /// No description provided for @settingsHeightHalf.
  ///
  /// In en, this message translates to:
  /// **'Half'**
  String get settingsHeightHalf;

  /// No description provided for @settingsHeightFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get settingsHeightFull;

  /// No description provided for @settingsAutoOpenSingle.
  ///
  /// In en, this message translates to:
  /// **'Auto-open single search result'**
  String get settingsAutoOpenSingle;

  /// No description provided for @settingsAutoOpenSingleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically navigate when a search returns exactly one result'**
  String get settingsAutoOpenSingleSubtitle;

  /// No description provided for @settingsIncludeNotes.
  ///
  /// In en, this message translates to:
  /// **'Include personal notes in search'**
  String get settingsIncludeNotes;

  /// No description provided for @settingsIncludeNotesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow search to look through your personal notes'**
  String get settingsIncludeNotesSubtitle;

  /// No description provided for @settingsWholeWords.
  ///
  /// In en, this message translates to:
  /// **'Match whole words only'**
  String get settingsWholeWords;

  /// No description provided for @settingsWholeWordsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only find exact word matches (disables partial/prefix matching)'**
  String get settingsWholeWordsSubtitle;

  /// No description provided for @settingsFuzzySearch.
  ///
  /// In en, this message translates to:
  /// **'Forgiving search'**
  String get settingsFuzzySearch;

  /// No description provided for @settingsFuzzySearchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Also show close matches for typos (e.g. Jhon finds John)'**
  String get settingsFuzzySearchSubtitle;

  /// No description provided for @settingsDefaultScopes.
  ///
  /// In en, this message translates to:
  /// **'Default search scopes'**
  String get settingsDefaultScopes;

  /// No description provided for @settingsOldTestament.
  ///
  /// In en, this message translates to:
  /// **'Old Testament'**
  String get settingsOldTestament;

  /// No description provided for @settingsNewTestament.
  ///
  /// In en, this message translates to:
  /// **'New Testament'**
  String get settingsNewTestament;

  /// No description provided for @settingsCommentary.
  ///
  /// In en, this message translates to:
  /// **'Commentary'**
  String get settingsCommentary;

  /// No description provided for @settingsGestures.
  ///
  /// In en, this message translates to:
  /// **'Gestures'**
  String get settingsGestures;

  /// No description provided for @settingsPullDownHome.
  ///
  /// In en, this message translates to:
  /// **'Pull down on Home'**
  String get settingsPullDownHome;

  /// No description provided for @settingsPullDownHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pull down past the top to open Settings or Appearance'**
  String get settingsPullDownHomeSubtitle;

  /// No description provided for @settingsPullDownOpens.
  ///
  /// In en, this message translates to:
  /// **'Pull-down opens'**
  String get settingsPullDownOpens;

  /// No description provided for @settingsPullDownOpensSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Destination of the Home pull-down gesture'**
  String get settingsPullDownOpensSubtitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsSwipeLeftHome.
  ///
  /// In en, this message translates to:
  /// **'Swipe left on Home'**
  String get settingsSwipeLeftHome;

  /// No description provided for @settingsSwipeLeftHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to jump to the Read tab'**
  String get settingsSwipeLeftHomeSubtitle;

  /// No description provided for @settingsLongPressNav.
  ///
  /// In en, this message translates to:
  /// **'Long-press button to open navigation'**
  String get settingsLongPressNav;

  /// No description provided for @settingsLongPressNavSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Long-press the bottom-right button to quickly open the Book/Chapter selector.'**
  String get settingsLongPressNavSubtitle;

  /// No description provided for @settingsBbeNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'BBE translation note'**
  String get settingsBbeNoteTitle;

  /// No description provided for @settingsBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up my data'**
  String get settingsBackup;

  /// No description provided for @settingsBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export notes, highlights, and settings'**
  String get settingsBackupSubtitle;

  /// No description provided for @settingsRestoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get settingsRestoreBackup;

  /// No description provided for @settingsRestoreBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import your data from a backup JSON'**
  String get settingsRestoreBackupSubtitle;

  /// No description provided for @settingsRestoreBackupDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get settingsRestoreBackupDialogTitle;

  /// No description provided for @settingsRestoreHint.
  ///
  /// In en, this message translates to:
  /// **'Paste your backup JSON here...'**
  String get settingsRestoreHint;

  /// No description provided for @settingsRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get settingsRestore;

  /// No description provided for @settingsClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache/downloaded data'**
  String get settingsClearCache;

  /// No description provided for @settingsClearCacheSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Free up space by removing cached files'**
  String get settingsClearCacheSubtitle;

  /// No description provided for @settingsNotImplemented.
  ///
  /// In en, this message translates to:
  /// **'Not yet implemented'**
  String get settingsNotImplemented;

  /// No description provided for @settingsResetSettings.
  ///
  /// In en, this message translates to:
  /// **'Reset settings'**
  String get settingsResetSettings;

  /// No description provided for @settingsResetSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore original app settings (content is kept)'**
  String get settingsResetSettingsSubtitle;

  /// No description provided for @settingsResetDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset settings?'**
  String get settingsResetDialogTitle;

  /// No description provided for @settingsResetDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Reset all settings to default? This won\'t affect your bookmarks, notes, or highlights.'**
  String get settingsResetDialogBody;

  /// No description provided for @settingsResetDone.
  ///
  /// In en, this message translates to:
  /// **'Settings reset to default.'**
  String get settingsResetDone;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get settingsReset;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get settingsUnknown;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage & downloads'**
  String get settingsStorage;

  /// No description provided for @settingsStorageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cache, downloaded translations and what can be freed'**
  String get settingsStorageSubtitle;

  /// No description provided for @settingsSendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get settingsSendFeedback;

  /// No description provided for @studyReportText.
  ///
  /// In en, this message translates to:
  /// **'Report this text'**
  String get studyReportText;

  /// No description provided for @studyReportCopied.
  ///
  /// In en, this message translates to:
  /// **'Report details copied. Send them with the feedback form in Settings.'**
  String get studyReportCopied;

  /// No description provided for @studyListen.
  ///
  /// In en, this message translates to:
  /// **'Listen to this commentary'**
  String get studyListen;

  /// No description provided for @studyStopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop reading aloud'**
  String get studyStopListening;

  /// No description provided for @studyVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not read aloud. Check your device’s speech settings.'**
  String get studyVoiceUnavailable;

  /// No description provided for @presentPhoneRemote.
  ///
  /// In en, this message translates to:
  /// **'Phone remote'**
  String get presentPhoneRemote;

  /// No description provided for @presentRemoteInstructions.
  ///
  /// In en, this message translates to:
  /// **'Open this link on a phone on the same trusted network. Keep the link private. Press P to open these settings again.'**
  String get presentRemoteInstructions;

  /// No description provided for @presentRemoteStop.
  ///
  /// In en, this message translates to:
  /// **'Stop remote'**
  String get presentRemoteStop;

  /// No description provided for @presentRemoteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not start the phone remote. Connect to a local network and try again.'**
  String get presentRemoteUnavailable;

  /// No description provided for @settingsCrashReports.
  ///
  /// In en, this message translates to:
  /// **'Send crash reports'**
  String get settingsCrashReports;

  /// No description provided for @settingsCrashReportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Anonymous crash details help fix bugs. No Bible reading, notes or personal content is included.'**
  String get settingsCrashReportsSubtitle;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits & sources'**
  String get settingsCredits;

  /// No description provided for @settingsCreditsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bible translations, commentary, study data, fonts and licenses'**
  String get settingsCreditsSubtitle;

  /// No description provided for @settingsSetSunsetLocation.
  ///
  /// In en, this message translates to:
  /// **'Set location for sunset'**
  String get settingsSetSunsetLocation;

  /// No description provided for @settingsCurrentLocationGps.
  ///
  /// In en, this message translates to:
  /// **'Current location (GPS)'**
  String get settingsCurrentLocationGps;

  /// No description provided for @settingsUseMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get settingsUseMyLocation;

  /// No description provided for @settingsOrSelectCity.
  ///
  /// In en, this message translates to:
  /// **'OR select a major city'**
  String get settingsOrSelectCity;

  /// No description provided for @settingsTypography.
  ///
  /// In en, this message translates to:
  /// **'Typography'**
  String get settingsTypography;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsSearchSettings.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearchSettings;

  /// No description provided for @settingsMatchTypeHeader.
  ///
  /// In en, this message translates to:
  /// **'MATCH TYPE'**
  String get settingsMatchTypeHeader;

  /// No description provided for @settingsExactMatch.
  ///
  /// In en, this message translates to:
  /// **'Exact match'**
  String get settingsExactMatch;

  /// No description provided for @settingsExactMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only match the exact phrase'**
  String get settingsExactMatchSubtitle;

  /// No description provided for @settingsScopeHeader.
  ///
  /// In en, this message translates to:
  /// **'SCOPE'**
  String get settingsScopeHeader;

  /// No description provided for @settingsDisabledBookFilter.
  ///
  /// In en, this message translates to:
  /// **'Disabled (book filter active)'**
  String get settingsDisabledBookFilter;

  /// No description provided for @settingsMyNotes.
  ///
  /// In en, this message translates to:
  /// **'My notes'**
  String get settingsMyNotes;

  /// No description provided for @settingsBehaviorHeader.
  ///
  /// In en, this message translates to:
  /// **'BEHAVIOR'**
  String get settingsBehaviorHeader;

  /// No description provided for @settingsAutoOpenSingleShort.
  ///
  /// In en, this message translates to:
  /// **'Auto-open single result'**
  String get settingsAutoOpenSingleShort;

  /// No description provided for @settingsAutoOpenSingleShortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Jump directly if only one result is found'**
  String get settingsAutoOpenSingleShortSubtitle;

  /// No description provided for @settingsBackgroundGlow.
  ///
  /// In en, this message translates to:
  /// **'Enable background glow'**
  String get settingsBackgroundGlow;

  /// No description provided for @settingsBackgroundGlowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Renders a subtle animated light behind the reader'**
  String get settingsBackgroundGlowSubtitle;

  /// No description provided for @settingsThemeGroupFoundations.
  ///
  /// In en, this message translates to:
  /// **'FOUNDATIONS'**
  String get settingsThemeGroupFoundations;

  /// No description provided for @settingsThemeDawn.
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get settingsThemeDawn;

  /// No description provided for @settingsThemeFresh.
  ///
  /// In en, this message translates to:
  /// **'Fresh'**
  String get settingsThemeFresh;

  /// No description provided for @settingsThemeGroupFirmament.
  ///
  /// In en, this message translates to:
  /// **'FIRMAMENT'**
  String get settingsThemeGroupFirmament;

  /// No description provided for @settingsThemeSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get settingsThemeSun;

  /// No description provided for @settingsThemeMoon.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get settingsThemeMoon;

  /// No description provided for @settingsThemeStars.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get settingsThemeStars;

  /// No description provided for @settingsThemeGroupEden.
  ///
  /// In en, this message translates to:
  /// **'EDEN'**
  String get settingsThemeGroupEden;

  /// No description provided for @settingsThemeLilies.
  ///
  /// In en, this message translates to:
  /// **'Lilies'**
  String get settingsThemeLilies;

  /// No description provided for @settingsThemeRoses.
  ///
  /// In en, this message translates to:
  /// **'Roses'**
  String get settingsThemeRoses;

  /// No description provided for @settingsThemeOlives.
  ///
  /// In en, this message translates to:
  /// **'Olives'**
  String get settingsThemeOlives;

  /// No description provided for @settingsThemeGroupSanctuary.
  ///
  /// In en, this message translates to:
  /// **'SANCTUARY'**
  String get settingsThemeGroupSanctuary;

  /// No description provided for @settingsThemePurple.
  ///
  /// In en, this message translates to:
  /// **'Priestly\nPurple'**
  String get settingsThemePurple;

  /// No description provided for @settingsThemeBlue.
  ///
  /// In en, this message translates to:
  /// **'Galilee\nBlue'**
  String get settingsThemeBlue;

  /// No description provided for @settingsThemeRed.
  ///
  /// In en, this message translates to:
  /// **'Scarlet\nRed'**
  String get settingsThemeRed;

  /// No description provided for @settingsSurpriseMe.
  ///
  /// In en, this message translates to:
  /// **'Surprise me'**
  String get settingsSurpriseMe;

  /// No description provided for @settingsThemeOledDark.
  ///
  /// In en, this message translates to:
  /// **'OLED\nDark'**
  String get settingsThemeOledDark;

  /// No description provided for @settingsThemeDuskOled.
  ///
  /// In en, this message translates to:
  /// **'Dusk\nOLED'**
  String get settingsThemeDuskOled;

  /// No description provided for @settingsSurfaceStyle.
  ///
  /// In en, this message translates to:
  /// **'Surface style'**
  String get settingsSurfaceStyle;

  /// No description provided for @settingsSurfaceStyleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Visual depth and material rendering'**
  String get settingsSurfaceStyleSubtitle;

  /// No description provided for @settingsSurfaceEarth.
  ///
  /// In en, this message translates to:
  /// **'Earth'**
  String get settingsSurfaceEarth;

  /// No description provided for @settingsSurfaceEarthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Flat surface'**
  String get settingsSurfaceEarthSubtitle;

  /// No description provided for @settingsSurfaceHeaven.
  ///
  /// In en, this message translates to:
  /// **'Heaven'**
  String get settingsSurfaceHeaven;

  /// No description provided for @settingsSurfaceHeavenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Frosted depth'**
  String get settingsSurfaceHeavenSubtitle;

  /// No description provided for @settingsSurfacePaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get settingsSurfacePaper;

  /// No description provided for @settingsSurfacePaperSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Warm e-reader'**
  String get settingsSurfacePaperSubtitle;

  /// No description provided for @settingsSurfaceClay.
  ///
  /// In en, this message translates to:
  /// **'Clay'**
  String get settingsSurfaceClay;

  /// No description provided for @settingsSurfaceClaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pillowy 3-D'**
  String get settingsSurfaceClaySubtitle;

  /// No description provided for @settingsWidgetsLivePreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview & style customization'**
  String get settingsWidgetsLivePreview;

  /// No description provided for @settingsWidgetPreviewHeader.
  ///
  /// In en, this message translates to:
  /// **'LIVE WIDGET PREVIEW'**
  String get settingsWidgetPreviewHeader;

  /// No description provided for @settingsWidgetStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak active! • Daily goal'**
  String get settingsWidgetStreak;

  /// No description provided for @settingsWidgetWotd.
  ///
  /// In en, this message translates to:
  /// **'WORD OF THE DAY'**
  String get settingsWidgetWotd;

  /// No description provided for @settingsWidgetVotd.
  ///
  /// In en, this message translates to:
  /// **'VERSE OF THE DAY'**
  String get settingsWidgetVotd;

  /// No description provided for @settingsWidgetBackgroundHeader.
  ///
  /// In en, this message translates to:
  /// **'BACKGROUND THEME & GRADIENTS'**
  String get settingsWidgetBackgroundHeader;

  /// No description provided for @settingsWidgetContrastHeader.
  ///
  /// In en, this message translates to:
  /// **'TEXT CONTRAST'**
  String get settingsWidgetContrastHeader;

  /// No description provided for @settingsWidgetTextAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto ✨'**
  String get settingsWidgetTextAuto;

  /// No description provided for @settingsWidgetTextDark.
  ///
  /// In en, this message translates to:
  /// **'Dark text ☀️'**
  String get settingsWidgetTextDark;

  /// No description provided for @settingsWidgetTextWhite.
  ///
  /// In en, this message translates to:
  /// **'White text 🌙'**
  String get settingsWidgetTextWhite;

  /// No description provided for @settingsWidgetSynced.
  ///
  /// In en, this message translates to:
  /// **'Widgets synced with new style! ✨'**
  String get settingsWidgetSynced;

  /// No description provided for @settingsWidgetApply.
  ///
  /// In en, this message translates to:
  /// **'Apply & sync to home screen'**
  String get settingsWidgetApply;

  /// No description provided for @settingsFontSizeHeader.
  ///
  /// In en, this message translates to:
  /// **'FONT SIZE'**
  String get settingsFontSizeHeader;

  /// No description provided for @settingsFontWeightHeader.
  ///
  /// In en, this message translates to:
  /// **'FONT WEIGHT'**
  String get settingsFontWeightHeader;

  /// No description provided for @settingsWeightLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsWeightLight;

  /// No description provided for @settingsWeightRegular.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get settingsWeightRegular;

  /// No description provided for @settingsWeightMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get settingsWeightMedium;

  /// No description provided for @settingsWeightBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get settingsWeightBold;

  /// No description provided for @settingsLineSpacingHeader.
  ///
  /// In en, this message translates to:
  /// **'LINE SPACING'**
  String get settingsLineSpacingHeader;

  /// No description provided for @settingsSpacingCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get settingsSpacingCompact;

  /// No description provided for @settingsSpacingNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get settingsSpacingNormal;

  /// No description provided for @settingsMarginsHeader.
  ///
  /// In en, this message translates to:
  /// **'MARGINS'**
  String get settingsMarginsHeader;

  /// No description provided for @settingsAlignmentHeader.
  ///
  /// In en, this message translates to:
  /// **'ALIGNMENT'**
  String get settingsAlignmentHeader;

  /// No description provided for @settingsAlignLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get settingsAlignLeft;

  /// No description provided for @settingsAlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get settingsAlignCenter;

  /// No description provided for @settingsAlignRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get settingsAlignRight;

  /// No description provided for @settingsAlignJustified.
  ///
  /// In en, this message translates to:
  /// **'Justified'**
  String get settingsAlignJustified;

  /// No description provided for @settingsFontFamilyHeader.
  ///
  /// In en, this message translates to:
  /// **'FONT FAMILY'**
  String get settingsFontFamilyHeader;

  /// No description provided for @settingsItalicHeader.
  ///
  /// In en, this message translates to:
  /// **'ITALIC READING TEXT'**
  String get settingsItalicHeader;

  /// No description provided for @settingsDailyReading.
  ///
  /// In en, this message translates to:
  /// **'Daily reading'**
  String get settingsDailyReading;

  /// No description provided for @settingsCustomReminder.
  ///
  /// In en, this message translates to:
  /// **'Custom reminder'**
  String get settingsCustomReminder;

  /// No description provided for @settingsMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get settingsMonday;

  /// No description provided for @settingsTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get settingsTuesday;

  /// No description provided for @settingsWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get settingsWednesday;

  /// No description provided for @settingsThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get settingsThursday;

  /// No description provided for @settingsFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get settingsFriday;

  /// No description provided for @settingsSaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get settingsSaturday;

  /// No description provided for @settingsSunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get settingsSunday;

  /// No description provided for @settingsStrongsPackRequired.
  ///
  /// In en, this message translates to:
  /// **'Requires the “KJV with Strong\'s” pack ({size} download).'**
  String settingsStrongsPackRequired(String size);

  /// No description provided for @settingsBbeNoteBody.
  ///
  /// In en, this message translates to:
  /// **'The Bible in Basic English originally left some verses untranslated or heavily truncated. For those ({count} verses), the World English Bible (WEB) text is shown instead and marked with a WEB badge.'**
  String settingsBbeNoteBody(int count);

  /// No description provided for @settingsDayAtTime.
  ///
  /// In en, this message translates to:
  /// **'{day} at {time}'**
  String settingsDayAtTime(String day, String time);

  /// Chip on the Daily rotation option naming the theme shown today.
  ///
  /// In en, this message translates to:
  /// **'Today: {theme}'**
  String settingsThemeDailyToday(String theme);

  /// No description provided for @spaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Space'**
  String get spaceTitle;

  /// No description provided for @spaceTabHighlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get spaceTabHighlights;

  /// No description provided for @spaceTabBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get spaceTabBookmarks;

  /// No description provided for @spaceTabNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get spaceTabNotes;

  /// No description provided for @spaceTabJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get spaceTabJournal;

  /// No description provided for @spaceHighlighted.
  ///
  /// In en, this message translates to:
  /// **'Highlighted'**
  String get spaceHighlighted;

  /// No description provided for @spaceNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get spaceNewFolder;

  /// No description provided for @spaceFolderNameHint.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get spaceFolderNameHint;

  /// No description provided for @spaceCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get spaceCreate;

  /// No description provided for @spaceRenameFolder.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get spaceRenameFolder;

  /// No description provided for @spaceRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get spaceRename;

  /// No description provided for @spaceDeleteFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Folder?'**
  String get spaceDeleteFolderTitle;

  /// No description provided for @spaceDeleteFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{folderName}\"?\n\nYour bookmarks inside this folder will NOT be deleted; they will be moved to Unfiled.'**
  String spaceDeleteFolderBody(String folderName);

  /// No description provided for @spaceMoveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get spaceMoveToFolder;

  /// No description provided for @spaceUnfiled.
  ///
  /// In en, this message translates to:
  /// **'Unfiled'**
  String get spaceUnfiled;

  /// No description provided for @spaceGroupEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get spaceGroupEarlier;

  /// No description provided for @spaceGroupLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get spaceGroupLast7Days;

  /// No description provided for @spaceGroupLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get spaceGroupLast30Days;

  /// No description provided for @spaceUnknownBook.
  ///
  /// In en, this message translates to:
  /// **'Unknown book'**
  String get spaceUnknownBook;

  /// No description provided for @spaceNoBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks here.'**
  String get spaceNoBookmarks;

  /// No description provided for @spaceFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get spaceFilterAll;

  /// No description provided for @spaceByDate.
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get spaceByDate;

  /// No description provided for @spaceByBook.
  ///
  /// In en, this message translates to:
  /// **'By book'**
  String get spaceByBook;

  /// No description provided for @spaceYourNotes.
  ///
  /// In en, this message translates to:
  /// **'Your notes.'**
  String get spaceYourNotes;

  /// No description provided for @spaceNoNotesTapPlus.
  ///
  /// In en, this message translates to:
  /// **'No notes yet.\nTap + to create one.'**
  String get spaceNoNotesTapPlus;

  /// No description provided for @spaceMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get spaceMore;

  /// No description provided for @spaceNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get spaceNote;

  /// No description provided for @spaceCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get spaceCopyText;

  /// No description provided for @spaceUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get spaceUntitled;

  /// No description provided for @spaceBookmarkedVerse.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked verse'**
  String get spaceBookmarkedVerse;

  /// No description provided for @spaceHighlightedVerse.
  ///
  /// In en, this message translates to:
  /// **'Highlighted verse'**
  String get spaceHighlightedVerse;

  /// No description provided for @spaceOpenInRead.
  ///
  /// In en, this message translates to:
  /// **'Open in Read'**
  String get spaceOpenInRead;

  /// No description provided for @spaceAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get spaceAddNote;

  /// No description provided for @spaceCopyVerse.
  ///
  /// In en, this message translates to:
  /// **'Copy verse'**
  String get spaceCopyVerse;

  /// No description provided for @spaceShareVerse.
  ///
  /// In en, this message translates to:
  /// **'Share verse'**
  String get spaceShareVerse;

  /// No description provided for @spaceChangeColour.
  ///
  /// In en, this message translates to:
  /// **'Change color'**
  String get spaceChangeColour;

  /// No description provided for @spaceMoveToFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get spaceMoveToFolderAction;

  /// No description provided for @spaceRemoveBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get spaceRemoveBookmark;

  /// No description provided for @spaceRemoveHighlight.
  ///
  /// In en, this message translates to:
  /// **'Remove highlight'**
  String get spaceRemoveHighlight;

  /// No description provided for @spaceHighlightColour.
  ///
  /// In en, this message translates to:
  /// **'Highlight color'**
  String get spaceHighlightColour;

  /// No description provided for @spaceColourN.
  ///
  /// In en, this message translates to:
  /// **'Color {index}'**
  String spaceColourN(int index);

  /// No description provided for @notesMyNotes.
  ///
  /// In en, this message translates to:
  /// **'My notes'**
  String get notesMyNotes;

  /// No description provided for @notesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmptyTitle;

  /// No description provided for @notesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to add your first note.'**
  String get notesEmptyBody;

  /// No description provided for @notesVerseInserted.
  ///
  /// In en, this message translates to:
  /// **'Verse inserted'**
  String get notesVerseInserted;

  /// No description provided for @notesAddCommentary.
  ///
  /// In en, this message translates to:
  /// **'Add commentary'**
  String get notesAddCommentary;

  /// No description provided for @notesChapterTitlePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Chapter title'**
  String get notesChapterTitlePlaceholder;

  /// No description provided for @notesEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get notesEditNote;

  /// No description provided for @notesNewNoteOn.
  ///
  /// In en, this message translates to:
  /// **'New Note on {reference}'**
  String notesNewNoteOn(String reference);

  /// No description provided for @notesNewNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get notesNewNote;

  /// No description provided for @notesTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Note title'**
  String get notesTitleHint;

  /// No description provided for @notesContentHint.
  ///
  /// In en, this message translates to:
  /// **'Start typing... (type / for commands)'**
  String get notesContentHint;

  /// No description provided for @notesInsertVerse.
  ///
  /// In en, this message translates to:
  /// **'Insert verse'**
  String get notesInsertVerse;

  /// No description provided for @notesInsertDate.
  ///
  /// In en, this message translates to:
  /// **'Insert date'**
  String get notesInsertDate;

  /// No description provided for @notesInsertChapterTitle.
  ///
  /// In en, this message translates to:
  /// **'Insert chapter title'**
  String get notesInsertChapterTitle;

  /// No description provided for @notesSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved!'**
  String get notesSaved;

  /// No description provided for @notesSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get notesSaveChanges;

  /// No description provided for @notesSaveNote.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get notesSaveNote;

  /// No description provided for @notesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get notesDeleted;

  /// No description provided for @notesDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get notesDeleteNote;

  /// No description provided for @notesNewJournalEntry.
  ///
  /// In en, this message translates to:
  /// **'New journal entry'**
  String get notesNewJournalEntry;

  /// No description provided for @notesJournalHint.
  ///
  /// In en, this message translates to:
  /// **'How are you feeling today? Pour your heart out...'**
  String get notesJournalHint;

  /// No description provided for @notesSaveAndAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Save & analyze'**
  String get notesSaveAndAnalyze;

  /// No description provided for @notesNoJournalEntries.
  ///
  /// In en, this message translates to:
  /// **'No journal entries yet.'**
  String get notesNoJournalEntries;

  /// No description provided for @notesWriteEntry.
  ///
  /// In en, this message translates to:
  /// **'Write entry'**
  String get notesWriteEntry;

  /// No description provided for @notesAiReflection.
  ///
  /// In en, this message translates to:
  /// **'AI reflection'**
  String get notesAiReflection;

  /// No description provided for @notesDetectedEmotion.
  ///
  /// In en, this message translates to:
  /// **'Detected Emotion: {emotion}'**
  String notesDetectedEmotion(String emotion);

  /// No description provided for @notesVersesList.
  ///
  /// In en, this message translates to:
  /// **'Verses: {verses}'**
  String notesVersesList(String verses);

  /// No description provided for @accountGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get accountGuest;

  /// No description provided for @accountSignInToSync.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync across devices'**
  String get accountSignInToSync;

  /// No description provided for @accountAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountAccount;

  /// No description provided for @accountSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get accountSettings;

  /// No description provided for @accountBackUp.
  ///
  /// In en, this message translates to:
  /// **'Back up data'**
  String get accountBackUp;

  /// No description provided for @accountBackUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export notes, highlights and settings'**
  String get accountBackUpSubtitle;

  /// No description provided for @accountRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore data'**
  String get accountRestore;

  /// No description provided for @accountRestoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import from a backup file'**
  String get accountRestoreSubtitle;

  /// No description provided for @accountSignInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get accountSignInGoogle;

  /// No description provided for @accountSignInApple.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple'**
  String get accountSignInApple;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountResetApp.
  ///
  /// In en, this message translates to:
  /// **'Reset app'**
  String get accountResetApp;

  /// No description provided for @accountResetAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Erase all on-device data'**
  String get accountResetAppSubtitle;

  /// No description provided for @accountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get accountSignIn;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountSignedIn;

  /// No description provided for @accountDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDeleteAccount;

  /// No description provided for @accountDeleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Account?'**
  String get accountDeleteAccountTitle;

  /// No description provided for @accountDeleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This is permanent and irreversible.\n\nThe following will be completely removed:\n• Your sign-in account\n• Its cloud data in The Blessed Bible and Blessed Arcade (they share the account)\n• All on-device study data (bookmarks, highlights, history)'**
  String get accountDeleteAccountBody;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted successfully.'**
  String get accountDeleted;

  /// No description provided for @accountReauthFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm it\'s you, so nothing was deleted. {reason}'**
  String accountReauthFailed(String reason);

  /// No description provided for @accountDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete account. Please try again.'**
  String get accountDeleteFailed;

  /// No description provided for @accountOtherDataTitle.
  ///
  /// In en, this message translates to:
  /// **'This device has data from another account'**
  String get accountOtherDataTitle;

  /// No description provided for @accountOtherDataBody.
  ///
  /// In en, this message translates to:
  /// **'Your bookmarks, highlights and notes on this device came from a different account. What should happen to them?'**
  String get accountOtherDataBody;

  /// No description provided for @accountStartFresh.
  ///
  /// In en, this message translates to:
  /// **'Start fresh on this device'**
  String get accountStartFresh;

  /// No description provided for @accountMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge into this account'**
  String get accountMerge;

  /// No description provided for @accountSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get accountSignOutTitle;

  /// No description provided for @accountSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your bookmarks, highlights and notes stay safe in your account. Keep a copy on this device?'**
  String get accountSignOutBody;

  /// No description provided for @accountRemoveFromDevice.
  ///
  /// In en, this message translates to:
  /// **'Remove from device'**
  String get accountRemoveFromDevice;

  /// No description provided for @accountKeepOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Keep on device'**
  String get accountKeepOnDevice;

  /// No description provided for @accountSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get accountSyncing;

  /// No description provided for @accountSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync'**
  String get accountSyncFailed;

  /// No description provided for @accountTapToRetry.
  ///
  /// In en, this message translates to:
  /// **'Tap to try again'**
  String get accountTapToRetry;

  /// No description provided for @accountSyncPaused.
  ///
  /// In en, this message translates to:
  /// **'Sync paused'**
  String get accountSyncPaused;

  /// No description provided for @accountSyncChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose what to do with this device\'s data'**
  String get accountSyncChoose;

  /// No description provided for @accountSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get accountSyncNow;

  /// No description provided for @accountNotSyncedYet.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get accountNotSyncedYet;

  /// No description provided for @accountSyncedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Synced just now'**
  String get accountSyncedJustNow;

  /// No description provided for @accountSyncedMinAgo.
  ///
  /// In en, this message translates to:
  /// **'Synced {minutes} min ago'**
  String accountSyncedMinAgo(int minutes);

  /// No description provided for @accountSyncedHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'Synced {hours} h ago'**
  String accountSyncedHoursAgo(int hours);

  /// No description provided for @accountSyncedOn.
  ///
  /// In en, this message translates to:
  /// **'Synced {day}/{month}/{year}'**
  String accountSyncedOn(int day, int month, int year);

  /// No description provided for @accountRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get accountRestoreTitle;

  /// No description provided for @accountRestoreHint.
  ///
  /// In en, this message translates to:
  /// **'Paste your backup JSON here...'**
  String get accountRestoreHint;

  /// No description provided for @accountRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get accountRestoreAction;

  /// No description provided for @accountResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset app?'**
  String get accountResetTitle;

  /// No description provided for @accountResetBody.
  ///
  /// In en, this message translates to:
  /// **'This erases all on-device data:\n• Bookmarks, highlights, notes & journal\n• Reading plans, progress & custom plans\n• Downloaded translations & streaks\n\nSettings, theme and the offline Bible stay untouched. This cannot be undone — back up first if needed.'**
  String get accountResetBody;

  /// No description provided for @accountResetDone.
  ///
  /// In en, this message translates to:
  /// **'App data reset. Fresh start!'**
  String get accountResetDone;

  /// No description provided for @accountReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get accountReset;

  /// No description provided for @shareBackdrop.
  ///
  /// In en, this message translates to:
  /// **'Backdrop'**
  String get shareBackdrop;

  /// No description provided for @shareBackdropDawn.
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get shareBackdropDawn;

  /// No description provided for @shareBackdropDusk.
  ///
  /// In en, this message translates to:
  /// **'Dusk'**
  String get shareBackdropDusk;

  /// No description provided for @shareBackdropArtwork.
  ///
  /// In en, this message translates to:
  /// **'Artwork'**
  String get shareBackdropArtwork;

  /// No description provided for @shareBackdropGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get shareBackdropGradient;

  /// No description provided for @shareFont.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get shareFont;

  /// No description provided for @shareFontTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get shareFontTheme;

  /// No description provided for @shareSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get shareSize;

  /// No description provided for @shareSpacing.
  ///
  /// In en, this message translates to:
  /// **'Spacing'**
  String get shareSpacing;

  /// No description provided for @shareSpacingNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get shareSpacingNormal;

  /// No description provided for @shareSpacingWide.
  ///
  /// In en, this message translates to:
  /// **'Wide {value}'**
  String shareSpacingWide(String value);

  /// No description provided for @shareLineHeight.
  ///
  /// In en, this message translates to:
  /// **'Line height'**
  String get shareLineHeight;

  /// No description provided for @shareAlignment.
  ///
  /// In en, this message translates to:
  /// **'Alignment'**
  String get shareAlignment;

  /// No description provided for @shareAlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get shareAlignCenter;

  /// No description provided for @shareAlignLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get shareAlignLeft;

  /// No description provided for @sharePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get sharePreparing;

  /// No description provided for @shareImage.
  ///
  /// In en, this message translates to:
  /// **'Share image'**
  String get shareImage;

  /// No description provided for @shareText.
  ///
  /// In en, this message translates to:
  /// **'Share text'**
  String get shareText;

  /// No description provided for @shareImageCard.
  ///
  /// In en, this message translates to:
  /// **'Share image card'**
  String get shareImageCard;

  /// No description provided for @shareModeText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get shareModeText;

  /// No description provided for @shareModeImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get shareModeImage;

  /// No description provided for @shareModePdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get shareModePdf;

  /// No description provided for @shareFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get shareFormat;

  /// No description provided for @shareFlavorPlain.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get shareFlavorPlain;

  /// No description provided for @shareFlavorWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get shareFlavorWhatsapp;

  /// No description provided for @shareFlavorPlainHint.
  ///
  /// In en, this message translates to:
  /// **'No markup — pastes cleanly anywhere.'**
  String get shareFlavorPlainHint;

  /// No description provided for @shareFlavorWhatsappHint.
  ///
  /// In en, this message translates to:
  /// **'Bold headings and italic references, styled by WhatsApp.'**
  String get shareFlavorWhatsappHint;

  /// No description provided for @shareIncludeReference.
  ///
  /// In en, this message translates to:
  /// **'Include reference'**
  String get shareIncludeReference;

  /// No description provided for @shareFormatPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get shareFormatPortrait;

  /// No description provided for @shareFormatSquare.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get shareFormatSquare;

  /// No description provided for @shareFormatStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get shareFormatStory;

  /// No description provided for @shareSocial.
  ///
  /// In en, this message translates to:
  /// **'Social preset'**
  String get shareSocial;

  /// No description provided for @sharePresetHint.
  ///
  /// In en, this message translates to:
  /// **'Sized for each app'**
  String get sharePresetHint;

  /// No description provided for @sharePresetInstagramPost.
  ///
  /// In en, this message translates to:
  /// **'Instagram Post'**
  String get sharePresetInstagramPost;

  /// No description provided for @sharePresetInstagramStory.
  ///
  /// In en, this message translates to:
  /// **'Instagram Story'**
  String get sharePresetInstagramStory;

  /// No description provided for @sharePresetWhatsappStatus.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp Status'**
  String get sharePresetWhatsappStatus;

  /// No description provided for @sharePresetX.
  ///
  /// In en, this message translates to:
  /// **'X / Twitter'**
  String get sharePresetX;

  /// No description provided for @sharePresetFacebook.
  ///
  /// In en, this message translates to:
  /// **'Facebook'**
  String get sharePresetFacebook;

  /// No description provided for @sharePresetLinkedin.
  ///
  /// In en, this message translates to:
  /// **'LinkedIn'**
  String get sharePresetLinkedin;

  /// No description provided for @sharePresetPinterest.
  ///
  /// In en, this message translates to:
  /// **'Pinterest'**
  String get sharePresetPinterest;

  /// No description provided for @shareFormatLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get shareFormatLandscape;

  /// No description provided for @shareFormatPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get shareFormatPin;

  /// No description provided for @shareStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get shareStyle;

  /// No description provided for @sharePdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Print-ready PDF'**
  String get sharePdfTitle;

  /// No description provided for @sharePdfBody.
  ///
  /// In en, this message translates to:
  /// **'The complete text on a typeset page, with the reference and source. Ready to read, print or send.'**
  String get sharePdfBody;

  /// No description provided for @shareSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get shareSharePdf;

  /// No description provided for @shareBuildingPdf.
  ///
  /// In en, this message translates to:
  /// **'Building PDF…'**
  String get shareBuildingPdf;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share — please try again.'**
  String get shareFailed;

  /// No description provided for @shareSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get shareSaveImage;

  /// No description provided for @shareSavedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saved to your gallery'**
  String get shareSavedToGallery;

  /// No description provided for @shareGalleryDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow photo access to save images.'**
  String get shareGalleryDenied;

  /// No description provided for @shareSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the image — please try again.'**
  String get shareSaveFailed;

  /// No description provided for @sharePdfPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'Page 1 preview · A4'**
  String get sharePdfPreviewNote;

  /// No description provided for @spaceStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get spaceStorageTitle;

  /// No description provided for @spaceClearCacheTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear cache?'**
  String get spaceClearCacheTitle;

  /// No description provided for @spaceClearCacheBody.
  ///
  /// In en, this message translates to:
  /// **'Removes temporary files (generated share cards, thumbnails). Your notes, bookmarks, highlights and downloads are untouched.'**
  String get spaceClearCacheBody;

  /// No description provided for @spaceClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get spaceClearCache;

  /// No description provided for @spaceCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get spaceCacheCleared;

  /// No description provided for @spaceDeletePackTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String spaceDeletePackTitle(String name);

  /// No description provided for @spaceDeletePackBundled.
  ///
  /// In en, this message translates to:
  /// **'Frees {size}. You can restore it offline from the app at any time.'**
  String spaceDeletePackBundled(String size);

  /// No description provided for @spaceDeletePackDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Frees {size}. You can download it again later.'**
  String spaceDeletePackDownloaded(String size);

  /// No description provided for @spacePackDeleted.
  ///
  /// In en, this message translates to:
  /// **'{abbr} deleted'**
  String spacePackDeleted(String abbr);

  /// No description provided for @spacePackDownloaded.
  ///
  /// In en, this message translates to:
  /// **'{abbr} downloaded'**
  String spacePackDownloaded(String abbr);

  /// No description provided for @spaceFreed.
  ///
  /// In en, this message translates to:
  /// **'{message} · freed {size}'**
  String spaceFreed(String message, String size);

  /// No description provided for @spaceOnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get spaceOnThisDevice;

  /// No description provided for @spaceBibleContent.
  ///
  /// In en, this message translates to:
  /// **'Bible content (always kept)'**
  String get spaceBibleContent;

  /// No description provided for @spaceDownloadedPacks.
  ///
  /// In en, this message translates to:
  /// **'Downloaded packs'**
  String get spaceDownloadedPacks;

  /// No description provided for @spaceCache.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get spaceCache;

  /// No description provided for @spaceCacheExplain.
  ///
  /// In en, this message translates to:
  /// **'Temporary files only — generated share cards and thumbnails. Safe to clear at any time.'**
  String get spaceCacheExplain;

  /// No description provided for @spaceTranslationsDownloads.
  ///
  /// In en, this message translates to:
  /// **'Translations & downloads'**
  String get spaceTranslationsDownloads;

  /// No description provided for @spaceBundledSuffix.
  ///
  /// In en, this message translates to:
  /// **' · bundled'**
  String get spaceBundledSuffix;

  /// No description provided for @spaceCoreNotRemovable.
  ///
  /// In en, this message translates to:
  /// **'Core KJV and BBE are part of the app and can\'t be removed.'**
  String get spaceCoreNotRemovable;

  /// No description provided for @spaceGet.
  ///
  /// In en, this message translates to:
  /// **'Get'**
  String get spaceGet;

  /// No description provided for @spaceDeletePackTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String spaceDeletePackTooltip(String name);

  /// No description provided for @welcomeBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBackTitle;

  /// No description provided for @welcomeBackBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to bring back your highlights, notes, bookmarks and reading plans.'**
  String get welcomeBackBody;

  /// No description provided for @spaceAudioDownloads.
  ///
  /// In en, this message translates to:
  /// **'Audio downloads'**
  String get spaceAudioDownloads;

  /// No description provided for @spaceAudioExplain.
  ///
  /// In en, this message translates to:
  /// **'Chapters saved for offline listening. You can download them again at any time.'**
  String get spaceAudioExplain;

  /// No description provided for @spaceClearAudio.
  ///
  /// In en, this message translates to:
  /// **'Clear audio downloads'**
  String get spaceClearAudio;

  /// No description provided for @spaceClearAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear audio downloads?'**
  String get spaceClearAudioTitle;

  /// No description provided for @spaceClearAudioBody.
  ///
  /// In en, this message translates to:
  /// **'Saved chapters will be removed from this device. You can download them again at any time.'**
  String get spaceClearAudioBody;

  /// No description provided for @stateLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get stateLoading;

  /// No description provided for @stateErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get stateErrorTitle;

  /// No description provided for @stateErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get stateErrorBody;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @spaceHighlightsIntro.
  ///
  /// In en, this message translates to:
  /// **'Verses you\'ve marked in color.'**
  String get spaceHighlightsIntro;

  /// No description provided for @storiesShowPassageTitle.
  ///
  /// In en, this message translates to:
  /// **'Show scripture in stories'**
  String get storiesShowPassageTitle;

  /// No description provided for @storiesShowPassageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Print the full passage above each story. When off, tap the reference to read it.'**
  String get storiesShowPassageSubtitle;

  /// No description provided for @storiesOpenPassage.
  ///
  /// In en, this message translates to:
  /// **'Read {reference}'**
  String storiesOpenPassage(String reference);

  /// No description provided for @storiesHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get storiesHighlight;

  /// No description provided for @storiesUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get storiesUnderline;

  /// No description provided for @storiesRemoveMark.
  ///
  /// In en, this message translates to:
  /// **'Remove mark'**
  String get storiesRemoveMark;

  /// No description provided for @storiesNextUp.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String storiesNextUp(String title);

  /// No description provided for @storiesInBook.
  ///
  /// In en, this message translates to:
  /// **'Stories in {book}'**
  String storiesInBook(String book);

  /// No description provided for @storiesMarkAsUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get storiesMarkAsUnread;

  /// No description provided for @storiesMarkedRead.
  ///
  /// In en, this message translates to:
  /// **'Marked as read'**
  String get storiesMarkedRead;

  /// No description provided for @storiesMarkedUnread.
  ///
  /// In en, this message translates to:
  /// **'Marked as unread'**
  String get storiesMarkedUnread;

  /// No description provided for @storiesSavedToSpace.
  ///
  /// In en, this message translates to:
  /// **'Saved to Your Space'**
  String get storiesSavedToSpace;

  /// No description provided for @storiesRemovedFromSaved.
  ///
  /// In en, this message translates to:
  /// **'Removed from saved stories'**
  String get storiesRemovedFromSaved;

  /// No description provided for @storiesRemoveFromSaved.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get storiesRemoveFromSaved;

  /// No description provided for @spaceTabStories.
  ///
  /// In en, this message translates to:
  /// **'Stories'**
  String get spaceTabStories;

  /// No description provided for @spaceSavedStories.
  ///
  /// In en, this message translates to:
  /// **'Saved stories'**
  String get spaceSavedStories;

  /// No description provided for @spaceStoryMarks.
  ///
  /// In en, this message translates to:
  /// **'Highlights and underlines'**
  String get spaceStoryMarks;

  /// No description provided for @spaceNoStories.
  ///
  /// In en, this message translates to:
  /// **'No saved stories yet. Tap the bookmark on a story, or select its text to highlight it, and it will show up here.'**
  String get spaceNoStories;

  /// No description provided for @storyOfTheDayOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Story of the Day order'**
  String get storyOfTheDayOrderTitle;

  /// No description provided for @storyOfTheDayOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shuffled goes through all 500 stories without repeats. In order follows the Bible. Stories you have read are skipped.'**
  String get storyOfTheDayOrderSubtitle;

  /// No description provided for @storyOfTheDayOrderShuffled.
  ///
  /// In en, this message translates to:
  /// **'Shuffled'**
  String get storyOfTheDayOrderShuffled;

  /// No description provided for @storyOfTheDayOrderInOrder.
  ///
  /// In en, this message translates to:
  /// **'In order'**
  String get storyOfTheDayOrderInOrder;

  /// No description provided for @studyCardSize.
  ///
  /// In en, this message translates to:
  /// **'Card size'**
  String get studyCardSize;

  /// No description provided for @studyPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get studyPosition;

  /// No description provided for @studySizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get studySizeLarge;

  /// No description provided for @studySizeLargeHint.
  ///
  /// In en, this message translates to:
  /// **'Full width, same size as everything'**
  String get studySizeLargeHint;

  /// No description provided for @studySizeExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get studySizeExtraLarge;

  /// No description provided for @studySizeExtraLargeHint.
  ///
  /// In en, this message translates to:
  /// **'Full width, roomier content'**
  String get studySizeExtraLargeHint;

  /// No description provided for @studySizeHalf.
  ///
  /// In en, this message translates to:
  /// **'Half'**
  String get studySizeHalf;

  /// No description provided for @studySizeHalfHint.
  ///
  /// In en, this message translates to:
  /// **'Compact, two per row'**
  String get studySizeHalfHint;

  /// No description provided for @studySizeFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get studySizeFull;

  /// No description provided for @studySizeFullHint.
  ///
  /// In en, this message translates to:
  /// **'Full width, one per row'**
  String get studySizeFullHint;

  /// No description provided for @studyPresetLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout presets'**
  String get studyPresetLayout;

  /// No description provided for @studyPresetFull.
  ///
  /// In en, this message translates to:
  /// **'All full'**
  String get studyPresetFull;

  /// No description provided for @studyPresetHalf.
  ///
  /// In en, this message translates to:
  /// **'All half'**
  String get studyPresetHalf;

  /// No description provided for @studyVerseOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Verse of the day'**
  String get studyVerseOfTheDay;

  /// No description provided for @studyRecentVerses.
  ///
  /// In en, this message translates to:
  /// **'Recent verses'**
  String get studyRecentVerses;

  /// No description provided for @studyWordLookUp.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get studyWordLookUp;

  /// No description provided for @studyConcordanceClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get studyConcordanceClear;

  /// No description provided for @studyConcordanceBrowseAll.
  ///
  /// In en, this message translates to:
  /// **'Browse all terms'**
  String get studyConcordanceBrowseAll;

  /// No description provided for @studyConcordanceFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured biblical terms'**
  String get studyConcordanceFeatured;

  /// No description provided for @studyConcordanceFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get studyConcordanceFilterAll;

  /// No description provided for @studyConcordanceFilterOT.
  ///
  /// In en, this message translates to:
  /// **'Old Testament'**
  String get studyConcordanceFilterOT;

  /// No description provided for @studyConcordanceFilterNT.
  ///
  /// In en, this message translates to:
  /// **'New Testament'**
  String get studyConcordanceFilterNT;

  /// No description provided for @studyMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get studyMoveUp;

  /// No description provided for @studyMoveUpHint.
  ///
  /// In en, this message translates to:
  /// **'Swap with the card above'**
  String get studyMoveUpHint;

  /// No description provided for @studyMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get studyMoveDown;

  /// No description provided for @studyMoveDownHint.
  ///
  /// In en, this message translates to:
  /// **'Swap with the card below'**
  String get studyMoveDownHint;

  /// No description provided for @studyCommentaryEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Commentary'**
  String get studyCommentaryEyebrow;

  /// No description provided for @studyCommentaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Verse-by-verse insight'**
  String get studyCommentaryTitle;

  /// No description provided for @studyCommentarySnippet.
  ///
  /// In en, this message translates to:
  /// **'Historicist commentary with chapter + verse filters.'**
  String get studyCommentarySnippet;

  /// No description provided for @studyCommentaryCta.
  ///
  /// In en, this message translates to:
  /// **'Open commentary'**
  String get studyCommentaryCta;

  /// No description provided for @studyDictionaryEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Dictionary'**
  String get studyDictionaryEyebrow;

  /// No description provided for @studyDictionaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Words defined'**
  String get studyDictionaryTitle;

  /// No description provided for @studyDictionarySnippet.
  ///
  /// In en, this message translates to:
  /// **'Easton & Smith, offline, with saved words.'**
  String get studyDictionarySnippet;

  /// No description provided for @studyDictionaryCta.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get studyDictionaryCta;

  /// No description provided for @studyStoriesEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Bible stories'**
  String get studyStoriesEyebrow;

  /// No description provided for @studyStoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Narratives retold'**
  String get studyStoriesTitle;

  /// No description provided for @studyStoriesSnippet.
  ///
  /// In en, this message translates to:
  /// **'66 stories across every book.'**
  String get studyStoriesSnippet;

  /// No description provided for @studyStoriesCta.
  ///
  /// In en, this message translates to:
  /// **'Read stories'**
  String get studyStoriesCta;

  /// No description provided for @studyConcordanceEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Concordance'**
  String get studyConcordanceEyebrow;

  /// No description provided for @studyConcordanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Every occurrence'**
  String get studyConcordanceTitle;

  /// No description provided for @studyConcordanceSnippet.
  ///
  /// In en, this message translates to:
  /// **'Find each verse where a word appears.'**
  String get studyConcordanceSnippet;

  /// No description provided for @studyConcordanceCta.
  ///
  /// In en, this message translates to:
  /// **'Search words'**
  String get studyConcordanceCta;

  /// No description provided for @studySpaceSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get studySpaceSaved;

  /// No description provided for @studySpaceMarked.
  ///
  /// In en, this message translates to:
  /// **'Marked'**
  String get studySpaceMarked;

  /// No description provided for @studySpaceNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get studySpaceNotes;

  /// No description provided for @studySpaceJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get studySpaceJournal;

  /// No description provided for @studySpaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Space'**
  String get studySpaceTitle;

  /// No description provided for @studySpaceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks, highlights, notes & journal'**
  String get studySpaceSubtitle;

  /// No description provided for @studyReadingPlan.
  ///
  /// In en, this message translates to:
  /// **'Reading plan'**
  String get studyReadingPlan;

  /// No description provided for @studyStartReadingPlan.
  ///
  /// In en, this message translates to:
  /// **'Start a reading plan'**
  String get studyStartReadingPlan;

  /// No description provided for @studyActivePlan.
  ///
  /// In en, this message translates to:
  /// **'Active plan'**
  String get studyActivePlan;

  /// No description provided for @studyDayOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Day {current} of {total}'**
  String studyDayOfTotal(int current, int total);

  /// No description provided for @studyDaysBehind.
  ///
  /// In en, this message translates to:
  /// **'{count} behind'**
  String studyDaysBehind(int count);

  /// No description provided for @studyPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get studyPlans;

  /// No description provided for @studyGuidedReading.
  ///
  /// In en, this message translates to:
  /// **'Guided reading'**
  String get studyGuidedReading;

  /// No description provided for @studyGuidedReadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Curated, paced and custom'**
  String get studyGuidedReadingSubtitle;

  /// No description provided for @studyReadyToBegin.
  ///
  /// In en, this message translates to:
  /// **'Ready to begin'**
  String get studyReadyToBegin;

  /// No description provided for @studyTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today: {label}'**
  String studyTodayLabel(String label);

  /// No description provided for @studyReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get studyReview;

  /// No description provided for @studyRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get studyRead;

  /// No description provided for @studyCtaArrow.
  ///
  /// In en, this message translates to:
  /// **'{cta} →'**
  String studyCtaArrow(String cta);

  /// No description provided for @studyWordOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Word of the day'**
  String get studyWordOfTheDay;

  /// No description provided for @studyArchiveLink.
  ///
  /// In en, this message translates to:
  /// **'Archive →'**
  String get studyArchiveLink;

  /// No description provided for @studyLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get studyLoading;

  /// No description provided for @studyUnavailableNow.
  ///
  /// In en, this message translates to:
  /// **'Unavailable right now'**
  String get studyUnavailableNow;

  /// No description provided for @studyReadingStreak.
  ///
  /// In en, this message translates to:
  /// **'Reading streak'**
  String get studyReadingStreak;

  /// No description provided for @studyStartStreak.
  ///
  /// In en, this message translates to:
  /// **'Start your streak'**
  String get studyStartStreak;

  /// No description provided for @studyStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String studyStreakDays(int count);

  /// No description provided for @studyStreakGrow.
  ///
  /// In en, this message translates to:
  /// **'Open daily to grow it.'**
  String get studyStreakGrow;

  /// No description provided for @studyStreakStart.
  ///
  /// In en, this message translates to:
  /// **'Complete a reading each day.'**
  String get studyStreakStart;

  /// No description provided for @studyViewProgress.
  ///
  /// In en, this message translates to:
  /// **'View progress →'**
  String get studyViewProgress;

  /// No description provided for @studyPassageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Passage not found'**
  String get studyPassageNotFound;

  /// No description provided for @studyPassageLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load passage data.'**
  String get studyPassageLoadError;

  /// No description provided for @studyCompletedCheck.
  ///
  /// In en, this message translates to:
  /// **'✓ Completed'**
  String get studyCompletedCheck;

  /// No description provided for @studyMarkAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as Read'**
  String get studyMarkAsRead;

  /// No description provided for @studyNextPassage.
  ///
  /// In en, this message translates to:
  /// **'Next passage'**
  String get studyNextPassage;

  /// No description provided for @studyFullChapter.
  ///
  /// In en, this message translates to:
  /// **'Full chapter'**
  String get studyFullChapter;

  /// No description provided for @studyPassageOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Passage {current} of {total}'**
  String studyPassageOfTotal(int current, int total);

  /// No description provided for @studySelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String studySelectedCount(int count);

  /// No description provided for @studyHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get studyHighlight;

  /// No description provided for @studyBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get studyBookmark;

  /// No description provided for @studyAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get studyAddNote;

  /// No description provided for @studyChaptersWithContent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter with content} other{{count} chapters with content}}'**
  String studyChaptersWithContent(int count);

  /// No description provided for @studyCommentaryLibrary.
  ///
  /// In en, this message translates to:
  /// **'Commentary library'**
  String get studyCommentaryLibrary;

  /// No description provided for @studyCommentaryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load commentary.'**
  String get studyCommentaryLoadError;

  /// No description provided for @studyNoCommentaryYet.
  ///
  /// In en, this message translates to:
  /// **'No commentary available yet.'**
  String get studyNoCommentaryYet;

  /// No description provided for @studyCommentaryShelf.
  ///
  /// In en, this message translates to:
  /// **'The shelf'**
  String get studyCommentaryShelf;

  /// No description provided for @studyCommentaryByBook.
  ///
  /// In en, this message translates to:
  /// **'By book'**
  String get studyCommentaryByBook;

  /// No description provided for @studyCommentaryVolumes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 volume} other{{count} volumes}}'**
  String studyCommentaryVolumes(int count);

  /// No description provided for @studyCommentaryEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String studyCommentaryEntries(int count);

  /// No description provided for @studyCommentaryChapters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String studyCommentaryChapters(int count);

  /// No description provided for @studyCommentarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search volumes and books'**
  String get studyCommentarySearchHint;

  /// No description provided for @studyCommentaryNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches \"{query}\".'**
  String studyCommentaryNoMatch(String query);

  /// No description provided for @studyReadingRef.
  ///
  /// In en, this message translates to:
  /// **'Reading · {reference}'**
  String studyReadingRef(String reference);

  /// No description provided for @studyAllSources.
  ///
  /// In en, this message translates to:
  /// **'All sources'**
  String get studyAllSources;

  /// No description provided for @studyVerseLevel.
  ///
  /// In en, this message translates to:
  /// **'Verse-level'**
  String get studyVerseLevel;

  /// No description provided for @studySearchWithin.
  ///
  /// In en, this message translates to:
  /// **'Search within {reference}…'**
  String studySearchWithin(String reference);

  /// No description provided for @studyNoEntriesMatch.
  ///
  /// In en, this message translates to:
  /// **'No entries match these filters.\nTry All sources, or browse the library.'**
  String get studyNoEntriesMatch;

  /// No description provided for @studyVerseN.
  ///
  /// In en, this message translates to:
  /// **'Verse {verse}'**
  String studyVerseN(int verse);

  /// No description provided for @studyChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get studyChapter;

  /// No description provided for @studyCategoryCommentary.
  ///
  /// In en, this message translates to:
  /// **'Commentary'**
  String get studyCategoryCommentary;

  /// No description provided for @studyCategoryDevotional.
  ///
  /// In en, this message translates to:
  /// **'Devotional'**
  String get studyCategoryDevotional;

  /// No description provided for @studyCategoryStudyNote.
  ///
  /// In en, this message translates to:
  /// **'Study note'**
  String get studyCategoryStudyNote;

  /// No description provided for @studyNoContentForFilters.
  ///
  /// In en, this message translates to:
  /// **'No content found for these filters.'**
  String get studyNoContentForFilters;

  /// No description provided for @studyVerseLabel.
  ///
  /// In en, this message translates to:
  /// **'Verse {verse}'**
  String studyVerseLabel(String verse);

  /// No description provided for @studyChapterView.
  ///
  /// In en, this message translates to:
  /// **'Chapter view'**
  String get studyChapterView;

  /// No description provided for @studyFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get studyFilterAll;

  /// No description provided for @studyFilterDevotionals.
  ///
  /// In en, this message translates to:
  /// **'Devotionals'**
  String get studyFilterDevotionals;

  /// No description provided for @studyFilterAllContexts.
  ///
  /// In en, this message translates to:
  /// **'All contexts'**
  String get studyFilterAllContexts;

  /// No description provided for @studyFilterChapterLevel.
  ///
  /// In en, this message translates to:
  /// **'Chapter level'**
  String get studyFilterChapterLevel;

  /// No description provided for @studyFilterVerseLevel.
  ///
  /// In en, this message translates to:
  /// **'Verse level'**
  String get studyFilterVerseLevel;

  /// No description provided for @studyRemoveBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get studyRemoveBookmark;

  /// No description provided for @studyBookmarkCommentary.
  ///
  /// In en, this message translates to:
  /// **'Bookmark commentary'**
  String get studyBookmarkCommentary;

  /// No description provided for @studyExpandFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Expand to full screen'**
  String get studyExpandFullScreen;

  /// No description provided for @studyTapToReadInContext.
  ///
  /// In en, this message translates to:
  /// **'Tap to read in context'**
  String get studyTapToReadInContext;

  /// No description provided for @studyOnThisChapter.
  ///
  /// In en, this message translates to:
  /// **'On this chapter'**
  String get studyOnThisChapter;

  /// No description provided for @studyOnThisBook.
  ///
  /// In en, this message translates to:
  /// **'On this book'**
  String get studyOnThisBook;

  /// No description provided for @studyNoCommentaryTitle.
  ///
  /// In en, this message translates to:
  /// **'No commentary yet'**
  String get studyNoCommentaryTitle;

  /// No description provided for @studyNoCommentaryBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find specific commentary for this passage. Try exploring the chapter or book-level commentary below.'**
  String get studyNoCommentaryBody;

  /// No description provided for @storiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Bible stories'**
  String get storiesTitle;

  /// No description provided for @storiesFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get storiesFilters;

  /// No description provided for @storiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'500 illustrated moments from Genesis to Revelation'**
  String get storiesSubtitle;

  /// No description provided for @storiesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search title, book, or reference…'**
  String get storiesSearchHint;

  /// No description provided for @storiesClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get storiesClearSearch;

  /// No description provided for @storiesFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get storiesFilterAll;

  /// No description provided for @storiesFilterOt.
  ///
  /// In en, this message translates to:
  /// **'OT'**
  String get storiesFilterOt;

  /// No description provided for @storiesFilterNt.
  ///
  /// In en, this message translates to:
  /// **'NT'**
  String get storiesFilterNt;

  /// No description provided for @storiesCountOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} stories'**
  String storiesCountOfTotal(int count, int total);

  /// No description provided for @storiesFavorites.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get storiesFavorites;

  /// No description provided for @storiesUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get storiesUnread;

  /// No description provided for @storiesBooks.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get storiesBooks;

  /// No description provided for @storiesSearchBooks.
  ///
  /// In en, this message translates to:
  /// **'Search books…'**
  String get storiesSearchBooks;

  /// No description provided for @storiesAllBooks.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get storiesAllBooks;

  /// No description provided for @storiesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No stories match these filters.'**
  String get storiesNoMatch;

  /// No description provided for @storiesNoFavorites.
  ///
  /// In en, this message translates to:
  /// **'No saved stories yet.'**
  String get storiesNoFavorites;

  /// No description provided for @storiesBrowseAll.
  ///
  /// In en, this message translates to:
  /// **'Browse all stories'**
  String get storiesBrowseAll;

  /// No description provided for @storiesAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up.'**
  String get storiesAllCaughtUp;

  /// No description provided for @storiesShowRead.
  ///
  /// In en, this message translates to:
  /// **'Show read stories'**
  String get storiesShowRead;

  /// No description provided for @storiesClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get storiesClearFilters;

  /// No description provided for @storiesFavoritesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the bookmark on any story to save it here and in Your Space.'**
  String get storiesFavoritesHint;

  /// No description provided for @storiesAttribution.
  ///
  /// In en, this message translates to:
  /// **'Scripture from the King James Version (public domain). Narrative summaries adapted from The Graham Bible (grahambible.com), AI-assisted and human reviewed. Artwork: Gustave Doré (1832–1883), public domain, via Wikimedia Commons.'**
  String get storiesAttribution;

  /// No description provided for @storiesReachedEnd.
  ///
  /// In en, this message translates to:
  /// **'You have reached the end.'**
  String get storiesReachedEnd;

  /// No description provided for @storiesFirstStory.
  ///
  /// In en, this message translates to:
  /// **'This is the first story.'**
  String get storiesFirstStory;

  /// No description provided for @storiesFavorite.
  ///
  /// In en, this message translates to:
  /// **'Save story'**
  String get storiesFavorite;

  /// No description provided for @storiesMarkAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get storiesMarkAsRead;

  /// No description provided for @storiesKeyVerse.
  ///
  /// In en, this message translates to:
  /// **'KEY VERSE · {reference}'**
  String storiesKeyVerse(String reference);

  /// No description provided for @storiesTheStory.
  ///
  /// In en, this message translates to:
  /// **'THE STORY'**
  String get storiesTheStory;

  /// No description provided for @storiesArtworkCaption.
  ///
  /// In en, this message translates to:
  /// **'Artwork: {caption} — Gustave Doré, public domain'**
  String storiesArtworkCaption(String caption);

  /// No description provided for @storiesPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous story'**
  String get storiesPrevious;

  /// No description provided for @storiesNext.
  ///
  /// In en, this message translates to:
  /// **'Next story'**
  String get storiesNext;

  /// Where the current Bible story sits in its book, e.g. "3 of 12 in Daniel". {book} is already localized.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total} in {book}'**
  String storiesPosition(int index, int total, String book);

  /// No description provided for @studyDictionarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search 3,400+ words…'**
  String get studyDictionarySearchHint;

  /// No description provided for @studyDictionarySavedFilter.
  ///
  /// In en, this message translates to:
  /// **'★ Saved'**
  String get studyDictionarySavedFilter;

  /// No description provided for @studyNoHeadwords.
  ///
  /// In en, this message translates to:
  /// **'No headwords found.'**
  String get studyNoHeadwords;

  /// No description provided for @studyDictionaryNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches. Try “grace”, “atonement” or “wilderness”.'**
  String get studyDictionaryNoMatches;

  /// No description provided for @studyResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String studyResultCount(int count);

  /// No description provided for @studyUntitledEntry.
  ///
  /// In en, this message translates to:
  /// **'(untitled entry)'**
  String get studyUntitledEntry;

  /// No description provided for @studyRemoveSavedWord.
  ///
  /// In en, this message translates to:
  /// **'Remove saved word'**
  String get studyRemoveSavedWord;

  /// No description provided for @studySaveWord.
  ///
  /// In en, this message translates to:
  /// **'Save word'**
  String get studySaveWord;

  /// No description provided for @studyNoDefinition.
  ///
  /// In en, this message translates to:
  /// **'No definition found.'**
  String get studyNoDefinition;

  /// No description provided for @studyStrongsShareText.
  ///
  /// In en, this message translates to:
  /// **'{id} - {lemma}\n\nTransliteration: {transliteration}\nPronunciation: {pronunciation}\n\nDefinition:\n{definition}'**
  String studyStrongsShareText(String id, String lemma, String transliteration,
      String pronunciation, String definition);

  /// No description provided for @studyNoStrongsEntry.
  ///
  /// In en, this message translates to:
  /// **'No entry found for {id}.'**
  String studyNoStrongsEntry(String id);

  /// No description provided for @studyStrongsLexicon.
  ///
  /// In en, this message translates to:
  /// **'STRONG\'S LEXICON'**
  String get studyStrongsLexicon;

  /// No description provided for @studyConcordanceHint.
  ///
  /// In en, this message translates to:
  /// **'Type a word (e.g., grace, covenant)…'**
  String get studyConcordanceHint;

  /// No description provided for @studyConcordanceIntro.
  ///
  /// In en, this message translates to:
  /// **'Occurrences in {translation} — tap a verse to read it in context.'**
  String studyConcordanceIntro(String translation);

  /// No description provided for @studyConcordanceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Every verse containing your word, in canonical order.'**
  String get studyConcordanceEmpty;

  /// No description provided for @studyConcordanceSingleWord.
  ///
  /// In en, this message translates to:
  /// **'Enter a word or phrase to search.'**
  String get studyConcordanceSingleWord;

  /// No description provided for @studyConcordanceNoVerses.
  ///
  /// In en, this message translates to:
  /// **'No verses contain \"{word}\".'**
  String studyConcordanceNoVerses(String word);

  /// No description provided for @studyConcordanceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse} other{{count} verses}}'**
  String studyConcordanceCount(int count);

  /// No description provided for @studyConcordanceCountTruncated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse} other{{count} verses}} (first {limit} shown)'**
  String studyConcordanceCountTruncated(int count, int limit);

  /// No description provided for @creditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Credits & sources'**
  String get creditsTitle;

  /// No description provided for @creditsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get creditsLicenses;

  /// No description provided for @creditsLicensesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fonts and software packages'**
  String get creditsLicensesSubtitle;

  /// No description provided for @studyPreparingOfflineBible.
  ///
  /// In en, this message translates to:
  /// **'Preparing offline Bible… {percent}%'**
  String studyPreparingOfflineBible(int percent);

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorTitle;

  /// No description provided for @errorBody.
  ///
  /// In en, this message translates to:
  /// **'An unexpected issue occurred. Tap below to return to the home screen.'**
  String get errorBody;

  /// No description provided for @errorBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get errorBackHome;

  /// No description provided for @studyWeekN.
  ///
  /// In en, this message translates to:
  /// **'Week {week}'**
  String studyWeekN(int week);

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyTitle;

  /// No description provided for @privacyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the privacy policy.'**
  String get privacyLoadError;

  /// No description provided for @privacyEffectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Effective Date: {date}'**
  String privacyEffectiveDate(String date);

  /// No description provided for @privacyEnglishOnly.
  ///
  /// In en, this message translates to:
  /// **'This policy is provided in English.'**
  String get privacyEnglishOnly;

  /// No description provided for @privacyViewOnline.
  ///
  /// In en, this message translates to:
  /// **'View online'**
  String get privacyViewOnline;

  /// No description provided for @notifDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to Read'**
  String get notifDailyTitle;

  /// No description provided for @notifDailyBody.
  ///
  /// In en, this message translates to:
  /// **'Take a moment to read and reflect today.'**
  String get notifDailyBody;

  /// No description provided for @notifDailyChannel.
  ///
  /// In en, this message translates to:
  /// **'Daily reminders'**
  String get notifDailyChannel;

  /// No description provided for @notifDailyChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Reminders for daily reading'**
  String get notifDailyChannelDesc;

  /// No description provided for @notifPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for prayer'**
  String get notifPrayerTitle;

  /// No description provided for @notifPrayerBody.
  ///
  /// In en, this message translates to:
  /// **'Pause for a moment of reflection and prayer.'**
  String get notifPrayerBody;

  /// No description provided for @notifPrayerChannel.
  ///
  /// In en, this message translates to:
  /// **'Prayer reminders'**
  String get notifPrayerChannel;

  /// No description provided for @notifPrayerChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Daily prayer reminders'**
  String get notifPrayerChannelDesc;

  /// No description provided for @notifWeeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly study time'**
  String get notifWeeklyTitle;

  /// No description provided for @notifWeeklyBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s your scheduled time for study and reflection.'**
  String get notifWeeklyBody;

  /// No description provided for @notifWeeklyChannel.
  ///
  /// In en, this message translates to:
  /// **'Weekly reminders'**
  String get notifWeeklyChannel;

  /// No description provided for @notifWeeklyChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Custom weekly study reminders'**
  String get notifWeeklyChannelDesc;

  /// No description provided for @notifSabbathTitle.
  ///
  /// In en, this message translates to:
  /// **'The Sabbath is approaching'**
  String get notifSabbathTitle;

  /// No description provided for @notifSabbathBody.
  ///
  /// In en, this message translates to:
  /// **'Welcome the day of rest.'**
  String get notifSabbathBody;

  /// No description provided for @notifSabbathChannel.
  ///
  /// In en, this message translates to:
  /// **'Sabbath reminders'**
  String get notifSabbathChannel;

  /// No description provided for @notifSabbathChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Weekly sunset reminders for Sabbath'**
  String get notifSabbathChannelDesc;

  /// No description provided for @notifPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Take a moment to read your daily passage.'**
  String get notifPlanBody;

  /// No description provided for @notifPlanChannel.
  ///
  /// In en, this message translates to:
  /// **'Reading plan'**
  String get notifPlanChannel;

  /// No description provided for @notifPlanChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Reading plan reminders'**
  String get notifPlanChannelDesc;

  /// No description provided for @widgetStreakActive.
  ///
  /// In en, this message translates to:
  /// **'Streak active!'**
  String get widgetStreakActive;

  /// No description provided for @widgetStreakInactive.
  ///
  /// In en, this message translates to:
  /// **'Read today to keep your streak'**
  String get widgetStreakInactive;

  /// No description provided for @widgetFallbackWord.
  ///
  /// In en, this message translates to:
  /// **'Grace (Charis)'**
  String get widgetFallbackWord;

  /// No description provided for @widgetFallbackDefinition.
  ///
  /// In en, this message translates to:
  /// **'The unmerited favor and divine love of God bestowed upon humanity.'**
  String get widgetFallbackDefinition;

  /// No description provided for @widgetStyleDusk.
  ///
  /// In en, this message translates to:
  /// **'Celestial Dusk'**
  String get widgetStyleDusk;

  /// No description provided for @widgetStyleDawn.
  ///
  /// In en, this message translates to:
  /// **'Morning Dawn'**
  String get widgetStyleDawn;

  /// No description provided for @widgetStyleEmerald.
  ///
  /// In en, this message translates to:
  /// **'Sanctuary Emerald'**
  String get widgetStyleEmerald;

  /// No description provided for @widgetStyleGolden.
  ///
  /// In en, this message translates to:
  /// **'Sacred Amber'**
  String get widgetStyleGolden;

  /// No description provided for @widgetStyleRoyal.
  ///
  /// In en, this message translates to:
  /// **'Royal Sapphire'**
  String get widgetStyleRoyal;

  /// No description provided for @widgetStyleGlassLight.
  ///
  /// In en, this message translates to:
  /// **'Frosted Glass'**
  String get widgetStyleGlassLight;

  /// No description provided for @widgetStyleGlassDark.
  ///
  /// In en, this message translates to:
  /// **'Obsidian Glass'**
  String get widgetStyleGlassDark;

  /// No description provided for @widgetStyleSolidLight.
  ///
  /// In en, this message translates to:
  /// **'Clean Paper'**
  String get widgetStyleSolidLight;

  /// No description provided for @widgetStyleSolidDark.
  ///
  /// In en, this message translates to:
  /// **'Deep Charcoal'**
  String get widgetStyleSolidDark;

  /// No description provided for @widgetStyleTransparent.
  ///
  /// In en, this message translates to:
  /// **'Clear Wallpaper'**
  String get widgetStyleTransparent;

  /// No description provided for @backupShareSubject.
  ///
  /// In en, this message translates to:
  /// **'The Blessed Bible Backup'**
  String get backupShareSubject;

  /// No description provided for @backupExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String backupExportFailed(String error);

  /// No description provided for @backupNewerVersion.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a newer app version (v{version}). Update the app first.'**
  String backupNewerVersion(int version);

  /// No description provided for @backupConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm restore'**
  String get backupConfirmTitle;

  /// No description provided for @backupConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will overwrite all existing notes, highlights, bookmarks, and settings. Are you sure?'**
  String get backupConfirmBody;

  /// No description provided for @backupSkippedValues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value skipped} other{{count} values skipped}}'**
  String backupSkippedValues(int count);

  /// No description provided for @backupRedownload.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{re-download 1 translation: {list}} other{re-download {count} translations: {list}}}'**
  String backupRedownload(int count, String list);

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored successfully'**
  String get backupRestored;

  /// No description provided for @backupRestoredWithDetails.
  ///
  /// In en, this message translates to:
  /// **'Backup restored ({details})'**
  String backupRestoredWithDetails(String details);

  /// No description provided for @backupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed: invalid or corrupted backup ({error})'**
  String backupRestoreFailed(String error);

  /// No description provided for @greetingDaily1Title.
  ///
  /// In en, this message translates to:
  /// **'Peace be with you.'**
  String get greetingDaily1Title;

  /// No description provided for @greetingDaily1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Let His word bring you rest.'**
  String get greetingDaily1Subtitle;

  /// No description provided for @greetingDaily2Title.
  ///
  /// In en, this message translates to:
  /// **'Walk in the light.'**
  String get greetingDaily2Title;

  /// No description provided for @greetingDaily2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'His word is a lamp for your path.'**
  String get greetingDaily2Subtitle;

  /// No description provided for @greetingDaily3Title.
  ///
  /// In en, this message translates to:
  /// **'Grace and peace to you.'**
  String get greetingDaily3Title;

  /// No description provided for @greetingDaily3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Rest in the Vine today.'**
  String get greetingDaily3Subtitle;

  /// No description provided for @greetingDaily4Title.
  ///
  /// In en, this message translates to:
  /// **'Come to the waters.'**
  String get greetingDaily4Title;

  /// No description provided for @greetingDaily4Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Jesus is the light of the world.'**
  String get greetingDaily4Subtitle;

  /// No description provided for @greetingDaily5Title.
  ///
  /// In en, this message translates to:
  /// **'The Lord bless you.'**
  String get greetingDaily5Title;

  /// No description provided for @greetingDaily5Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep His promises close to your heart.'**
  String get greetingDaily5Subtitle;

  /// No description provided for @greetingDaily6Title.
  ///
  /// In en, this message translates to:
  /// **'Be still and know.'**
  String get greetingDaily6Title;

  /// No description provided for @greetingDaily6Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Dwell in His quiet presence.'**
  String get greetingDaily6Subtitle;

  /// No description provided for @greetingDaily7Title.
  ///
  /// In en, this message translates to:
  /// **'Morning mercies anew.'**
  String get greetingDaily7Title;

  /// No description provided for @greetingDaily7Subtitle.
  ///
  /// In en, this message translates to:
  /// **'His compassions never fail.'**
  String get greetingDaily7Subtitle;

  /// No description provided for @greetingDaily8Title.
  ///
  /// In en, this message translates to:
  /// **'Rooted in love.'**
  String get greetingDaily8Title;

  /// No description provided for @greetingDaily8Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Grow in grace and truth.'**
  String get greetingDaily8Subtitle;

  /// No description provided for @greetingDaily9Title.
  ///
  /// In en, this message translates to:
  /// **'Let your light shine.'**
  String get greetingDaily9Title;

  /// No description provided for @greetingDaily9Subtitle.
  ///
  /// In en, this message translates to:
  /// **'A city on a hill cannot be hidden.'**
  String get greetingDaily9Subtitle;

  /// No description provided for @greetingDaily10Title.
  ///
  /// In en, this message translates to:
  /// **'Draw near to God.'**
  String get greetingDaily10Title;

  /// No description provided for @greetingDaily10Subtitle.
  ///
  /// In en, this message translates to:
  /// **'He is already reaching for you.'**
  String get greetingDaily10Subtitle;

  /// No description provided for @greetingDaily11Title.
  ///
  /// In en, this message translates to:
  /// **'The Word became flesh.'**
  String get greetingDaily11Title;

  /// No description provided for @greetingDaily11Subtitle.
  ///
  /// In en, this message translates to:
  /// **'He understands your journey.'**
  String get greetingDaily11Subtitle;

  /// No description provided for @greetingDaily12Title.
  ///
  /// In en, this message translates to:
  /// **'Taste and see.'**
  String get greetingDaily12Title;

  /// No description provided for @greetingDaily12Subtitle.
  ///
  /// In en, this message translates to:
  /// **'The Lord is incredibly good.'**
  String get greetingDaily12Subtitle;

  /// No description provided for @greetingMorning1Title.
  ///
  /// In en, this message translates to:
  /// **'Awake, O sleeper.'**
  String get greetingMorning1Title;

  /// No description provided for @greetingMorning1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Christ will shine on you.'**
  String get greetingMorning1Subtitle;

  /// No description provided for @greetingMorning2Title.
  ///
  /// In en, this message translates to:
  /// **'Joy comes in the morning.'**
  String get greetingMorning2Title;

  /// No description provided for @greetingMorning2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Step into His new day.'**
  String get greetingMorning2Subtitle;

  /// No description provided for @greetingMorning3Title.
  ///
  /// In en, this message translates to:
  /// **'This is the day the Lord has made.'**
  String get greetingMorning3Title;

  /// No description provided for @greetingMorning3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Let us rejoice in it.'**
  String get greetingMorning3Subtitle;

  /// No description provided for @greetingEvening1Title.
  ///
  /// In en, this message translates to:
  /// **'The day is done.'**
  String get greetingEvening1Title;

  /// No description provided for @greetingEvening1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'He gives sleep to those He loves.'**
  String get greetingEvening1Subtitle;

  /// No description provided for @greetingEvening2Title.
  ///
  /// In en, this message translates to:
  /// **'Under His wings.'**
  String get greetingEvening2Title;

  /// No description provided for @greetingEvening2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'You will find refuge tonight.'**
  String get greetingEvening2Subtitle;

  /// No description provided for @greetingEvening3Title.
  ///
  /// In en, this message translates to:
  /// **'Come to Me, you who are weary.'**
  String get greetingEvening3Title;

  /// No description provided for @greetingEvening3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'And I will give you rest.'**
  String get greetingEvening3Subtitle;

  /// No description provided for @greetingGrace1Title.
  ///
  /// In en, this message translates to:
  /// **'Cast all your anxiety on Him.'**
  String get greetingGrace1Title;

  /// No description provided for @greetingGrace1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Because He cares for you.'**
  String get greetingGrace1Subtitle;

  /// No description provided for @greetingGrace2Title.
  ///
  /// In en, this message translates to:
  /// **'My peace I give you.'**
  String get greetingGrace2Title;

  /// No description provided for @greetingGrace2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Let not your heart be troubled.'**
  String get greetingGrace2Subtitle;

  /// No description provided for @greetingGrace3Title.
  ///
  /// In en, this message translates to:
  /// **'He heals the brokenhearted.'**
  String get greetingGrace3Title;

  /// No description provided for @greetingGrace3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'And binds up their wounds.'**
  String get greetingGrace3Subtitle;

  /// No description provided for @greetingGrace4Title.
  ///
  /// In en, this message translates to:
  /// **'Nothing can separate us.'**
  String get greetingGrace4Title;

  /// No description provided for @greetingGrace4Subtitle.
  ///
  /// In en, this message translates to:
  /// **'From the love of God.'**
  String get greetingGrace4Subtitle;

  /// No description provided for @greetingCheer1Title.
  ///
  /// In en, this message translates to:
  /// **'Be strong and courageous.'**
  String get greetingCheer1Title;

  /// No description provided for @greetingCheer1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'The Lord your God goes with you.'**
  String get greetingCheer1Subtitle;

  /// No description provided for @greetingCheer2Title.
  ///
  /// In en, this message translates to:
  /// **'Run with endurance.'**
  String get greetingCheer2Title;

  /// No description provided for @greetingCheer2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your eyes fixed on Jesus.'**
  String get greetingCheer2Subtitle;

  /// No description provided for @greetingCheer3Title.
  ///
  /// In en, this message translates to:
  /// **'Iron sharpens iron.'**
  String get greetingCheer3Title;

  /// No description provided for @greetingCheer3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Grow together in the Word.'**
  String get greetingCheer3Subtitle;

  /// No description provided for @greetingEyebrowMorning.
  ///
  /// In en, this message translates to:
  /// **'{day} morning'**
  String greetingEyebrowMorning(String day);

  /// No description provided for @greetingEyebrowAfternoon.
  ///
  /// In en, this message translates to:
  /// **'{day} afternoon'**
  String greetingEyebrowAfternoon(String day);

  /// No description provided for @greetingEyebrowEvening.
  ///
  /// In en, this message translates to:
  /// **'{day} evening'**
  String greetingEyebrowEvening(String day);

  /// No description provided for @greetingEyebrowNight.
  ///
  /// In en, this message translates to:
  /// **'{day} night'**
  String greetingEyebrowNight(String day);

  /// No description provided for @creditsScripture.
  ///
  /// In en, this message translates to:
  /// **'Scripture'**
  String get creditsScripture;

  /// No description provided for @creditsCommentary.
  ///
  /// In en, this message translates to:
  /// **'Commentary'**
  String get creditsCommentary;

  /// No description provided for @creditsStudyTools.
  ///
  /// In en, this message translates to:
  /// **'Study tools'**
  String get creditsStudyTools;

  /// No description provided for @creditsBibleStories.
  ///
  /// In en, this message translates to:
  /// **'Bible stories'**
  String get creditsBibleStories;

  /// No description provided for @creditsFonts.
  ///
  /// In en, this message translates to:
  /// **'Fonts'**
  String get creditsFonts;

  /// No description provided for @creditsCommentaryPerspective.
  ///
  /// In en, this message translates to:
  /// **'The library includes Seventh-day Adventist pioneer works and general Christian commentaries from other traditions. Interpretive perspectives vary; all are study aids alongside Scripture, not part of it.'**
  String get creditsCommentaryPerspective;

  /// No description provided for @creditsPublicDomain.
  ///
  /// In en, this message translates to:
  /// **'Public domain.'**
  String get creditsPublicDomain;

  /// No description provided for @creditsPublicDomainUs.
  ///
  /// In en, this message translates to:
  /// **'Public domain in the US.'**
  String get creditsPublicDomainUs;

  /// No description provided for @creditsKjvDetail.
  ///
  /// In en, this message translates to:
  /// **'Public domain. Strong\'s-tagged edition also public domain.'**
  String get creditsKjvDetail;

  /// No description provided for @creditsSelectedWriting.
  ///
  /// In en, this message translates to:
  /// **'Selected writing.'**
  String get creditsSelectedWriting;

  /// No description provided for @creditsAdditionalTranslationsDetail.
  ///
  /// In en, this message translates to:
  /// **'Downloaded from the Free Use Bible API (bible.helloao.org) and open-bibles (github.com/seven1m/open-bibles).'**
  String get creditsAdditionalTranslationsDetail;

  /// No description provided for @creditsNarrativeDetail.
  ///
  /// In en, this message translates to:
  /// **'Adapted from The Graham Bible (grahambible.com), AI-assisted and human reviewed.'**
  String get creditsNarrativeDetail;

  /// No description provided for @creditsFontsDetail.
  ///
  /// In en, this message translates to:
  /// **'SIL Open Font License 1.1. Full notices under {licenses}.'**
  String creditsFontsDetail(String licenses);

  /// No description provided for @miscPlanNotFound.
  ///
  /// In en, this message translates to:
  /// **'Plan not found.'**
  String get miscPlanNotFound;

  /// No description provided for @miscPaceUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This plan was created before pace adjustment was supported. Recreate it to enable this feature.'**
  String get miscPaceUnsupported;

  /// No description provided for @miscPaceFailed.
  ///
  /// In en, this message translates to:
  /// **'Pace adjustment failed: {error}'**
  String miscPaceFailed(String error);

  /// No description provided for @miscPlanLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this plan ({error}).'**
  String miscPlanLoadFailed(String error);

  /// No description provided for @miscFolderSermon.
  ///
  /// In en, this message translates to:
  /// **'Sermon prep'**
  String get miscFolderSermon;

  /// No description provided for @miscFolderMemorize.
  ///
  /// In en, this message translates to:
  /// **'Memorize'**
  String get miscFolderMemorize;

  /// No description provided for @miscFolderComfort.
  ///
  /// In en, this message translates to:
  /// **'Comfort'**
  String get miscFolderComfort;

  /// No description provided for @miscFolderStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get miscFolderStudy;

  /// No description provided for @miscColorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get miscColorPurple;

  /// No description provided for @miscColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get miscColorGreen;

  /// No description provided for @miscColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get miscColorBlue;

  /// No description provided for @miscColorPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get miscColorPink;

  /// No description provided for @miscColorRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get miscColorRed;

  /// No description provided for @miscSearchBibleVerse.
  ///
  /// In en, this message translates to:
  /// **'Bible verse'**
  String get miscSearchBibleVerse;

  /// No description provided for @miscSearchCommentary.
  ///
  /// In en, this message translates to:
  /// **'Commentary'**
  String get miscSearchCommentary;

  /// No description provided for @miscSearchCommentaryBy.
  ///
  /// In en, this message translates to:
  /// **'{author} Commentary'**
  String miscSearchCommentaryBy(String author);

  /// No description provided for @miscSearchNote.
  ///
  /// In en, this message translates to:
  /// **'Note • {date}'**
  String miscSearchNote(String date);

  /// No description provided for @miscSearchJumpTo.
  ///
  /// In en, this message translates to:
  /// **'Jump to'**
  String get miscSearchJumpTo;

  /// No description provided for @miscSearchGoToChapter.
  ///
  /// In en, this message translates to:
  /// **'Go to {book} chapter {chapter}'**
  String miscSearchGoToChapter(String book, int chapter);

  /// No description provided for @miscSearchGoToVerse.
  ///
  /// In en, this message translates to:
  /// **'Go to {book} chapter {chapter}, verse {verse}'**
  String miscSearchGoToVerse(String book, int chapter, int verse);

  /// No description provided for @miscSearchDictionary.
  ///
  /// In en, this message translates to:
  /// **'Dictionary ({sources})'**
  String miscSearchDictionary(String sources);

  /// No description provided for @miscMostReadSnippet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Frequently read passage (1 visit)} other{Frequently read passage ({count} visits)}}'**
  String miscMostReadSnippet(int count);

  /// No description provided for @miscEmotionAnxiety.
  ///
  /// In en, this message translates to:
  /// **'anxiety'**
  String get miscEmotionAnxiety;

  /// No description provided for @miscEmotionFear.
  ///
  /// In en, this message translates to:
  /// **'fear'**
  String get miscEmotionFear;

  /// No description provided for @miscEmotionSadness.
  ///
  /// In en, this message translates to:
  /// **'sadness'**
  String get miscEmotionSadness;

  /// No description provided for @miscEmotionLoneliness.
  ///
  /// In en, this message translates to:
  /// **'loneliness'**
  String get miscEmotionLoneliness;

  /// No description provided for @miscEmotionAnger.
  ///
  /// In en, this message translates to:
  /// **'anger'**
  String get miscEmotionAnger;

  /// No description provided for @miscEmotionTemptation.
  ///
  /// In en, this message translates to:
  /// **'temptation'**
  String get miscEmotionTemptation;

  /// No description provided for @miscEmotionGuilt.
  ///
  /// In en, this message translates to:
  /// **'guilt'**
  String get miscEmotionGuilt;

  /// No description provided for @miscEmotionHopelessness.
  ///
  /// In en, this message translates to:
  /// **'hopelessness'**
  String get miscEmotionHopelessness;

  /// No description provided for @miscEmotionConfusion.
  ///
  /// In en, this message translates to:
  /// **'confusion'**
  String get miscEmotionConfusion;

  /// No description provided for @miscEmotionDoubt.
  ///
  /// In en, this message translates to:
  /// **'doubt'**
  String get miscEmotionDoubt;

  /// No description provided for @miscEmotionExhaustion.
  ///
  /// In en, this message translates to:
  /// **'exhaustion'**
  String get miscEmotionExhaustion;

  /// No description provided for @miscEmotionGratitude.
  ///
  /// In en, this message translates to:
  /// **'gratitude'**
  String get miscEmotionGratitude;

  /// No description provided for @miscEmotionJoy.
  ///
  /// In en, this message translates to:
  /// **'joy'**
  String get miscEmotionJoy;

  /// No description provided for @miscEmotionPeace.
  ///
  /// In en, this message translates to:
  /// **'peace'**
  String get miscEmotionPeace;

  /// No description provided for @miscPrayerComfort.
  ///
  /// In en, this message translates to:
  /// **'Lord, bring comfort and strength as I navigate feelings of {emotion} today.'**
  String miscPrayerComfort(String emotion);

  /// No description provided for @miscPrayerScripture.
  ///
  /// In en, this message translates to:
  /// **'Grant me the grace to reflect on scripture, especially {verse}.'**
  String miscPrayerScripture(String verse);

  /// No description provided for @miscPrayerGuide.
  ///
  /// In en, this message translates to:
  /// **'Guide my steps in hope and peace, trusting in Your faithful promises.'**
  String get miscPrayerGuide;

  /// No description provided for @settingsThemeGroupExtras.
  ///
  /// In en, this message translates to:
  /// **'EXTRAS'**
  String get settingsThemeGroupExtras;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'en',
        'es',
        'fr',
        'it',
        'pt',
        'ro',
        'sw',
        'tl'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
    case 'ro':
      return AppLocalizationsRo();
    case 'sw':
      return AppLocalizationsSw();
    case 'tl':
      return AppLocalizationsTl();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
