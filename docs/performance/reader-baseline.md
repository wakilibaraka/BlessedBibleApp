# Reader profile baseline

Flutter 3.47.6, profile build, harness ed4a0ac. Each row is one scripted interaction. Action time includes scripted waits. Startup starts at Dart app entry with onboarding completed and ends when Genesis text is hit-testable. The separate process launch probe is reported below. Display presentation and physical touch latency were outside the probe.

UI and raster triples are mean / nearest-rank p90 / worst milliseconds. Over-budget counts frames whose longer stage exceeded the specified budget. These counts do not measure compositor drops. Peak RSS is process memory sampled every 100 ms. Flutter batches frame timings, so adjacent actions may contribute samples.

## macos profile

Frame budget used for comparison: 16.67 ms.

| Scenario | Action ms | Frames | UI ms | Raster ms | Over budget | Peak MiB |
|---|---:|---:|---:|---:|---:|---:|
| dart_entry_to_visible_genesis | 340 | 80 | 0.89 / 0.52 / 21.20 | 1.70 / 1.50 / 37.41 | 3 | 299.0 |
| verse_selection | 5368 | 137 | 0.57 / 0.55 / 16.76 | 2.25 / 5.66 / 11.69 | 1 | 417.2 |
| font_size_changes | 455 | 91 | 0.59 / 0.28 / 11.23 | 1.46 / 1.88 / 7.81 | 0 | 419.0 |
| share_sheet | 1504 | 154 | 0.30 / 0.40 / 2.48 | 1.59 / 2.60 / 3.29 | 0 | 586.3 |
| genesis_scroll | 1084 | 126 | 0.41 / 0.54 / 0.73 | 2.37 / 2.77 / 4.47 | 0 | 500.1 |
| psalm_119_scroll | 1079 | 133 | 0.49 / 0.77 / 1.24 | 2.18 / 2.55 / 2.97 | 0 | 500.9 |
| ten_chapter_swipes | 13379 | 864 | 0.70 / 0.72 / 17.46 | 2.09 / 3.59 / 7.66 | 1 | 526.0 |
| theme_automatic | 1242 | 140 | 3.52 / 12.68 / 20.44 | 2.29 / 3.10 / 7.88 | 4 | 552.7 |
| theme_light | 1265 | 141 | 3.45 / 12.55 / 21.66 | 2.08 / 3.18 / 4.39 | 1 | 585.1 |
| theme_dark | 1327 | 134 | 3.47 / 14.30 / 22.08 | 2.10 / 3.47 / 4.15 | 1 | 605.3 |
| theme_sepia | 1309 | 128 | 3.48 / 14.57 / 20.10 | 2.02 / 3.19 / 6.75 | 2 | 608.6 |
| theme_oled | 1331 | 134 | 3.43 / 14.90 / 16.18 | 1.86 / 2.72 / 8.50 | 0 | 626.4 |
| theme_dawn | 1329 | 134 | 3.42 / 14.64 / 19.81 | 1.88 / 2.68 / 3.80 | 2 | 626.7 |
| theme_dusk | 1321 | 129 | 3.34 / 14.59 / 15.35 | 1.19 / 1.39 / 5.62 | 0 | 633.0 |
| theme_fresh | 1256 | 131 | 3.27 / 13.32 / 16.73 | 1.04 / 1.29 / 3.49 | 1 | 630.5 |
| theme_lilies | 1285 | 137 | 3.49 / 14.03 / 16.23 | 1.12 / 1.39 / 8.77 | 0 | 583.2 |
| theme_roses | 1282 | 139 | 3.52 / 13.00 / 22.24 | 1.50 / 2.27 / 3.33 | 5 | 588.4 |
| theme_olives | 1267 | 138 | 3.26 / 12.50 / 18.41 | 1.37 / 2.18 / 3.40 | 3 | 585.1 |
| theme_priestlyPurple | 1297 | 141 | 3.43 / 12.38 / 22.14 | 1.79 / 2.70 / 3.59 | 7 | 593.5 |
| theme_galileeBlue | 1260 | 137 | 3.47 / 12.57 / 21.13 | 1.64 / 2.55 / 7.96 | 5 | 599.7 |
| theme_scarletRed | 1243 | 133 | 3.70 / 12.82 / 23.00 | 1.39 / 2.21 / 3.66 | 5 | 609.4 |
| surface_earth | 1085 | 133 | 0.62 / 0.88 / 1.87 | 2.63 / 3.50 / 3.75 | 0 | 598.2 |
| surface_heaven | 1276 | 137 | 3.39 / 12.83 / 21.69 | 1.68 / 2.76 / 3.63 | 8 | 613.1 |
| surface_paperlike | 1267 | 131 | 3.64 / 13.59 / 20.19 | 10.43 / 12.30 / 12.76 | 7 | 626.1 |
| surface_claymorphic | 1259 | 129 | 3.60 / 15.35 / 19.50 | 2.69 / 3.45 / 12.28 | 7 | 632.1 |
| commentary_hub | 3071 | 245 | 0.31 / 0.38 / 9.71 | 2.52 / 6.41 / 25.83 | 2 | 619.7 |
| concordance_grace | 1572 | 161 | 0.46 / 0.53 / 12.61 | 3.88 / 7.33 / 14.98 | 0 | 596.4 |
| study_tab | 752 | 112 | 0.44 / 0.55 / 11.38 | 8.27 / 9.60 / 10.76 | 0 | 599.4 |
| plans_library | 1623 | 157 | 0.42 / 0.47 / 10.88 | 7.43 / 9.79 / 16.00 | 0 | 621.8 |
| audio_sheet | 2851 | 235 | 0.44 / 0.66 / 8.03 | 8.39 / 9.53 / 41.90 | 1 | 614.3 |
| audio_follow_toggle | 752 | 112 | 0.29 / 0.41 / 0.70 | 8.85 / 9.31 / 10.21 | 0 | 614.1 |
| idle_home | 10002 | 665 | 0.28 / 0.32 / 2.10 | 1.08 / 1.22 / 2.44 | 0 | 615.1 |
| idle_read | 10003 | 665 | 0.27 / 0.31 / 1.00 | 1.90 / 2.26 / 4.34 | 0 | 500.1 |
| projector_open_key_close | 1592 | 96 | 0.82 / 0.42 / 20.47 | 3.98 / 8.90 / 14.46 | 2 | 523.3 |
| inline_commentary | 5733 | 133 | 0.65 / 0.66 / 20.47 | 1.79 / 2.05 / 8.89 | 1 | 467.7 |
| commentary_scroll | 4823 | 356 | 0.42 / 0.49 / 11.64 | 1.77 / 4.15 / 8.53 | 0 | 636.2 |
| story_plate_thumbnails | 4811 | 355 | 0.42 / 0.57 / 8.75 | 1.84 / 4.27 / 8.32 | 0 | 571.2 |
| reader_five_minute_residency | 300003 | 18064 | 0.50 / 0.63 / 17.02 | 3.23 / 4.12 / 19.28 | 2 | 569.2 |

