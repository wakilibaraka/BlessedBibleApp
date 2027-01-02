# Phase 6 device test checklist

Use this on a real phone before each release. Tick each box. If something
fails, write down the phone, the theme and the language, and take a
screenshot.

## 0. Get the latest build onto your phone

Open the Terminal app on your Mac and paste these lines one at a time:

```
cd "/Users/baraka/Desktop/Blessed Bible"
git checkout main
git pull
flutter pub get
flutter run --release
```

`flutter run --release` asks which device to use if more than one is
connected. Type the number next to your phone and press Enter.

Test on at least: one small Android phone (about 5.5 inch), one large
Android phone, and one iPhone if you have one.

## 1. First launch (onboarding)

Uninstall the app first so you see onboarding again.

- [ ] The language step shows English, Français, Italiano, Română, Kiswahili, Tagalog.
- [ ] Choosing Français switches every following step to French at once.
- [ ] The Bible step suggests the Bible that matches the chosen language.
- [ ] The comfort step changes the page color and text size live.
- [ ] The reminder step only asks for notification permission after you turn the reminder on.
- [ ] The account step works offline: "Skip" goes straight into the app.
- [ ] Close the app on step 3 (swipe it away), reopen it: it resumes on step 3.

## 2. Languages

Repeat quickly for French, Swahili and Tagalog (Settings → Language).

- [ ] Every screen you open is in that language (Home, Read, Study, Plans, Your Space, Settings).
- [ ] No text is cut off with "…" where it should fit, and no yellow/black overflow stripes appear.
- [ ] A daily reminder notification arrives in that language (set it 2 minutes ahead to test).
- [ ] The home-screen widget shows its labels in that language (Android).

## 3. Themes

Settings → Appearance. Check Light, Sepia, Dark, OLED Dark, Dawn, Dusk and one more.

- [ ] Text is easy to read on every screen, including buttons on the gold accent.
- [ ] Card borders and dividers are visible but subtle.
- [ ] Sheets and dialogs have a dimmed background behind them.

## 4. Accessibility

Turn these on in the phone's settings, one at a time, then use the app for a minute.

**Largest text size** (Android: Settings → Display → Font size, maximum; iPhone: Settings → Accessibility → Display & Text Size → Larger Text, maximum)
- [ ] Onboarding, Settings, Plans and Read show all text without overlapping.
- [ ] Buttons grow with the text instead of clipping it.

**Screen reader** (Android: TalkBack; iPhone: VoiceOver)
- [ ] Every button on the bottom bar and top bar is read with a name, not "button" alone.
- [ ] In Read, double-tap-and-hold (or the actions menu) on a verse opens verse actions.
- [ ] In Your Space → Notes, each note has a delete button that is read aloud.
- [ ] Theme swatches and highlight colors are read by name.

**Remove animations** (Android: Settings → Accessibility → Remove animations; iPhone: Accessibility → Motion → Reduce Motion)
- [ ] Page changes jump instead of sliding; the background glow stops moving.
- [ ] Finishing a plan day shows the message without confetti.

**Increase contrast / Reduce transparency** (iPhone: Accessibility → Display & Text Size; Android: High contrast text)
- [ ] Frosted glass bars become solid.

## 5. Consistency

- [ ] Turn on airplane mode and open Commentary and Bible Stories: a friendly "Something went wrong" message with "Try again" appears, never technical error text.
- [ ] Deleting a bookmark or highlight shows "Undo" and Undo brings it back.
- [ ] Deleting a folder or your account asks you to confirm first.
- [ ] Buttons and titles use sentence case ("Save note", not "Save Note").

## 6. Sign-in and sync

Run this on a **release build installed from the Play internal track**, not a
debug build: the Play-signed app uses a different signing key, which is the
usual reason Google sign-in works in testing and fails for users. Setup:
`docs/ANDROID_SIGNIN_SETUP.md`.

- [ ] Sign in with Google from Your Space → account menu. Name and photo show.
- [ ] Close and reopen the app: still signed in. Restart the phone: still signed in.
- [ ] Add a bookmark, a highlight and a note. Check they appear on a second phone after sign-in.
- [ ] **Reinstall:** uninstall, install again from Play. If a "Welcome back" prompt appears, tap Sign in; otherwise sign in from onboarding. Bookmarks, highlights, notes, plans and reading days return.
- [ ] Reinstall, tap **Not now** on the prompt, relaunch: no prompt again.
- [ ] Sign out (keep data on device), relaunch: no "Welcome back" prompt.
- [ ] Airplane mode: the app opens, existing data is readable, edits made offline sync after reconnecting.
- [ ] Airplane mode: tapping Sign in shows "No internet connection", not technical text.
- [ ] Dismiss the Google account picker: nothing breaks, no error shown.
- [ ] Sign in with a second Google account on a device that has the first account's data: the merge / start-fresh question appears.
- [ ] Delete account: asks to confirm, re-prompts Google, then the app is signed out and empty. Signing in again starts a fresh account (the old data is gone).

