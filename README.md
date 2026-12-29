# 📖 Blessed Bible (The Blessed Bible)

[![Release](https://img.shields.io/github/v/release/wakilibaraka/BlessedBibleApp?include_prereleases&style=flat-square&color=blue)](https://github.com/wakilibaraka/BlessedBibleApp/releases)
[![CI Status](https://img.shields.io/github/actions/workflow/status/wakilibaraka/BlessedBibleApp/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/wakilibaraka/BlessedBibleApp/actions)
[![Flutter](https://img.shields.io/badge/Flutter-3.47.6%2B-02569B?style=flat-square&logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/License-Proprietary-red?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux%20%7C%20iOS-green?style=flat-square)](https://github.com/wakilibaraka/BlessedBibleApp)

A fast, offline-first, distraction-free Bible study app crafted with Flutter. Built for deep scripture immersion, multi-language study, verse-by-verse historicist commentary, and interactive reading plans. Listed on devices as **Bible**.

## 📱 Screenshots

| Home | Read | Study | Search |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/home.jpg" width="220" alt="Home screen with Verse of the Day"> | <img src="docs/screenshots/read.jpg" width="220" alt="Reader on Genesis 1"> | <img src="docs/screenshots/study.jpg" width="220" alt="Study tab"> | <img src="docs/screenshots/search.jpg" width="220" alt="Search results"> |

---

## ⬇️ Download & Installation

Every release packs builds for all supported platforms. Find them on the [GitHub Releases](https://github.com/wakilibaraka/BlessedBibleApp/releases/latest) page for the current tag (for example `v1.0.12`). The release workflow (`.github/workflows/release.yml`) builds them automatically when a `v*` tag is pushed, writes the checksums, and uploads them to that release.

| Artifact | Platform | Notes |
| :--- | :--- | :--- |
| **`BlessedBible-<tag>-arm64-v8a.apk`** | Android 64-bit ARM (recommended) | Signed split APK, `minSdk` 24. |
| **`BlessedBible-<tag>-armeabi-v7a.apk`** | Android 32-bit ARM | Signed split APK. |
| **`BlessedBible-<tag>-x86_64.apk`** | Android x86_64 | Signed split APK. |
| **`BlessedBible-<tag>-macos-universal.zip`** | macOS 11+ (Intel & Apple Silicon) | Universal (`x86_64` + `arm64`) app bundle. Ad-hoc signed. |
| **`BlessedBible-<tag>-macos.dmg`** | macOS 11+ (Intel & Apple Silicon) | Same universal build as a disk image with an `Applications` symlink. |
| **`BlessedBible-<tag>-ios-unsigned.zip`** | iOS | **Unsigned** app bundle for Apple device install. You must sign it with your own Apple Developer certificate and provisioning profile before installing on a device. |
| **`BlessedBible-<tag>-windows-x64.zip`** | Windows x64 | Unzip and run the app. Includes `libmpv-2.dll` for chapter audio. |
| **`BlessedBible-<tag>-linux-x64.tar.gz`** | Linux x64 | Extract and run the app. Needs GTK 3, SQLite 3 and a system libmpv (`libmpv2` or `mpv`). |
| **`SHA256SUMS.txt`** | All platforms | SHA-256 checksums for every artifact in the release. |

**Verify the checksums:** after you download the files, run `sha256sum -c SHA256SUMS.txt` (macOS: `shasum -a 256 -c SHA256SUMS.txt`) in the download folder. Windows has no `sha256sum`, so compare the output of `Get-FileHash <file> -Algorithm SHA256` with the value in `SHA256SUMS.txt`.

The Android APKs are signed with the project's upload key, so they install by sideload but are not Play Store uploads. The macOS build is **ad-hoc signed** (no Apple Developer ID), so Gatekeeper blocks it on first launch. The iOS archive is unsigned, so it needs Apple signing before a device installs it.

> **How to install (Android):** Download the APK for your device architecture, tap the downloaded file, and allow installation from your browser or file manager when prompted.
>
> **How to install (macOS):** Open the `.dmg` (or unzip the `.zip`), drag `Bible.app` into `Applications`, then right-click (or Control-click) `Bible.app` in `Applications` and choose **Open** the first time — Gatekeeper will warn that the developer cannot be verified; click **Open** to proceed. Subsequent launches work normally.
>
> **How to install (iOS):** The release contains an unsigned build only. Sign it with Xcode, Apple Configurator, or your own device management tool, using your Apple Developer certificate and a provisioning profile for `com.baraka.bibleapp`, before you install it on a device.
>
> **How to install (Windows / Linux):** Extract the archive and start the app. On Linux, make sure the GTK 3 runtime and libmpv (`sudo apt install libmpv2` or `mpv`) are installed.
>
> **Desktop audio limitation:** Windows and Linux play chapter audio only while the app is open. Background playback, the media notification and lock-screen controls are available on Android and iOS only. The Linux archive does not bundle libmpv, so chapter audio needs the system libmpv package.

---

## ✨ Flagship Features

### 📖 Distraction-Free Scripture Reading
- **King James Version (KJV)** with smooth, native scrolling, gesture navigation, and rapid chapter/verse selection.
- **Multi-Language Support**: The interface supports eight languages. Read comparative secondary translations side-by-side or per-verse.
- **Audio & Offline Bible**: High-performance local SQLite database — read anywhere without an internet connection or cellular data.

### 📜 Story of the Day & Gustave Doré Artwork
- **Daily Narrative Journey**: Featured Bible story presented daily on the Home screen, rotating predictably across a 500-story curated devotional collection.
- **Direct Reading**: 1-tap `[Read story]` action opens the narrative in `BibleStoryReaderScreen` with immediate scripture navigation.
- **Classical Doré Plates**: Embedded engraving plate previews by renowned artist Gustave Doré accompanying key historical accounts.

### 🔍 Built-In Biblical Concordance
- **Curated Theological Index**: Explore 32+ foundational biblical keywords (Grace, Faith, Love, Peace, Hope, Mercy, Salvation, Righteousness, Covenant, Spirit, etc.) with exact verified KJV occurrence counts and concise theological definitions.
- **Smart Filtering & Highlighting**: Filter results by Old Testament, New Testament, or thematic categories (*Salvation*, *Spiritual Life*, *Christian Walk*, *God & Spirit*). Matches are highlighted directly in the scripture text.

### 🖥️ macOS Desktop & Dual-Display Projector Mode
- **Native Universal macOS App:** Desktop-safe startup and keyboard navigation built for Intel and Apple Silicon Macs (`x86_64` + `arm64`).
- **Second-Display Projector Mode:** Route scripture directly to an external monitor or church projector with full-bleed (`F`), blackout (`B`), reference toggle (`R`), font sizing (`+`/`-`), arrow/space navigation, and non-trapping `Esc` recovery.

### 🔗 Smart Commentary Reference Linking & Cleanup
- **Abbreviated & Print Reference Linking:** Recognizes abbreviated book forms, print syntax (`ch. 7 v. 3`), comma-list verses, and fused OCR book spellings inline across commentary volumes and word studies.
- **Paragraph Reflow & Pack Deduplication:** Splits dense historical commentary blocks into readable paragraphs, caps study width on wide windows, and eliminates duplicate entries across bundled packs.

### 📚 Commentary Shelf & Historicist Volumes
- **Visual Library as a Shelf of Books**: Replaces flat lists with gorgeous volume covers featuring author imprints, spines, and scripture scope (*The Desire of Ages*, *Prophets and Kings*, *Patriarchs and Prophets*, *Daniel and the Revelation*).
- **2-Tap Chapter Navigation**: Tap any volume to view its title page, chapter index, and scope, with a canonical by-book index and fast search across authors and titles.
- **Refined Editorial Layout**: Verse pull-quote hero cards, 1-tap filter pills, and source tags. Settings allows switching to the classic layout at any time.
- **Prose Reflow & OCR Cleanup**: Reflows print hard-wraps, rejoins words broken across a line, repairs OCR-glued sentences, and drops zero-width and soft-hyphen noise. Verse pull-quote cards and the Story of the Day key verse render bold, underline, and tappable inline scripture links like the body text.

### 📤 Unified Share Suite, PDF Export & Gallery Save
- **Standardized Multi-Mode Sharing**: A single, elegant share modal across verses, daily inspiration, Bible stories, and commentary entries.
- **Typeset A4 PDF Export**: Export commentary and devotional stories as beautifully formatted, print-ready PDF documents with running heads, citations, and full multi-language font support.
- **Multi-Ratio Graphic Cards**: Create high-resolution share cards in **Portrait (4:5)**, **Square (1:1)**, and **Story (9:16)** formats with custom backdrops.
- **1-Tap Save to Gallery**: Save generated cards directly to the device's photo library on Android and iOS.
- **Formatted WhatsApp & Text Sharing**: Cleanly formatted clipboard exports with bold headers, italic citations, and stripped OCR/Strong's markers.

### 🌐 Full Multi-Language Localization
- **Eight interface languages** include English, Spanish (`Español`), French (`Français`), Italian (`Italiano`), Portuguese (`Português`), Romanian (`Română`), Swahili (`Kiswahili`), and Tagalog.
- **Complete Book Name Translation**: Bible book names follow the selected interface language everywhere — headers, book selectors, study tools, search, reading plans, and the plan reader's completion card.
- **Read in Context, Properly**: "Read in context" on the Verse of the Day, a commentary pull-quote, or a verse preview opens the plan-style chapter reader on the named chapter, with that verse accented and scrolled into view.

### 📅 Redesigned Reading Plans & Plan Reader
- **Streamlined Dashboard**: Date and reading streak hero at the top of your plans, keeping your daily goal front and center.
- **1-Tap Direct Reading**: Open today's assigned chapters with a single tap from the Study Page or Plans Library.
- **Segmented Reader**: Visual segmented progress bar for multi-passage days, "Up next" previews, and inline completion cards that mark your day done right in the reader.
- **Custom Plan Builder**: Create your own custom reading journeys tailored to your personal pace and schedule, and change the day count later without losing progress.
- **Completion Dates & Plan Streak**: Every finished day records the date it was read, so the plan page knows whether you read today and shows a consecutive-day streak. Catch-up dates the days it sweeps rather than claiming the whole plan was read today.
- **Honest Progress**: Day completion survives re-partitioning (style changes, pace changes, imports) because progress is keyed by passage content, not by day number.

### 🎧 Listen to Any Chapter
- **Tap the headphones in the reader**: streams the public-domain World English Bible narration for the chapter you are on (about 0.2–1 MB each). Android and iOS have **background audio playback**, a media notification, and lock-screen controls. Windows, Linux and macOS play audio while the app is open only; desktop builds have no background playback or media-key controls. On Linux, chapter audio also needs system libmpv installed. No narration files ship in the app, so the download stays small.
- **WEB on device from install**: the World English Bible text ships with the app (about 5 MB), so read-along works offline on a fresh install without downloading a translation.
- **Read along**: the text follows the narrated verse, steps aside the moment you scroll, and offers "Back to the playing verse". Verse timing is estimated from the text — tap the verse you hear to correct a chapter, and the correction is saved so you only fix a chapter once.
- **Verse-aware scrubber**: one tick per verse; tap to jump to a verse or drag to scrub, with the current verse named above the bar.
- **Built for listening**: continuous play (next chapter, or stop at the end of the book), a 15/30/45/60-minute sleep timer, 10-second skips, and 0.75×–2× speed.
- **Offline and resumable**: download a single chapter or a whole book (capped at 200 MB, oldest dropped first), clear downloads from the player or from **Settings → Storage**, and resume the last chapter from the **Continue listening** card on Home.

### 🎨 Dynamic Themes & Custom Typography
- **14 Hand-Crafted Visual Themes**: Light, Dark, Sepia, OLED black, Earth, Paperlike, and Claymorphic styles with live recoloring.
- **Daily Theme Shuffle**: Enjoy fresh aesthetics every day automatically, or lock in your favorite theme permanently.
- **Refined Reading Typography**: Premium typefaces designed for sustained reading comfort, including *Lora*, *Literata*, *EB Garamond*, *Bitter*, *Lexend*, and *Source Sans 3*, with adjustable sizing and line spacing.

### 🏷️ Personal Study Space & Enhanced Sharing
- **Study Page Layout Presets**: Instant toggle between **Full** (spacious cards) and **Half** (compact, 2 per row) study card layouts.
- **Dedicated Daily Cards**: Separate cards for **Word of the Day** (with instant dictionary lookup) and **Verse of the Day** (with archive browsing).
- **Visual Share Suite**: Generate beautiful high-resolution share cards (`ShareCard.story`, `ShareCard.verse`) with customizable backgrounds (dawn, dusk, artwork plates, gradients) or format text cleanly for WhatsApp and clipboard sharing.
- **Organized Bookmarks & Notes**: Group saved verses into customized folders or automatic smart collections by book and date.

### ☁️ Privacy-First & Cloud Sync
- **No Account Required**: The entire app functions completely offline without collecting personal data.
- **Optional Cloud Sync**: Sign in securely with Google or Apple via `blessed_account` to seamlessly sync your bookmarks, notes, reading plans, and streaks across multiple devices.

---

## 🛠️ Tech Stack & Architecture

- **Framework**: [Flutter](https://flutter.dev) (Dart 3.x)
- **State Management**: [Riverpod](https://riverpod.dev) with Notifier architecture
- **Local Storage**: Bundled SQLite database (`sqflite`), Git LFS data packs, and `shared_preferences`
- **Cloud & Sync**: Firebase Auth, Cloud Firestore (with strict security rules), Firebase App Check, and Crashlytics
- **Design Tokens**: Centralized token architecture (`AppPalette`, `TypeScale`, `Radii`, `Elevation`) ensuring consistent styling without raw magic values
- **CI/CD Pipeline**: GitHub Actions running automated formatting, static analysis (`--fatal-infos`), unit/widget tests, golden snapshots, Firestore rules tests, and Android debug builds on every PR. A `v*` tag runs the release workflow: signed Android split APKs, macOS, unsigned iOS, Windows and Linux builds with `SHA256SUMS.txt` checksums, published to GitHub Releases.

---

## 🚀 Developer Setup

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (pinned to **3.47.6** via `.fvmrc`, invoked via `fvm flutter`)
- Android Studio / Android SDK (Platform 34+)
- Xcode 15+ (for iOS and macOS builds)
- Git LFS (`git lfs install`)

### Clone and Run
```bash
# Clone repository with Git LFS
git clone https://github.com/wakilibaraka/BlessedBibleApp.git
cd BlessedBibleApp
git lfs pull

# Install dependencies with locked versions
fvm flutter pub get --enforce-lockfile

# Check formatting, static analysis, and tests
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze --fatal-infos
fvm flutter test

# Run app on connected device, desktop, or emulator
fvm flutter run

# Build the release APKs, one per CPU architecture
fvm flutter build apk --release --split-per-abi
# → build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
#   is published as BlessedBible-<tag>-arm64-v8a.apk

# Build the universal macOS release bundle
fvm flutter build macos --release
# → build/macos/Build/Products/Release/Bible.app
```

> `--target-platform android-arm64` alone still bundles the other architectures' plugin
> libraries, so build with `--split-per-abi` and ship the `arm64-v8a` split.

### Content Build Scripts
Database conversion and data processing tools reside in [`tool/`](tool/README.md).
See [`CONTRIBUTING.md`](CONTRIBUTING.md) for architectural guidelines and code standards, and [`CHANGELOG.md`](CHANGELOG.md) for version history.

---

## 🔒 License

Proprietary. The source code is made public for reference and personal study only; all rights reserved. See [`LICENSE`](LICENSE) for details.