## android profile

Frame budget used for comparison: 8.33 ms.

| Scenario | Action ms | Frames | UI ms | Raster ms | Over budget | Peak MiB |
|---|---:|---:|---:|---:|---:|---:|
| dart_entry_to_visible_genesis | 2224 | 171 | 3.07 / 4.01 / 103.36 | 7.18 / 9.75 / 451.97 | 36 | 453.8 |
| verse_selection | 1508 | 130 | 3.39 / 5.72 / 57.21 | 15.39 / 21.98 / 279.30 | 96 | 536.6 |
| font_size_changes | 456 | 99 | 3.40 / 2.80 / 75.67 | 10.59 / 17.98 / 26.99 | 70 | 468.9 |
| share_sheet | 1506 | 223 | 57.21 / 2.50 / 12409.55 | 9.49 / 11.44 / 39.64 | 164 | 437.3 |
| genesis_scroll | 1024 | 196 | 1.43 / 2.17 / 6.12 | 7.86 / 10.16 / 18.13 | 95 | 369.7 |
| psalm_119_scroll | 1033 | 217 | 1.38 / 1.98 / 9.01 | 5.60 / 10.00 / 17.10 | 39 | 374.9 |
| ten_chapter_swipes | 7878 | 710 | 2.42 / 2.66 / 45.37 | 6.54 / 10.07 / 46.43 | 191 | 516.6 |
| theme_automatic | 1541 | 235 | 2.92 / 4.32 / 33.50 | 4.56 / 6.24 / 10.15 | 22 | 524.8 |
| theme_light | 1532 | 233 | 3.00 / 4.18 / 38.78 | 4.81 / 5.90 / 14.05 | 21 | 462.6 |
| theme_dark | 1534 | 230 | 2.99 / 3.87 / 38.53 | 4.54 / 5.95 / 10.03 | 15 | 462.9 |
| theme_sepia | 1587 | 222 | 3.29 / 4.08 / 43.01 | 4.98 / 7.06 / 11.51 | 25 | 466.5 |
| theme_oled | 1568 | 225 | 3.08 / 4.11 / 43.98 | 4.28 / 6.08 / 10.40 | 21 | 457.7 |
| theme_dawn | 1556 | 237 | 2.96 / 3.81 / 41.34 | 4.56 / 6.49 / 12.53 | 23 | 469.4 |
| theme_dusk | 1592 | 237 | 3.02 / 3.75 / 42.51 | 4.77 / 6.60 / 12.71 | 21 | 471.2 |
| theme_fresh | 1565 | 229 | 2.95 / 3.28 / 39.65 | 4.72 / 6.24 / 10.20 | 19 | 462.9 |
| theme_lilies | 1570 | 237 | 2.85 / 3.15 / 39.09 | 4.43 / 5.64 / 11.79 | 16 | 473.8 |
| theme_roses | 1544 | 230 | 3.02 / 3.87 / 39.30 | 4.55 / 6.10 / 11.22 | 26 | 475.3 |
| theme_olives | 1572 | 229 | 3.02 / 3.83 / 37.39 | 4.46 / 7.61 / 14.01 | 28 | 467.3 |
| theme_priestlyPurple | 1535 | 235 | 3.08 / 4.01 / 37.32 | 4.40 / 7.85 / 11.66 | 32 | 475.8 |
| theme_galileeBlue | 1513 | 223 | 3.11 / 4.17 / 37.95 | 4.84 / 6.94 / 44.43 | 28 | 478.8 |
| theme_scarletRed | 1519 | 239 | 2.96 / 3.42 / 43.13 | 4.59 / 7.81 / 51.25 | 31 | 469.1 |
| surface_earth | 1023 | 244 | 1.12 / 1.36 / 3.79 | 4.61 / 5.59 / 34.46 | 1 | 465.1 |
| surface_heaven | 1519 | 240 | 2.74 / 3.61 / 32.80 | 4.33 / 5.70 / 29.90 | 29 | 470.1 |
| surface_paperlike | 1526 | 207 | 3.13 / 3.85 / 59.44 | 9.67 / 10.40 / 45.73 | 194 | 488.8 |
| surface_claymorphic | 1520 | 249 | 2.82 / 3.31 / 57.08 | 5.10 / 8.61 / 42.59 | 43 | 484.3 |
| commentary_hub | 3081 | 435 | 0.89 / 1.13 / 37.35 | 5.07 / 6.48 / 115.26 | 32 | 471.3 |
| concordance_grace | 1563 | 288 | 1.07 / 1.21 / 29.27 | 4.71 / 7.82 / 80.21 | 29 | 470.4 |
| study_tab | 750 | 216 | 1.38 / 1.57 / 41.41 | 3.54 / 4.44 / 20.64 | 2 | 469.6 |
| plans_library | 1610 | 284 | 1.12 / 1.39 / 20.41 | 4.17 / 4.40 / 75.67 | 15 | 480.3 |
| audio_sheet | 2979 | 442 | 1.22 / 1.85 / 19.96 | 4.18 / 7.26 / 14.67 | 21 | 498.3 |
| audio_follow_toggle | 750 | 221 | 1.12 / 1.36 / 3.91 | 3.46 / 4.24 / 5.98 | 0 | 498.0 |
| idle_home | 10001 | 1303 | 0.89 / 1.09 / 2.23 | 3.63 / 4.59 / 14.13 | 2 | 498.9 |
| idle_read | 10000 | 1326 | 0.96 / 1.18 / 3.10 | 4.11 / 5.27 / 7.52 | 0 | 501.2 |
| inline_commentary | 1578 | 286 | 1.30 / 2.06 / 18.58 | 5.07 / 8.30 / 15.32 | 30 | 542.7 |
| commentary_scroll | 4672 | 620 | 0.70 / 0.97 / 20.27 | 3.85 / 4.49 / 121.14 | 31 | 508.4 |
| story_plate_thumbnails | 4646 | 623 | 0.96 / 1.66 / 16.62 | 3.43 / 5.50 / 97.81 | 33 | 635.0 |

