import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../services/audio_bible_service.dart';
import '../../state/audio_bible_provider.dart';
import '../../state/last_played_audio_provider.dart';
import '../../state/read_location_provider.dart';
import '../../theme/design_tokens.dart';
import 'audio_listen_icon.dart';

/// Home's way back into the narration after a restart.
///
/// It stays out of the way while the mini player is already showing the same
/// chapter, and hides itself when nothing has been listened to yet.
class ContinueListeningCard extends ConsumerWidget {
  const ContinueListeningCard({super.key});

  static String clock(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = ref.watch(lastPlayedAudioProvider);
    final audio = ref.watch(audioBibleProvider.select((s) => (
          isCurrentChapter: s.isCurrentChapter,
          book: s.book,
          chapter: s.chapter,
        )));

    final visible = shouldShowContinueListening(
      hasLastPlayed: resume != null,
      miniPlayerShowing: audio.isCurrentChapter,
      miniPlayerSameItem: resume != null &&
          audio.book == resume.book &&
          audio.chapter == resume.chapter,
    );
    if (!visible || resume == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final accent = scheme.primary;
    final onAccent = context.palette.onAccent;
    final muted = scheme.onSurface.withValues(alpha: .6);

    void resumePlayback() {
      openReaderAtVerse(
        ref,
        bookName: resume.book,
        chapter: resume.chapter,
      );
      ref.read(audioBibleProvider.notifier).openChapter(
            resume.book,
            resume.chapter,
            startAt: resume.position,
          );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.xxl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  accent.withValues(alpha: .20),
                  scheme.surface,
                ),
                scheme.surface,
              ],
            ),
            border: Border.all(color: accent.withValues(alpha: .25)),
            boxShadow: [
              BoxShadow(
                color: context.palette.shadow.withValues(alpha: .10),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.xxl),
            child: InkWell(
              onTap: resumePlayback,
              child: Stack(
                children: [
                  // Soft waveform watermark behind the card content.
                  Positioned(
                    right: -16,
                    top: -26,
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      size: 150,
                      color: accent.withValues(alpha: .10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(Radii.lg),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    accent,
                                    Color.lerp(accent, scheme.surface, 0.4)!,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: .25),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: AudioListenIcon(
                                playing: false,
                                color: onAccent,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.graphic_eq_rounded,
                                          size: 14, color: accent),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          l10n.audioContinueListening
                                              .toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: accent,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${resume.book} ${resume.chapter}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${l10n.audioPausedAt(clock(resume.position))}'
                                ' · ${AudioBibleService.translationLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall
                                    ?.copyWith(color: muted),
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton.icon(
                              onPressed: resumePlayback,
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 20),
                              label: Text(l10n.plansResume),
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: onAccent,
                                minimumSize: const Size(0, kMinTouchTarget),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 18),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(Radii.pill),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
