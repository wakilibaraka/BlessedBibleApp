import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../services/audio_bible_service.dart';
import '../../services/translation_pack_store.dart';
import '../../state/audio_bible_provider.dart';
import '../../state/translation_provider.dart';
import '../../theme/design_tokens.dart';
import 'audio_listen_icon.dart';
import 'audio_verse_progress_bar.dart';

/// Opens the chapter audio player. Playback lives in [audioBibleProvider], so
/// dismissing this sheet keeps the chapter playing.
Future<void> showAudioBibleSheet(
  BuildContext context, {
  required String book,
  required int chapter,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      // Opens at about two thirds of the screen and drags between half
      // and three quarters.
      initialChildSize: 0.62,
      minChildSize: 0.5,
      maxChildSize: 0.75,
      builder: (_, controller) => AudioBibleSheet(
        book: book,
        chapter: chapter,
        scrollController: controller,
      ),
    ),
  );
}

class AudioBibleSheet extends ConsumerStatefulWidget {
  const AudioBibleSheet({
    super.key,
    required this.book,
    required this.chapter,
    this.scrollController,
  });

  final String book;
  final int chapter;

  /// Supplied by the draggable sheet so dragging and scrolling are one gesture.
  final ScrollController? scrollController;

  @override
  ConsumerState<AudioBibleSheet> createState() => _AudioBibleSheetState();
}

class _AudioBibleSheetState extends ConsumerState<AudioBibleSheet> {
  /// Set while the sheet shows a chapter other than the loaded one. Playback
  /// of the loaded chapter continues until the user presses Play.
  String? _previewBook;
  int? _previewChapter;

