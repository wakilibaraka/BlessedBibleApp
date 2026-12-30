# Changelog

All notable changes to The Blessed Bible. Newest first.

## [Unreleased]

## [1.0.12] - 2026-12-29

- Reader: scrolled verse text now fades out under the status bar and the floating top pills, so words no longer run behind the clock or the Translation, chapter and Aa buttons.
- Windows projector fullscreen: opening the projector fills its monitor, F toggles borderless fullscreen, and leaving restores the window.
- Share sheet hides **Save to gallery** on desktop, where it cannot work; **Share image** stays.

## [1.0.11] - 2026-12-24

- Add Windows and Linux desktop builds: the app opens the offline Bible through bundled SQLite (FFI) and plays chapter audio with media_kit (libmpv) while open.
- One release workflow for Android, macOS, iOS, Windows and Linux builds with SHA-256 checksums.
- Manual release runs can select the platforms to build.

## [1.0.10]

- Start loading local preferences, audio, and Firebase concurrently. Keep chapter-wide calculations out of individual verse builds.
- Pause animations in hidden navigation tabs and release chapter data, scroll controllers, and verse gestures when they leave the reader.
- Reduce download size with compressed offline Bible databases and smaller Doré artwork.
- Discard queued Search results when their worker is disposed.
- Copy and share verse text with the correct Bible translation and reference.

## [1.0.9] - 2026-12-11

### Release & Platforms
- **Unified Android & macOS release:** ships the `arm64-v8a` Android APK (`versionCode 2016`) alongside the universal `x86_64` + `arm64` macOS `.zip` and `.dmg` builds from the same tagged commit with standardized `BlessedBible-v1.0.9-*` artifact names and checksums.

### Commentary & Study
- **Abbreviated & print reference linking:** resolves abbreviated book spellings, classic print formats (`ch. 7 v. 3`), comma-list verse references, and common fused OCR book forms across commentary volumes and word studies without altering the printed prose.
- **Readable paragraphs & pack deduplication:** splits dense walls of historical commentary into paragraphs, caps study line length on wide windows, and removes duplicate entries across bundled packs.

### Reliability, Security & Concurrency
- **Hardened cloud rules & account flows:** tightened Firestore security rules, paused sync around `deleteAccount`, and centralized user-data provider invalidation across wipe, sign-out, and backup restore.
- **Async & lifecycle race fixes:** guarded `AudioBibleNotifier.openChapter()` against `stop()` mid-load, hardened `SearchWorker` isolate startup and disposal wakeups, prevented stale Sabbath notification scheduling if reminders are disabled during startup, and wired `Runner/Runner.entitlements` for iOS targets.

### Repository
- Archived (`archive/nace-drex-prototype`) and removed the unreferenced Nace/Drex prototype, untracked generated `graphify-out/` outputs, and consolidated root agent instructions into `AGENTS.md`.

## [1.0.8] - 2026-12-06

### macOS & Projector Mode
- **Native universal macOS app (`Bible.app`):** universal `x86_64` + `arm64` desktop build with desktop-safe startup and wide-window readability defaults (with an opt-in stretch setting).
- **Dual-display church projector mode:** routes scripture full screen to a second monitor with a keyboard remote (`F` full-bleed, `B` blackout, `R` reference toggle, `+`/`-` font size, arrow/space navigation, and `Esc` recovery from every launch path) where blackout taps never silently advance the verse.

### Reading Plans
- Hardened narrow-phone typography across Reading Plans Library, Custom Plan Builder, Journey Map, and Plan Settings sheets.

## [1.0.7] - 2026-11-24

### Audio Bible
- **Read along:** the chapter text follows the narrated verse, steps aside when you scroll, and offers "Back to the playing verse". Verse timing is estimated from the text, and tapping the verse you hear corrects the chapter.
- **Offline read-along from install:** the World English Bible text ships with the app (~5 MB), so a fresh install follows the narration without downloading a translation.
- **Verse-aware scrubber:** one tick per verse, with the current verse named above the bar.
- **Built for listening:** continuous play, a 15/30/45/60-minute sleep timer, 10-second skips, 0.75×–2× speed, and a mini player plus media notification that keep playing with the screen off.
- **Resume from Home:** a **Continue listening** card opens the last chapter at the position it was left.
- **Downloads in Settings → Storage:** the chapter-audio cache's size and clear action now sit beside the app's other storage rows, not only in the player sheet.
- **Corrections persist:** verse-sync anchors are saved per chapter (`book`, `chapter`, `verse`, `position_ms`, `saved_at`) in `audio_sync_anchors`, capped at 200 chapters with the oldest dropped first, and applied before a chapter's first timeline is built, so a listener only corrects a chapter once.

