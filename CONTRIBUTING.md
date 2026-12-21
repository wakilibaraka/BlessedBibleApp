# Contributing: Project Rules & Workflow

## Toolchain & CI
- The Flutter version is pinned in `.fvmrc` (currently 3.44.9). With [FVM](https://fvm.app): `fvm install && fvm flutter ...`. Without FVM, install that version manually. `pubspec.lock` is resolved against it.
- CI (`.github/workflows/ci.yml`) runs on every PR and push to `main`: `dart format` check, `flutter analyze --fatal-infos` (strict modes, see `analysis_options.yaml`), `flutter test`, and an Android debug build. It uses stub Firebase config from `tool/ci/`, so it never needs real credentials.
- Run the same checks locally before pushing:
  `dart format lib test && flutter analyze && flutter test`

## Release Workflow

`.github/workflows/release.yml` builds and publishes the release for all supported platforms: Android APKs, macOS, unsigned iOS, Windows and Linux.

**Trigger:**
- Push a version tag `v<major>.<minor>.<patch>` (for example `v1.0.10`). The tag must point to a commit on `main`, and `pubspec.yaml` must have `version: <major>.<minor>.<patch>+<build>`.
- Or run the workflow by hand (`workflow_dispatch`) with an existing tag name on `main`. Set the optional `draft` input to `true` to upload the packages to a GitHub release draft instead of a published release.

**Jobs:** `package` builds the 5 platforms in a matrix and uploads one artifact per platform, `checksums` collects the files and writes `SHA256SUMS.txt`, and `publish` uploads them to the GitHub release for the tag (it creates the release if it does not exist).

**Artifact names:** `BlessedBible-<tag>-arm64-v8a.apk`, `BlessedBible-<tag>-armeabi-v7a.apk`, `BlessedBible-<tag>-x86_64.apk`, `BlessedBible-<tag>-macos-universal.zip`, `BlessedBible-<tag>-macos.dmg`, `BlessedBible-<tag>-ios-unsigned.zip`, `BlessedBible-<tag>-windows-x64.zip`, `BlessedBible-<tag>-linux-x64.tar.gz`, and `SHA256SUMS.txt` for the checksums.

**Secrets:** all of these are required in the `release` environment. The job fails with an error message if any is missing.
- `RELEASE_FIREBASE_OPTIONS`: raw `lib/firebase_options.dart`. It must contain both the Android and iOS options.
- `RELEASE_ANDROID_GOOGLE_SERVICES`: raw `android/app/google-services.json`.
- `RELEASE_IOS_GOOGLE_SERVICE_INFO`: raw `ios/Runner/GoogleService-Info.plist`. The iOS Xcode project always bundles this file, so the workflow requires the real file and has no placeholder fallback.
- `RELEASE_ANDROID_KEYSTORE_BASE64`, `RELEASE_ANDROID_STORE_PASSWORD`, `RELEASE_ANDROID_KEY_ALIAS`, and `RELEASE_ANDROID_KEY_PASSWORD`: the Android upload key.
- Desktop builds do not need Firebase credentials because cloud features are off on desktop. They use `tool/ci/firebase_options_stub.dart`.
- The `publish` job uses the `release-publish` environment and needs permission to write releases with `GH_TOKEN` (`contents: write`).

**iOS note:** the iOS archive is **unsigned** (`flutter build ios --release --no-codesign`). Users must sign it with Apple Developer credentials before a device installs it.

**Desktop audio limitation:** Windows and Linux play chapter audio with `just_audio_media_kit` and `media_kit`. Audio plays only while the app is open: background playback, media notifications and lock-screen controls exist on Android and iOS only. The Linux job installs `libmpv-dev` and `mpv` to build, but the Linux archive does not bundle libmpv, so Linux users must install a system libmpv package (`libmpv2` or `mpv`). The Windows zip bundles `libmpv-2.dll` through `media_kit_libs_windows_audio`.

**macOS note:** the macOS build is ad-hoc signed.

## 1. Always Verify Build Before Done
After making ANY code change, before reporting a task or prompt as complete, the agent/developer MUST:
1. Run `flutter analyze` and confirm zero errors (fix any errors found).
2. Confirm the project compiles cleanly and hot-reloads without build errors.
3. Verify the specific feature changed actually works, and that existing screens (Home, Read, Search, Study, Settings) and navigation are not broken.

Only report a task as complete once the build is green and nothing is broken.

## 2. Commit After Every Green Build
- Immediately after verifying a build is green (`flutter analyze` zero errors + clean compile), commit the changes to git.
- Keep commits atomic, clean, and descriptive of the feature or refactor accomplished.
- This prevents regressions and protects working states from getting lost.

## Layout & Symmetry
- SYMMETRY IS DEFAULT. Unless I explicitly say otherwise, all layouts must be mathematically balanced: split space into clean halves, thirds, or quarters. Elements in a row must share one level baseline (identical vertical centers). Side elements must have equal insets from their screen edges. Paired buttons must be equal size and evenly spaced. Never leave lopsided margins, uneven gaps, or misaligned baselines.
- When laying out any new row, group, or set of controls, choose halves / thirds / quarters proportions by default and align to a shared grid.

## UI Change Preservation
- PRESERVE, DON'T OVERWRITE. When I request a change to existing UI or system behavior, do NOT silently replace the old behavior. First judge whether the change is SIGNIFICANT (a layout mode, scroll behavior, navigation flow, view style, or any behavior a user might prefer the old version of) or MINOR (a small spacing, color, label, or one-off fix).
- For SIGNIFICANT changes: preserve the previous behavior as a user-selectable option. If a related setting already exists (e.g. a Reading View, Navigation Depth, or Font setting), ADD the new choice to that existing setting automatically. If no related setting exists, ASK me: "Do you want a setting to toggle between the old and new version?" before proceeding. Default the setting to whichever version I indicated I prefer.
- For MINOR changes: just make the change; no toggle needed.
- NEVER completely rewrite or delete existing UI/system behavior in a way that makes the old version unrecoverable without a toggle or my explicit approval. When in doubt, ask before destroying the old behavior.
- Group related toggles under their logical Settings section (Reading, Navigation, Typography, etc.) rather than scattering them, to keep Settings clean.

## Build Verification (Mandatory)

- BUILD IS THE REAL TEST, NOT ANALYZE. `flutter analyze` passing does NOT mean the app compiles. Multiple changes have passed analyze while `flutter build` failed (invalid API usage like EdgeInsets.bottom / wrong widget parameters, Gradle/Android config like core library desugaring, WidgetRef vs BuildContext). analyze checks Dart lint/types; the build catches real compile + platform errors that analyze misses.
- NEVER report a task as done, and NEVER commit, without running an ACTUAL BUILD for the target and confirming it succeeds. Run BOTH:
  1. `flutter analyze` (must be ZERO errors), AND
  2. `flutter build apk --debug` (or the iOS simulator build) — must complete; paste the "✓ Built ..." line as proof.
- If the build fails, fix it and re-run before committing. Do not claim success based on analyze alone.
- When using invalid or uncertain Flutter/Dart APIs, verify the constructor/parameter names against the real Flutter API before writing them — do not invent parameter names (e.g. EdgeInsets uses .only/.all/.symmetric/.fromLTRB, not .bottom; TextButton.icon uses icon:/label:/onPressed:, not onIcon:).

## Do Not Block the Task Queue
- NEVER leave a persistent `flutter run` running at the end of a task — it stays alive for hot reload and BLOCKS the task queue, holding up queued messages.
- Verify with `flutter analyze` and `flutter build` (which self-terminate), not a long-lived `flutter run`.
- If you must run the app, terminate the session promptly or run it detached/backgrounded; never leave it holding the queue.
- If a `flutter run` is active and blocking, terminate it before the next task.

## Backup & Restore Points (Mandatory)

- **Commit after every VERIFIED-WORKING change**: The moment a change passes `flutter analyze` (0 errors) + `flutter build apk --debug` (✓ Built) AND is confirmed working, run: `git add -A && git commit -m "WORKING: <short description>"`.
- **Create a restore point at least every 3 edits**: After roughly every 3 file edits (or before starting any risky/multi-file change), commit the current state — even if mid-feature — with `git commit -m "checkpoint: <what's in progress>"`. This guarantees a rollback point at most 3 edits back.
- **Checkpoint before major changes**: Before any change described as “major,” “refactor,” “unify,” “rework,” or touching 2+ screens/providers: commit a checkpoint FIRST (`git commit -m "checkpoint before <change>"`) so the pre-change state is recoverable.
- **No stray scratch files**: Never leave stray scratch files (`*.py`, `*.patch`, `*.txt` diffs) in the repo — delete them before committing.
- **Mandatory Policy**: These backup & restore point rules are strictly mandatory, not optional.

## Riverpod / State
- Never modify a provider (`.notifier.method()`, `.state = ...`) during build, initState, didChangeDependencies, didUpdateWidget, dispose, or inside a builder body. Only modify providers inside user callbacks (onTap/onPressed/onLongPress/gestures) or deferred via addPostFrameCallback/Future. This causes the 'Tried to modify a provider while the widget tree was building' crash.