  @override
  void initState() {
    super.initState();
    final current = ref.read(audioBibleProvider);
    final targetBook = AudioBibleService.appBookName(widget.book);
    if (current.book == null) {
      // Nothing is loaded yet, so opening the sheet starts this chapter.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(audioBibleProvider.notifier)
            .openChapter(widget.book, widget.chapter);
      });
      return;
    }
    final currentBook = AudioBibleService.appBookName(current.book!);
    if (currentBook != targetBook || current.chapter != widget.chapter) {
      // Opening the player must not cut off the chapter that is playing.
      // Show the wanted chapter as ready to play instead.
      _previewBook = targetBook;
      _previewChapter = widget.chapter;
    }
  }

  static String _clock(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static String _size(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).round()} KB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final audio = ref.watch(audioBibleProvider);
    final notifier = ref.read(audioBibleProvider.notifier);
    final activeTranslation = ref.watch(activeTranslationProvider);

    final accent = scheme.primary;
    final onAccent = context.palette.onAccent;
    final muted = scheme.onSurface.withValues(alpha: .6);

    if (_previewBook != null) {
      return _buildPreview(
        context: context,
        audio: audio,
        notifier: notifier,
        book: _previewBook!,
        chapter: _previewChapter!,
        accent: accent,
        onAccent: onAccent,
        muted: muted,
      );
    }

    final book = audio.book ?? widget.book;
    final chapter = audio.chapter ?? widget.chapter;
    final duration = audio.duration ?? Duration.zero;
    final chapters = AudioBibleService.chapterCount(book);

    final details = switch (audio.failure) {
      AudioFailure.unavailable => l10n.audioUnavailable,
      AudioFailure.network => l10n.audioNetworkError,
      null => null,
    };

    final verse = audio.currentVerse;
    final sleep = audio.sleepRemaining;
    final downloadProgress = audio.downloadProgress;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
          border: Border(
            top: BorderSide(color: scheme.onSurface.withValues(alpha: .08)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      l10n.audioListen.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const Spacer(),
                    if (downloadProgress != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: accent,
                            // A server that sends no Content-Length gives no
                            // fraction to show, so spin instead of sitting at 0.
                            value:
                                downloadProgress > 0 ? downloadProgress : null,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: l10n.commonClose,
                      // Dismissing only hides the controls: the chapter keeps
                      // playing, and the headphones button brings them back.
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon:
                          Icon(Icons.keyboard_arrow_down_rounded, color: muted),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                // Artwork tile: a tinted cover that pulses with the audio state.
                Center(
                  child: _CoverTile(
                    accent: accent,
                    onAccent: onAccent,
                    surface: scheme.surface,
                    playing: audio.playing,
                    size: 108,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '$book $chapter',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (verse != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                        child: Text(
                          l10n.audioNowPlaying(verse),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    Text(
                      AudioBibleService.translationLabel,
                      style: theme.textTheme.labelSmall?.copyWith(color: muted),
                    ),
                  ],
                ),
                if (details != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    details,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.error),
                  ),
                ],
                if (audio.returnTo != null) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: notifier.resumeReturnTo,
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: Text(
                        l10n.audioReturnTo(
                          audio.returnTo!.bookName,
                          '${audio.returnTo!.chapter}',
                          _clock(audio.returnToPosition),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.onSurface,
                        side: BorderSide(
                          color: scheme.onSurface.withValues(alpha: .18),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                AudioVerseProgressBar(
                  position: audio.position,
                  duration: duration,
                  timeline: audio.timeline,
                  activeColor: accent,
                  trackColor: scheme.onSurface.withValues(alpha: 0.14),
                  onSeek: notifier.seek,
                  onSeekToVerse: notifier.seekToVerse,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _clock(audio.position),
                        style: theme.textTheme.labelSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _clock(duration),
                        style:
                            theme.textTheme.labelSmall?.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
                if (verse != null && audio.timeline.end > Duration.zero)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l10n.audioSyncApprox,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: muted.withValues(alpha: .8)),
                    ),
                  ),
                const SizedBox(height: 12),
                // Transport: chapter skip, 10 s seek and a raised play button.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _RoundButton(
                      tooltip: l10n.readPreviousChapter,
                      onPressed: notifier.previousChapter,
                      icon: Icons.skip_previous_rounded,
                      size: 46,
                      iconSize: 26,
                      background: scheme.onSurface.withValues(alpha: .06),
                      foreground: scheme.onSurface,
                    ),
                    const SizedBox(width: 10),
                    _RoundButton(
                      onPressed: () =>
                          notifier.skip(const Duration(seconds: -10)),
                      icon: Icons.replay_10_rounded,
                      size: 52,
                      iconSize: 28,
                      background: scheme.onSurface.withValues(alpha: .06),
                      foreground: scheme.onSurface,
                    ),
                    const SizedBox(width: 14),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: .32),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            shape: const CircleBorder(),
                            padding: EdgeInsets.zero,
                            backgroundColor: accent,
                            foregroundColor: onAccent,
                            disabledBackgroundColor:
                                accent.withValues(alpha: .5),
                            elevation: 0,
                          ),
                          onPressed: audio.buffering && !audio.playing
                              ? null
                              : notifier.toggle,
                          child: Icon(
                            audio.playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    _RoundButton(
                      onPressed: () =>
                          notifier.skip(const Duration(seconds: 10)),
                      icon: Icons.forward_10_rounded,
                      size: 52,
                      iconSize: 28,
                      background: scheme.onSurface.withValues(alpha: .06),
                      foreground: scheme.onSurface,
                    ),
                    const SizedBox(width: 10),
                    _RoundButton(
                      tooltip: l10n.readNextChapter,
                      onPressed: notifier.nextChapter,
                      icon: Icons.skip_next_rounded,
                      size: 46,
                      iconSize: 26,
                      background: scheme.onSurface.withValues(alpha: .06),
                      foreground: scheme.onSurface,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Player options as three evenly sized tiles.
                Row(
                  children: [
                    Expanded(
                      child: _OptionTile(
                        icon: Icons.speed_rounded,
                        label: AudioBibleService.formatSpeed(audio.speed),
                        tooltip: l10n.audioSpeed,
                        active: (audio.speed - 1).abs() > 0.001,
                        onTap: notifier.cycleSpeed,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _OptionTile(
                        icon: Icons.bedtime_outlined,
                        label: sleep == null
                            ? l10n.audioSleepTimer
                            : _clock(sleep),
                        tooltip: l10n.audioSleepTimer,
                        active: sleep != null,
                        onTap: notifier.cycleSleepTimer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _OptionTile(
                        icon: audio.followAudio
                            ? Icons.vertical_align_center_rounded
                            : Icons.vertical_align_top_rounded,
                        label: l10n.audioFollow,
                        tooltip: l10n.audioFollow,
                        active: audio.followAudio,
                        onTap: notifier.toggleFollowAudio,
                      ),
                    ),
                  ],
                ),
                if (verse != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Center(
                      child: TextButton.icon(
                        onPressed: () => notifier.anchorHere(verse),
                        icon: const Icon(Icons.sync_rounded, size: 18),
                        label: Text(l10n.audioAnchorFromHere),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                // Downloads: the rows name the chapter and the book.
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: .045),
                    borderRadius: BorderRadius.circular(Radii.xxl),
                    border: Border.all(
                      color: scheme.onSurface.withValues(alpha: .07),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (audio.downloaded)
                        _SheetRow(
                          icon: Icons.offline_pin_rounded,
                          iconColor: accent,
                          title: l10n.audioOffline,
                          subtitle: '$book $chapter',
                          onTap: notifier.removeDownload,
                          trailing: Icon(Icons.delete_outline_rounded,
                              size: 20, color: muted),
                        )
                      else
                        _SheetRow(
                          icon: Icons.download_rounded,
                          title: l10n.audioDownload(book, '$chapter'),
                          subtitle: downloadProgress != null
                              ? '${(downloadProgress * 100).round()}%'
                                  '${audio.downloadPaused ? ' · ${l10n.audioDownloadPaused}' : ''}'
                              : null,
                          onTap:
                              downloadProgress == null || audio.downloadPaused
                                  ? notifier.downloadCurrent
                                  : notifier.pauseCurrentDownload,
                          trailing: downloadProgress != null
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: audio.downloadPaused
                                          ? l10n.audioDownloadResume
                                          : l10n.audioDownloadPause,
                                      onPressed: audio.downloadPaused
                                          ? notifier.downloadCurrent
                                          : notifier.pauseCurrentDownload,
                                      icon: Icon(
                                        audio.downloadPaused
                                            ? Icons.play_arrow_rounded
                                            : Icons.pause_rounded,
                                        size: 20,
                                      ),
                                      color: accent,
                                    ),
                                    IconButton(
                                      tooltip: l10n.audioDownloadCancel,
                                      onPressed: notifier.cancelCurrentDownload,
                                      icon: Icon(Icons.close_rounded,
                                          size: 20, color: muted),
                                    ),
                                  ],
                                )
                              : Icon(Icons.download_rounded,
                                  size: 20, color: accent),
                        ),
                      Divider(
                        height: 1,
                        indent: 10,
                        endIndent: 10,
                        color: scheme.onSurface.withValues(alpha: .07),
                      ),
                      if (audio.bookDownloadTotal != null) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: accent,
                                  value: (audio.bookDownloadTotal ?? 0) > 0
                                      ? (audio.bookDownloadDone ?? 0) /
                                          (audio.bookDownloadTotal ?? 1)
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '${l10n.audioBookDownloading(
                                    audio.bookDownloadDone ?? 0,
                                    audio.bookDownloadTotal ?? 0,
                                  )}'
                                  '${audio.bookDownloadPaused ? ' · ${l10n.audioDownloadPaused}' : ''}',
                                  style: theme.textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              if (audio.bookDownloadTotal != null) ...[
                                IconButton(
                                  tooltip: audio.bookDownloadPaused
                                      ? l10n.audioDownloadResume
                                      : l10n.audioDownloadPause,
                                  onPressed: audio.bookDownloadPaused
                                      ? notifier.downloadBook
                                      : notifier.pauseBookDownload,
                                  icon: Icon(
                                    audio.bookDownloadPaused
                                        ? Icons.play_arrow_rounded
                                        : Icons.pause_rounded,
                                    size: 20,
                                  ),
                                  color: accent,
                                ),
                                IconButton(
                                  tooltip: l10n.audioDownloadCancel,
                                  onPressed: notifier.cancelBookDownload,
                                  icon: Icon(Icons.close_rounded,
                                      size: 20, color: muted),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(Radii.pill),
                            child: LinearProgressIndicator(
                              minHeight: 4,
                              value: (audio.bookDownloadTotal ?? 0) > 0
                                  ? (audio.bookDownloadDone ?? 0) /
                                      (audio.bookDownloadTotal ?? 1)
                                  : null,
                              backgroundColor:
                                  scheme.onSurface.withValues(alpha: .08),
                              valueColor: AlwaysStoppedAnimation(accent),
                            ),
                          ),
                        ),
                      ] else
                        _SheetRow(
                          icon: Icons.download_for_offline_outlined,
                          title: l10n.audioDownloadBook(book),
                          subtitle: chapters == null
                              ? null
                              : l10n.audioChaptersCount(chapters),
                          onTap: notifier.downloadBook,
                          trailing: Icon(Icons.chevron_right_rounded,
                              size: 20, color: muted),
                        ),
                      if (audio.cacheBytes > 0) ...[
                        Divider(
                          height: 1,
                          indent: 10,
                          endIndent: 10,
                          color: scheme.onSurface.withValues(alpha: .07),
                        ),
                        _SheetRow(
                          icon: Icons.delete_sweep_outlined,
                          title: l10n.audioClearDownloads,
                          subtitle: _size(audio.cacheBytes),
                          onTap: notifier.clearCache,
                        ),
                      ],
                    ],
                  ),
                ),
                if (activeTranslation !=
                    TranslationPackStore.audioTranslationId) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => ref
                        .read(activeTranslationProvider.notifier)
                        .setTranslation(
                            TranslationPackStore.audioTranslationId),
                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                    label: Text(l10n.audioListenInWeb),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.onSurface,
                      minimumSize: const Size.fromHeight(kMinTouchTarget),
                      side: BorderSide(
                        color: scheme.onSurface.withValues(alpha: .18),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.xl),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  l10n.audioAdvanceTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final mode in AudioAdvanceMode.values) ...[
                        if (mode != AudioAdvanceMode.values.first)
                          const SizedBox(width: 6),
                        Expanded(
                          child: _AdvanceModeButton(
                            label: switch (mode) {
                              AudioAdvanceMode.chapter =>
                                l10n.audioAdvanceChapter,
                              AudioAdvanceMode.book => l10n.audioAdvanceBook,
                              AudioAdvanceMode.off => l10n.audioAdvanceOff,
                            },
                            selected: audio.advanceMode == mode,
                            onTap: () => notifier.setAdvanceMode(mode),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.audioStreamNote,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: muted.withValues(alpha: .8)),
                ),
                const SizedBox(height: 2),
                Text(
                  AudioBibleService.attribution,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: scheme.onSurface.withValues(alpha: .4)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A chapter that is not the loaded one: the loaded chapter keeps playing
  /// and this panel offers an explicit Play to switch to the wanted one.
  Widget _buildPreview({
    required BuildContext context,
    required AudioBibleState audio,
    required AudioBibleNotifier notifier,
    required String book,
    required int chapter,
    required Color accent,
    required Color onAccent,
    required Color muted,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final nowPlaying = audio.isCurrentChapter;

    void showLoadedPlayer() {
      setState(() {
        _previewBook = null;
        _previewChapter = null;
      });
    }

    void playSelected() {
      showLoadedPlayer();
      notifier.openChapter(book, chapter);
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
          border: Border(
            top: BorderSide(color: scheme.onSurface.withValues(alpha: .08)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      l10n.audioListen.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: l10n.commonClose,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon:
                          Icon(Icons.keyboard_arrow_down_rounded, color: muted),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Center(
                  child: _CoverTile(
                    accent: accent,
                    onAccent: onAccent,
                    surface: scheme.surface,
                    playing: false,
                    size: 96,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '$book $chapter',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AudioBibleService.translationLabel,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
                if (nowPlaying) ...[
                  const SizedBox(height: 18),
                  // The loaded chapter stays in reach: tap it for its controls
                  // or pause it here before switching.
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Radii.xxl),
                      onTap: showLoadedPlayer,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                        decoration: BoxDecoration(
                          color: scheme.onSurface.withValues(alpha: .05),
                          borderRadius: BorderRadius.circular(Radii.xxl),
                          border: Border.all(
                            color: scheme.onSurface.withValues(alpha: .08),
                          ),
                        ),
                        child: Row(
                          children: [
                            AudioListenIcon(
                              playing: audio.playing,
                              color: accent,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    l10n.audioNowPlayingLabel.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${audio.book} ${audio.chapter}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  if (!audio.playing)
                                    Text(
                                      l10n.audioPausedAt(
                                          _clock(audio.position)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: muted),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: audio.playing
                                  ? l10n.audioPause
                                  : l10n.audioPlay,
                              onPressed: audio.buffering && !audio.playing
                                  ? null
                                  : notifier.toggle,
                              icon: Icon(
                                audio.playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: accent,
                                size: 28,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: playSelected,
                  icon: const Icon(Icons.play_arrow_rounded, size: 26),
                  label: Text(
                    l10n.audioPlayChapter(book, '$chapter'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: onAccent,
                    minimumSize: const Size.fromHeight(56),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.audioStreamNote,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: muted.withValues(alpha: .8)),
                ),
                const SizedBox(height: 2),
                Text(
                  AudioBibleService.attribution,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: scheme.onSurface.withValues(alpha: .4)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverTile extends StatelessWidget {
  const _CoverTile({
    required this.accent,
    required this.onAccent,
    required this.surface,
    required this.playing,
    required this.size,
  });

  final Color accent;
  final Color onAccent;
  final Color surface;
  final bool playing;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.xxl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, Color.lerp(accent, surface, 0.45)!],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: .28),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: size * 0.72,
            color: onAccent.withValues(alpha: .14),
          ),
          AudioListenIcon(
            playing: playing,
            color: onAccent,
            size: size * 0.39,
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.onPressed,
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.background,
    required this.foreground,
    this.tooltip,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final double size;
  final double iconSize;
  final Color background;
  final Color foreground;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      width: size,
      height: size,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Icon(icon, size: iconSize, color: foreground),
        ),
      ),
    );
    final tip = tooltip;
    // The visual circle is smaller than the 48 dp target; the padding keeps
    // the touch area comfortable without changing the spacing.
    final padded = Padding(
      padding: EdgeInsets.all(
          (kMinTouchTarget - size) / 2 < 0 ? 0 : (kMinTouchTarget - size) / 2),
      child: button,
    );
    return tip == null ? padded : Tooltip(message: tip, child: padded);
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = scheme.primary;
    final fg = active ? accent : scheme.onSurface.withValues(alpha: .78);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? accent.withValues(alpha: .14)
            : scheme.onSurface.withValues(alpha: .05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(
            color: active
                ? accent.withValues(alpha: .35)
                : scheme.onSurface.withValues(alpha: .08),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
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

class _AdvanceModeButton extends StatelessWidget {
  const _AdvanceModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = scheme.primary;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? accent.withValues(alpha: .18)
            : scheme.onSurface.withValues(alpha: .045),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(
            color: selected
                ? accent.withValues(alpha: .5)
                : scheme.onSurface.withValues(alpha: .12),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected
                      ? accent
                      : scheme.onSurface.withValues(alpha: .8),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurface.withValues(alpha: .6);
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.lg),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: .06),
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              child: Icon(icon, size: 19, color: iconColor ?? scheme.onSurface),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(color: muted),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