## [0.0.7] - 2026-11-23

### Reader
- **Read in context opens the chapter reader:** "Read in context" on the Verse of the Day, a commentary pull-quote, or a verse preview now opens the plan-style chapter reader at the named chapter with that verse accented and scrolled into view, instead of only switching to the Read tab.

### Audio Bible
- **Listen to the chapter you are reading:** a headphones button in the reader plays the public-domain World English Bible narration for that chapter, streamed one chapter at a time (~0.2–1 MB) instead of bundling gigabytes of audio.
- **Offline by choice, capped:** downloading a single chapter makes it play without a connection. The cache is capped at 200 MB, the oldest downloads are dropped first, and the player clears them on request.
- **Continuous listening:** chapters auto-advance in reading order across book boundaries, with 10-second skips and 0.75×–2× speed.

### Performance
- **Home opens without freezing:** Verse of the Day is picked without reworking every commentary entry, the other tabs build just after Home instead of with it, and the offline Bible loads book by book so the splash keeps moving.

### Study
- **Full card text:** Study cards no longer cut off with "...". Verse of the Day shows the whole verse, and plan titles, readings and snippets show in full.
- **Word of the Day card removed:** It no longer appears on Study. The Dictionary and its Word of the Day history are unchanged.

### Verse of the Day
- **No skipped or repeated verses:** The daily verse is picked by calendar day, not by elapsed time, so a clock change or a different time zone no longer makes the app skip a verse one day and show it twice later. Archive dates, tags and taps resolve to the same verse the card shows.

### Commentary
- **The card quotes its own verse:** A commentary card opened in chapter mode now shows the text of the verse its heading names, instead of the verse you happened to select — no more verse 27's wording under a "Daniel 11:26" label.
- **Quote cards keep their formatting:** Pull-quotes and the Story of the Day key verse render bold, underline, and tappable scripture references like the body text, instead of printing `**` and `__`.
- **Fewer broken words:** Words hyphenated across a print line break are rejoined, OCR sentences glued to the next word are spaced apart, and soft hyphens no longer reach the reader.
- **Cleaner scanned text:** The Uriah Smith volumes' `:--` / `,--` shorthand is now a real em dash, inline `[Illustration: …]` plate captions are gone, and leaked page numbers (`{ 88-891 67`) no longer split sentences. Entries whose words the scan destroyed are left alone and listed in [`docs/commentary_reimport_needed.md`](docs/commentary_reimport_needed.md) for re-import.

### Reading Plans
- **Completion dates:** every finished day records the date it was read, so a plan now knows whether you read today and when you last did. Days carried over from older builds stay readable, just undated.
- **Plan streak:** the plan page shows a streak of consecutive days with a completed reading; today not being read yet does not break it, and a DST shift cannot skip or repeat a day.
- **Repace keeps its progress:** changing a custom plan's day count used to rewrite the schedule but leave the old partition's atom ids behind, so the next load read the remapped days as incomplete. The new schedule's atoms are now recorded alongside the old ones.
- **Catch-up is dated:** "mark all previous as read" dates the days it completes, keeps dates that already existed, and never touches the day you are on. Stray day numbers outside the plan are ignored.

### Localization
- **The plan card speaks your language:** The mark-done card in the plan reader localizes its book name, so Kiswahili shows "Mwanzo 1" instead of "Genesis 1".

