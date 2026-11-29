# Reading Plans UI/Logic Handover

**Date:** 2026-11-29  
**Branch at handoff:** `fix/audio-audit` (worktree `/Users/baraka/BlessedBibleApp`)  
**Base:** `origin/main` @ `a6a80de` (0 ahead / 0 behind at verification time)  
**Mission:** refine reading plans UI and logic to be better than top 3 Bible apps

This document is for the next AI agent. It describes what landed, what was verified, what is intentionally still pending/risky, and the exact commands to continue safely.

## Current status (verified before this handoff)

Gates are green on the current working tree state:

- `fvm dart format --output=none --set-exit-if-changed lib test` → **274 files, 0 changed** (exit 0)
- `fvm flutter analyze --fatal-infos` → **No issues found** (exit 0)
- `fvm flutter test` → **493 passed, 2 skipped, 0 failed** (exit 0)

Narrow-phone plans tests specifically:

- `fvm flutter test test/plans_narrow_phone_test.dart test/plans_flow_narrow_phone_test.dart` → **26 passed, 0 failed**

Nothing was committed/pushed/PR'd as part of the verification runs; commit/push is a separate explicit user action.

## What this mission accomplished

### 1) Realistic narrow-phone typography harness (the main blocker)

**Problem:** `AppTheme.lightTheme(n)` takes the *base body font size*, not a text scale. The narrow plans tests previously passed `1.0`, which rendered text at ~1px. Overflows were invisible; the tests were not proving real typography.

**Fix (test harness):**
- `test/plans_narrow_phone_test.dart` and `test/plans_flow_narrow_phone_test.dart` now set `_baseFontSize = 16.0`.
- 1.0 / 1.3 coverage is driven by `MediaQuery.copyWith(textScaler: TextScaler.linear(textScale))`, not by the theme argument.
- The comment in both files records the nuance: the app ships `14.0` in `lib/main.dart`, so `16.0` base is deliberately stricter than production; with 1.3x textScaler the body reaches ~20.8px. Passing at 16px base gives headroom over the shipped 14px app.

### 2) Narrow-phone test coverage added/retained

**`test/plans_narrow_phone_test.dart` (existing file, assertions kept):** covers plans library Reading tab (search/chips/cards fit, Start reachable below fold, catalogue scroll clean, empty My Plans, active plan Read buttons tappable, My Plans tab labels clipped check), plan detail page (title/Ends date/day rows fit, catch-up actions reachable below fold, no truncation of long passage lines).

**`test/plans_flow_narrow_phone_test.dart` (new file):** covers surfaces reached from Reading:
- **Let's Read sheet**: long chapter-length verse, confirm action reachable after scrolling, confirm closes sheet and shows hint when no plan active.
- **Books → custom plan builder**: Genesis preset opens builder, prefilled name, duration slider / 30-day chip reachable, rest-day chips reachable, "Generate & save plan →" reachable and tappable; builder unmount drains bible load to avoid disposed-container errors.
- **Journey map**: week 2 path with read/milestone/today treatments, node labels on screen, day 14 scroll clean.
- **Node captions**: every caption <= 50dp tall, inside right edge, and does not geometrically overlap any node circle.
- **Plan settings sheet**: Scheduled/Flexible both on screen; "Restart from day 1…" reachable by scrolling.
- Default-size smoke test for sheet/builder/map.

All tests use `takeException()` after every pump, viewport geometry checks, and `RenderParagraph.didExceedMaxLines`/meaning-hiding truncation checks where applicable.

### 3) Widget/layout defects fixed

| File | Defect | Fix |
|---|---|---|
| `lib/ui/widgets/study_v2_widgets.dart` | `ListTile` inside decorated `V2Card` caused Flutter debug assertion ("background color or ink splashes may be invisible") on builder/settings surfaces. | Non-textured `V2Card` child wrapped in `Material(type: MaterialType.transparency)`. |
| `lib/ui/screens/reading_plan_detail_v2_screen.dart` | Plan settings sheet had same ListTile/ink assertion risk. | Sheet column wrapped in `Material(type: MaterialType.transparency)`. |
| `lib/ui/screens/reading_plan_detail_v2_screen.dart` | Plan progress row (day counter + status chip) overflowed at narrow/large text. | Progress `Row` changed to `Wrap` with a 140dp `SizedBox` bar; chip drops below instead of clipping. |
| `lib/ui/screens/reading_plan_detail_v2_screen.dart` | Day row summary could be clipped. | Removed `maxLines: 1` constraint where meaning was hidden (kept layout safe). |
| `lib/ui/widgets/plans_library_widgets.dart` | Hero header row overflowed when progress/date/link competed at realistic font size. | Date `Expanded(flex: 2)`, progress link `Flexible` with ellipsized label. |
| `lib/ui/screens/plans_library_screen.dart` | Library body column overflowed (hero + Today card + tabs) at 320×568/realistic text. | Top body section wrapped in `Flexible(fit: FlexFit.loose)` + `SingleChildScrollView`; tabs/list remain in `Expanded`. |
| `lib/ui/screens/plans_library_screen.dart` | Library card percent label caused row overflow. | Percent `Text` wrapped in `Flexible` (maxLines 1, ellipsis). |
| `lib/ui/screens/plans_library_screen.dart` | "Let's Read" sheet confirm action could be below fold with long verse. | Sheet body wrapped in `SingleChildScrollView`. |
| `lib/ui/screens/journey_map_screen.dart` | Node captions were laid out inside the 80dp circle; long titles painted over nodes. | Caption moved to a 120dp, 2-line-clamped box under the circle (`maxLines: 2`, `overflow: ellipsis`), never inside node bounds. |