## Device measurements and limits

| Measurement | Galaxy S22+ over USB | Native macOS |
|---|---|---|
| Refresh rate | Adaptive mode reported 120 Hz during capture | Built-in display at 60 Hz |
| Process launch to hit-testable Genesis | 3,773 / 4,009 / 5,878 ms (three fresh private-app runs, sorted) | 2,306 ms (one launch) |
| Idle CPU | Home median 81.15%, Reader median 81.4%, in units of one CPU core | Reader approximately 31–38% in the sampled intervals at the beginning and end of the dwell |
| Five-minute reader residency | — | Native RSS 540 MiB at start, 462 MiB at the final sample |
| Reader window resize | — | Tested 640–1,280 points through native window controls |
| Projector | — | Single display. Opened fullscreen, handled arrow keys and Escape, and left fullscreen. Reader teardown then threw a Riverpod lifecycle exception. |

The dedicated startup probe uses seeded preferences to skip onboarding. Android fresh runs cleared only the benchmark app. The suite's Dart-entry result and the process launch probe came from separate launches. A returning-user cold launch needs a separate fixture with persistent preferences. Android `dumpsys gfxinfo` reported zero rendered frames for the Flutter surface, so Android frame results use Flutter engine timings. The macOS supplement passed. Dual-display projector coverage requires a second display.

## Triage

- Android crossed its 8.33 ms frame budget 39 times during Psalm 119 scrolling and 191 times during ten chapter swipes. The reader also continued producing frames throughout the idle window on both targets.
- Android Commentary Hub and Commentary scrolling recorded single raster spikes of 115 and 121 ms. Their raster p90 was under budget. Doré thumbnail scrolling reached 635 MiB peak process RSS in the Android supplement. The macOS residency run ended below its starting RSS. These samples do not establish whether repeated Commentary or theme use retains memory.
- Android Paperlike crossed the 8.33 ms budget on 194 of 207 frames during the surface change. The Android share sample included a 12.4 s UI timing while its scripted action lasted 1.5 s. Adjacent-action samples and driver attachment can contaminate isolated maxima.