## 7. Deferred live checks

These changes are on `main` but were not checked on a phone yet. Do them later.

Last checkpoint (SM-S906B, Android 16, release build): checked Home, Read tab
and verse selection, compact commentary sheet header and John 2:1 entry, Study
tab, Surprise Me casting lots (opened Revelation 16:1), Word Study tab and
missing Strong's pack hint, Appearance Theme Extras (rotation off, Shuffle
button), and the compact commentary speaker. The speaker tap was closing the
screen because the Android helper `finish()` collided with `Activity.finish()`;
after renaming it, the button changes to "Stop reading aloud" and the app stays
open. Still open: study hub speaker and iOS/macOS speech, compact Listen sheet,
audio download pause/resume/cancel, Home player sizes, Today bell,
cross-references empty state, remaining navigation buttons, and reduced
motion/theme colours.

Stress checkpoint (SM-S906B, Android 16, release build): on Revelation 17:3
compact commentary, checked tab switching, Word Study verse link (Re 12:6, 14),
Concordance + Back, Bookmark/Remove, Report copy, Share text/image sheet,
"Get it" translation picker, Listen/Stop, expanded hub filters, and starting TTS
then switching to Word Study. All worked without a freeze or log error. The
Revelation 17 ANR did not reproduce in repeated tries. Found and fixed a separate
freeze source: the JFB pack had CCEL footnotes/indexes appendixed to Rev 22:1
(9.2M chars) and Rev 22:21 (1.3M chars); the builder now rejects back matter and
the pack entries are cleaned. Not retested on phone after the clean install
because the wireless adb connection dropped; share image/PDF and the expanded
hub speaker still need a final live check.

Livecheck checkpoint (SM-S906B, Android 16, release build): checked Screen
rotation in Settings (Auto, Portrait, Landscape rotate the app and the choice
persists), the chapter title opening chapter-only commentary, the lean verse
sheet with Copy, Bookmark and Share (no maximize button), the speaker beside
the source title, and the share sheet's pinned Text, Image and PDF actions.
The wireless adb device and the camera app interrupted a few checks; the UI was
left on Auto and the phone passed the spot checks it completed.

Commentary stability checkpoint (SM-S906B, Android 16, release build): on the
Revelation 17 read page, word-study-only verses 2 and 5 show the pen-commentary
icon and open Word study, while verses 1 and 4 open Commentary. The verse 1
sheet had Close, 1 entry, Bookmark and Share (no Copy), with Revelation 17:1 and
Tap to read in context on the same line. Checked bookmark on/off, repeated tab
switching with scrolling, TTS Listen/Stop, Share sheet Text/Image/PDF modes,
read-in-context and back, the white "No commentary yet" empty state on verse
17:2, and the hub through the verse context menu. An 8-cycle stress loop took
14 s with no ANR, crash or Flutter error. Share Image/PDF save and external
share were not sent to another app.

- [ ] **Casting lots animation** ("Surprise me" on Today, or the cast-lots button): the die spins and settles in under a second, the ripple fades, then the dialog closes and opens the verse. Colours follow the active theme on Light, Sepia, Dark and one 3D Pop theme. With Remove animations on, the die stays still and the label shows at once.
- [ ] **Compact Listen sheet**: opens at about 62% of the screen, drags between half and three quarters, and the content scrolls inside. "When a chapter ends" is one row of three buttons.
- [ ] **Audio downloads**: pause, resume and cancel work for one chapter and for a whole book; a paused chapter starts again from the start on resume.
- [ ] **Home player sizes** (Settings → General → Home player): small, medium and large cards look right, and the Done pill sits at the bottom of page selection.
- [ ] **Commentary read-aloud** (speaker button on a commentary card, in the compact sheet and in the study hub): tapping it reads the entry aloud instead of crashing; tapping again stops. Check Android (text-to-speech), iOS and macOS. If no voice is installed, a friendly "voice unavailable" message appears.
- [ ] **Today bell** (top right): scrolls down to the Daily Reminders card; it no longer shows a "coming soon" message.
- [ ] **Cross-references empty state**: a verse with no references says "No cross-references found for this verse." without the old "after the next update" line.
- [ ] **Surprise Me**: from the Study tab FAB and from Today → Quick Actions, the casting lots animation plays and opens the same study hub for a random commented verse; no dead tap when there is no data.
- [ ] **Navigation buttons**: tap every bottom dock tab and FAB (Home → Settings, Read → hide/show nav, Search → search settings, Study → Surprise Me, Settings → back), the Today quick actions (Read, Surprise Me, Reading Plan, Your Space), and the commentary sheet header (close, bookmark, expand, "Tap to read in context"). Every button should do one clear thing and none should crash.

## When you are done

Tell Claude which boxes failed (or "all passed"), with the phone model,
theme and language for each failure.