### Account
- **Sign out to a guest:** One sheet asks whether to keep your study data and your name on this device (both ticked). You always land as a guest, under your name or "Guest".
- **Reset this device:** Erases study data on this device only. Signed in, choose to sign out or stay signed in and re-download. Deleting this app's cloud data is a separate switch, off by default, confirmed by typing DELETE.
- **Your name:** Guests can name themselves; signed-in name edits update the shared account (Blessed Arcade too).
- **No more blank screens:** Finishing or restarting onboarding no longer replaces the app's root screen, slow account actions show progress, and Delete account, Back up and Restore from the account menu work again.

## [0.0.6] - 2026-10-26

### Commentary & Volumes
- **Commentary Library as a Shelf of Volumes:** Opens on visual book covers with author imprints, serif titles, spines, and scripture coverage (*The Desire of Ages*, *Prophets and Kings*, *Daniel and the Revelation*). Direct chapter navigation in 2 taps; canonical by-book index; search across titles, authors, and scripture.
- **Refined Editorial Layout:** Pull-quote verse header cards, 1-tap filter pills, source eyebrow tags, author attribution, and direct commentary sharing.
- **Classic Preset Toggle:** Option in Settings to switch back to the classic flat commentary list at any time.
- **Prose Reflow & Rich Formatting:** Automatic text reflow from print hard-wraps, collapsed double spaces, real paragraph spacing, and formatting for `**bold**` and `__underline__` with tappable verse previews.
- **Cleaned Historicist Commentary:** Comprehensive OCR artifact sweep eliminating scanner noise, entity artifacts, broken hyphenations, plate credits, and Gutenberg index wrappers (`tool/clean_commentary.py`).

### Universal Sharing & Document Export
- **Unified Share Suite:** Standardized share modal across Verses, Verse of the Day, Word of the Day, Bible stories, highlights, and commentary entries.
- **Typeset PDF Export:** Generate and export publication-ready A4 PDF documents with custom typography, running headers, citations, and localized text.
- **Multi-Format Visual Cards:** High-res image cards in Portrait (4:5), Square (1:1), and Story (9:16) aspect ratios with remembered format preferences.
- **Save to Gallery:** Direct 1-tap saving to device photo libraries (iOS & Android) alongside native sharing.
- **WhatsApp & Plain Text Formats:** Formatted clipboard text with bold headings and italicized citations.

### Localization & Reading Experience
- **Localized Bible Book Names:** Full scripture book translation across all 6 supported languages (English, French, Italian, Romanian, Swahili, Tagalog) across headers, pickers, plans, study cards, and search.
- **Accurate Context Navigation:** Fixed "Read in context" to reliably resolve both book and chapter.
- **Persistent Verse Highlighting:** Jump target verses remain clearly accented until page navigation.
- **Localized End-of-Chapter Markers:** Native language chapter completions in the reader.

## [0.0.5] - 2026-10-22

### Home Screen & Daily Content
- **Story of the Day:** Added daily Bible story section at the bottom of the Home screen, featuring headline title, scripture reference, summary retelling snippet, Gustave Doré engraving plate previews, direct passage reading in `BibleStoryReaderScreen`, and daily calendar rotation across 500 devotional stories.
- **Cleaner Commentary View:** Removed the `COMMENTARY · [Author]` text header and icon from the Home screen commentary card for an uncluttered, modern text-first aesthetic.
- **Enhanced Sharing System:** Added `ShareService.formatStory` for formatted clipboard and WhatsApp sharing, plus custom rendered `ShareCard.story` visual cards supporting multiple backdrop styles and Doré artwork plates.
- **Multi-language Support:** Added localization for Story of the Day in English, French, Italian, Romanian, Swahili, and Tagalog.

## [0.0.4] - 2026-10-22

### Study & Concordance
- **Biblical Concordance:** Complete built-in searchable concordance with 32+ prominent theological terms (Grace, Faith, Love, Peace, Hope, Mercy, Salvation, Righteousness, Holy, Truth, Covenant, Spirit, etc.) with exact verified occurrence counts from the KJV database, curated definitions, category filter chips, Old/New Testament filtering, and in-text keyword highlighting.
- **Study Page Presets:** Simplified card sizing into two explicit presets: **Full** (spans entire width) and **Half** (compact, 2 per row). Added a top preset pill toggle (`[ Full | Half ]`) and an easy customization sheet to switch card layouts individually or in batch.
- **Distinct Daily Cards:** Separated Word of the Day (`wotd`) and Verse of the Day (`votd_archive`) into dedicated half-width cards with interactive entry sheets and archive history.