### 4) Other accumulated work in this worktree (not all authored in this pass)

The worktree also contains audio/plans/l10n changes already present before this handoff pass (audio audit/provider/timing tests, plan read action behavior, plan detail/library refinements, l10n updates). They are part of the current dirty tree and passed the full suite above. Review `git status --short` and `git diff --stat` before committing.

## Behavior that must remain unchanged

- Catalogue filter behavior.
- One-tap Read behavior.
- Honest read/scheduled dates.
- Flexible-plan no-date rule.
- Ends date display.
- Plan creation through the builder.

## Known gaps / honest pending work

1. **Harness base is 16px, app ships 14px.** This is intentionally stricter (more headroom), not identical. If you want exact-production-base coverage, add a parallel run or change `_baseFontSize` to `14.0` and re-verify — but do it deliberately; 14px may hide issues that 16px catches. Do not loosen assertions.
2. **Only plans surfaces covered by these two narrow files are hardened.** Other phone-sized surfaces outside plans (audio, settings, read screen, home, etc.) are not covered by this specific mission.
3. **Builder/Books entry point coverage is functional, not exhaustive.** The test opens Genesis preset and verifies key controls; it does not exercise every preset, every validation error, or every save path under narrow layout.
4. **Journey map coverage uses `chronological_1yr` fixture state.** It proves layout/caption/treatment behavior for that state; it does not enumerate every plan's every week.
5. **No screenshot/browser visual review was run.** Verification is widget-test/layout/assertion based. Visual polish review on a real device/emulator is still useful.
6. **The full dirty worktree includes unrelated-in-scope accumulated changes** (audio, l10n, plan logic). A careful commit message / PR description should separate concerns if these are landed together.

## How to continue safely

Follow `AGENTS.md` / `CLAUDE.md` exactly:

```bash
git fetch origin
git rev-list --left-right --count origin/main...HEAD   # left must be 0 before starting
# if behind: rebase onto origin/main, re-run gates

fvm flutter pub get --enforce-lockfile
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze --fatal-infos
fvm flutter test
```

Useful focused checks during plans UI work:

```bash
fvm flutter test test/plans_narrow_phone_test.dart test/plans_flow_narrow_phone_test.dart
fvm flutter test test/plans_library_test.dart test/reading_plan_detail_test.dart test/plans_read_action_test.dart
```

## Suggested next steps for another agent

1. **Reconfirm baseline on latest `origin/main`** before any new edits (AGENTS.md rule).
2. **Decide commit strategy:** the worktree currently contains audio + plans + l10n + tests. Either commit as coherent logical commits or one well-described commit, but do not include agent junk (`.agents/`, `.claude/`, `.cursor/`, `.opencode/`, `ponytail-AGENTS.md`).
3. **If pushing directly to main was requested:** only do it with explicit user confirmation and green gates; otherwise prefer the AGENTS.md short-lived branch + PR flow.
4. **Optional hardening:** add a 14px-base assertion pass (or duplicate run) if you want exact shipped-base proof in addition to the stricter 16px headroom pass; keep assertions intact.
5. **Optional visual QA:** run on iPhone SE-size emulator/device and inspect Reading tab, Let's Read sheet with long verse, builder, journey map captions, plan settings sheet at large text/accessibility settings.

## Files most relevant to this mission

- `test/plans_narrow_phone_test.dart`
- `test/plans_flow_narrow_phone_test.dart`
- `lib/ui/screens/plans_library_screen.dart`
- `lib/ui/widgets/plans_library_widgets.dart`
- `lib/ui/screens/reading_plan_detail_v2_screen.dart`
- `lib/ui/screens/journey_map_screen.dart`
- `lib/ui/widgets/study_v2_widgets.dart`
- `lib/theme/app_theme.dart` (theme base font size behavior)
- `lib/main.dart` (ships 14.0 base)

## Reporting checklist for the next agent

When you finish, report:
- exact base/font-scaler strategy used and why
- every defect found/fixed with file + line
- tests added/updated and what they assert
- gate commands run and exact outcomes
- what remains unverified (real device, exact 14px base, surfaces outside scope)
- git status / commit / push state (never claim pushed if not pushed)