### Reading Plans Flow
- **Study widget:** No more swipe pages. With an active plan it shows progress and today's reading with a **Read** button that opens the passage directly; with none it suggests curated plans. Multiple active plans each get their own row.
- **Plans page:** Redesigned hero with weekday, date, streak counter, and direct reading button. Removed old calendar rail in favor of clean date-first layout. Unstarted plans show their length and a **Start** button.
- **Plan page:** Merged the separate "Begin plan" screen into one seamless view. Before starting: preview all days, start date picker, and **Start & read day 1**. After: a card that always holds the next reading (today, missed day, or read ahead) with lazy-loaded day rows. Pace and reminder settings moved to the ⋯ menu.
- **Reader:** Accent-based theming, segmented passage progress tracker with tap navigation, "Up next" previews, and inline **Mark day complete** completion card.

### Onboarding & Themes
- **Typography & Theme Shuffle:** Added an interactive comfort setup step during onboarding. Users can select reading typefaces and choose whether themes shuffle automatically on a daily basis or remain fixed.
- **Multi-Translation Selection:** Added dual-translation view selection directly during the initial setup flow.

### Accounts & Cloud Sync
- **Shared Account Integration:** Integrated `blessed_account` supporting Google Sign-In and Apple Sign-In with persistent profile support.
- **Cross-Device Sync:** Automatic sync for bookmarks, folders, highlights, study notes, reading plans, and reading streaks via Firebase Firestore.
- **Welcome-Back Prompt:** Smart one-time prompt offering sign-in restoration after device transfer or fresh install with Android Auto Backup.

### Infrastructure & Hygiene
- **Hardened CI/CD:** Automated GitHub Actions pipeline validating strict analyzer rules (`--fatal-infos`), code formatting, unit tests, golden screenshot tests, Firestore security rules tests, and shrunk signed release bundle builds.
- **Dependency & SDK Pinned:** Locked dependencies matching pinned Flutter 3.44.9 environment for reliable reproducibility.

### Repository
- Consolidated `OVERNIGHT_CHANGELOG.md` and `RELEASE_NOTES_prerelease-1.md` into this file; `PROJECT_RULES.md` is now `CONTRIBUTING.md`.
- Merged `tools/` and `scripts/` into `tool/`; moved `evaluate_headings.jq` there.
- Removed unsupported platform folders (linux, macos, windows, web) and the `design-previews/` mockups. Android and iOS are the only targets.
- Added a proprietary `LICENSE`.

### Accounts
- Sign-in now uses the shared `blessed_account` package, so the same Google (or Apple) account works in Blessed Arcade. Signing in creates a small shared profile (display name, optional avatar).
- "Sign in with Apple" is shown only on iPhone and iPad, where it works.
- Failed sign-ins say why (no connection, app not set up for this sign-in method, email already used with another method, account disabled) instead of a generic error; the reason is reported to Crashlytics without personal data.
- Deleting the account also removes its Blessed Arcade cloud data.
- **Sync:** while signed in, bookmarks, folders, highlights and notes sync between devices (per item; the newer change wins; deletions sync too). The account menu shows when it last synced and has **Sync now**. Signing out asks whether to keep the data on the device. Signing in to a different account asks whether to merge this device's data or start fresh.
- Custom reading plans, plan progress, active plans and reading days (streak) sync too; reading days from all devices add up.
- Deleting the account now also clears notes and journal entries from the device.
- After a reinstall that restores app settings but not the sign-in (Android Auto Backup), a one-time "Welcome back" prompt offers to sign in and bring back your data. It stays quiet if you signed out yourself, said "Not now", or never had an account.
- CI now builds a signed, shrunk release app bundle on every PR, so release-only (R8/signing) breakage is caught before shipping.

### Fixed
- Signed-in users can create custom reading plans again (the cloud copy used nested arrays, which Firestore rejects, and failed before the local save). Plans now save locally first and back up in the background.

### Added
- Crash reporting via Firebase Crashlytics, with a **Send crash reports** switch in Settings.
- Firebase App Check.
- **Credits & sources** screen (Settings) with translation, commentary and data credits, a note on the commentary's perspective, and an open-source licenses page including font licenses.
- Rewritten privacy policy, viewable in-app and online; web page for account deletion.

### Changed
- Firestore rules only allow the paths the app uses and validate document shape and size.
- Developer: strict analyzer modes, CI (format, analyze, test, Android build, rules tests), Flutter pinned to 3.44.9 in `.fvmrc`.

## 1.0.2+9

See git history for changes since prerelease-1.

## Overnight UI/UX pass (2026-07-24)

**Date**: July 24, 2026
**Scope**: Autonomous UI/UX optimization and bug fixes

### Diagnostics & Baseline
- Ran `flutter analyze` and `flutter pub get`. The codebase was checked and dependencies were confirmed to be resolving correctly.

### Targeted UX/UI Fixes

#### 1. Navigation Modal Performance (Critical)
- **Files Modified**: `lib/ui/screens/read_screen.dart`
- **Fix**: Removed the expensive `BackdropFilter` (via `TexturedGlassContainer`) from every individual book/chapter/verse grid tile in `_buildGridTile`. Replaced it with a high-performance static frosted `Container` (`theme.colorScheme.surface.withValues(alpha: 0.8)`). This completely eliminates the severe frame drops caused by rendering 66+ blur layers concurrently while scrolling. 

#### 2. Navigation Flow Logic (Friction)
- **Files Modified**: `lib/ui/screens/read_screen.dart`
- **Fix**: Updated Riverpod state logic to reduce unnecessary taps.
  - When a Book is selected (`_onBookSelected`), the selector now automatically advances to the Chapter selection mode.
  - When a Chapter is selected (`_onChapterSelected`), it defaults to Verse 1 and instantly auto-closes the modal, streamlining the UX flow immediately to the text.

#### 3. Header Collision (Read Tab)
- **Files Modified**: `lib/ui/screens/read_screen.dart`
- **Fix**: Re-layered the `Positioned` top navigation controls. Wrapped the Top Navigation Bar layer in a `ClipRRect` and `BackdropFilter` with a solid `theme.scaffoldBackgroundColor` frosted effect. This guarantees that scripture text cleanly vanishes behind the pinned header rather than colliding visually with floating controls during vertical scrolling.

#### 4. Commentary Bottom Sheet Consistency
- **Files Modified**: `lib/ui/screens/read_screen.dart`
- **Fix**: Updated the Commentary Share Menu (`_showShareMenu`). Replaced the square `ListTile` items with pill-shaped `ElevatedButton.icon` widgets utilizing a `RoundedRectangleBorder(borderRadius: BorderRadius.circular(50))`. Enforced the global frosted cream and gold styling for visual consistency across modals.

### Verification
- Ran final `flutter analyze` which confirmed 0 issues found.
- All structural changes respect the existing UI aesthetic parameters (warm cream/gold, glassmorphism, Gentium serif font).

## prerelease-1

The Blessed Bible — an early beta of a KJV Bible study app: 12+ themes, multi-translation reading, commentary (Genesis, Daniel, Hebrews, Revelation), and reading plans.

This is a prerelease beta — expect a few rough edges. Feedback is welcome. Send feedback to me directly, or open an issue on this repo.

[Screenshot: Home — to add]
[Screenshot: Reading a chapter — to add]
[Screenshot: Themes — to add]
[Screenshot: Commentary — to add]

### 📥 Download & Install

Most people: download `BlessedBible-prerelease-1-universal.apk` — it works on any Android phone. Tap to download, then open it to install.
You’ll need to allow “Install from unknown sources” when prompted — that’s normal for beta apps outside the Play Store.

Want a smaller download? If you know your phone’s chip, grab the matching version instead:
- `BlessedBible-prerelease-1-arm64-v8a.apk` — almost all modern phones (Samsung, Pixel, etc. from the last several years)
- `BlessedBible-prerelease-1-armeabi-v7a.apk` — older 32-bit devices
- `BlessedBible-prerelease-1-x86_64.apk` — emulators (rarely needed)

Not sure? Just use the universal one — it always works.
