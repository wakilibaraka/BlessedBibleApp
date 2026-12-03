import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/localized_book_names.dart';
import '../../data/models/bible_model.dart';
import '../../l10n/l10n.dart';
import '../../state/bible_provider.dart';
import '../../state/translation_provider.dart';
import '../../theme/design_tokens.dart';

/// Scripture for a projector or a second display: one verse at a time, huge
/// type, black background, no app chrome.
///
/// A presentation remote sends arrow keys, so they drive everything:
///   right / down / space / enter / page down   next verse
///   left / up / page up                        previous verse
///   B    black the screen out
///   R    hide or show the reference
///   + / -  bigger or smaller text
///   esc  back to the reader
///
/// The whole surface is also clickable, left half back and right half forward,
/// because a presenter may only have a mouse on the lectern.
class PresentScreen extends ConsumerStatefulWidget {
  const PresentScreen({
    super.key,
    required this.bookNumber,
    required this.bookName,
    required this.chapterNumber,
    this.startVerse = 1,
  });

  final int bookNumber;
  final String bookName;
  final int chapterNumber;
  final int startVerse;

  @override
  ConsumerState<PresentScreen> createState() => _PresentScreenState();
}

class _PresentScreenState extends ConsumerState<PresentScreen> {
  late int _index;
  bool _blank = false;
  bool _showReference = true;
  bool _showHints = true;
  double _scale = 1.0;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    _index = widget.startVerse < 1 ? 0 : widget.startVerse - 1;
    _restartHintTimer();
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  /// The key legend fades out so the projector shows only scripture.
  void _restartHintTimer() {
    _hintTimer?.cancel();
    _hintTimer = Timer(Projection.hintLinger, () {
      if (mounted) setState(() => _showHints = false);
    });
  }

  void _wakeHints() {
    if (!_showHints) setState(() => _showHints = true);
    _restartHintTimer();
  }

  /// The active translation when it is installed, else the bundled KJV, so
  /// presenting a chapter always shows something.
  List<BibleVerse> _versesFor(List<BibleVerse>? active) {
    if (active != null && active.isNotEmpty) return active;
    final books = ref.read(bibleProvider).books;
    if (widget.bookNumber < 1 || widget.bookNumber > books.length) {
      return const [];
    }
    final chapters = books[widget.bookNumber - 1].chapters;
    if (widget.chapterNumber < 1 || widget.chapterNumber > chapters.length) {
      return const [];
    }
    return chapters[widget.chapterNumber - 1].verses;
  }

  @override
  Widget build(BuildContext context) {
    final translation = ref.watch(activeTranslationProvider);
    final chapter = ref.watch(translationChapterProvider((
      translationId: translation,
      bookNumber: widget.bookNumber,
      chapterNumber: widget.chapterNumber,
    )));
    final verses = _versesFor(chapter.value);
    final lastIndex = verses.isEmpty ? 0 : verses.length - 1;
    final index = _index.clamp(0, lastIndex);
    final verse = verses.isEmpty ? null : verses[index];

    void next() {
      if (verses.isEmpty) return;
      _wakeHints();
      setState(() => _index = (index + 1).clamp(0, lastIndex));
    }

    void previous() {
      if (verses.isEmpty) return;
      _wakeHints();
      setState(() => _index = (index - 1).clamp(0, lastIndex));
    }

    void resize(double delta) {
      _wakeHints();
      setState(() => _scale = (_scale + delta).clamp(0.6, 2.6));
    }

    return Scaffold(
      backgroundColor: Projection.background,
      body: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowRight): next,
          const SingleActivator(LogicalKeyboardKey.arrowDown): next,
          const SingleActivator(LogicalKeyboardKey.space): next,
          const SingleActivator(LogicalKeyboardKey.enter): next,
          const SingleActivator(LogicalKeyboardKey.pageDown): next,
          const SingleActivator(LogicalKeyboardKey.arrowLeft): previous,
          const SingleActivator(LogicalKeyboardKey.arrowUp): previous,
          const SingleActivator(LogicalKeyboardKey.pageUp): previous,
          const SingleActivator(LogicalKeyboardKey.keyB): () {
            _wakeHints();
            setState(() => _blank = !_blank);
          },
          const SingleActivator(LogicalKeyboardKey.keyR): () {
            _wakeHints();
            setState(() => _showReference = !_showReference);
          },
          const SingleActivator(LogicalKeyboardKey.equal): () => resize(0.15),
          const SingleActivator(LogicalKeyboardKey.add): () => resize(0.15),
          const SingleActivator(LogicalKeyboardKey.minus): () => resize(-0.15),
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).maybePop(),
        },
        child: Focus(
          autofocus: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final width = MediaQuery.sizeOf(context).width;
              if (details.localPosition.dx < width / 2) {
                previous();
              } else {
                next();
              }
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: _blank
                      ? const ColoredBox(color: Projection.background)
                      : _buildVerse(context, verse, index, verses.length),
                ),
                if (!_blank && _showHints)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: Space.xxl,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _showHints ? 1 : 0,
                        duration: Motion.normal,
                        child: Center(
                          child: Text(
                            context.l10n.presentKeysHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Projection.ink.withValues(alpha: 0.38),
                              fontSize: TypeScale.caption,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerse(
      BuildContext context, BibleVerse? verse, int index, int count) {
    if (verse == null) {
      return Center(
        child: Text(
          context.l10n.presentUnavailable,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Projection.ink.withValues(alpha: 0.6),
            fontSize: TypeScale.headline,
          ),
        ),
      );
    }

    final size = MediaQuery.sizeOf(context);
    final fontSize = (size.shortestSide * Projection.textShare * _scale)
        .clamp(Projection.minTextSize, Projection.maxTextSize);
    final reference = '${context.bookNameInLocale(widget.bookName)} '
        '${widget.chapterNumber}:${verse.number}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: Space.huge + Space.lg, vertical: Space.huge),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textWidth =
                math.min(constraints.maxWidth, Projection.maxLineWidth);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_showReference)
                  Padding(
                    padding:
                        const EdgeInsets.only(bottom: Space.xxl + Space.xs),
                    child: Text(
                      reference,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Projection.ink.withValues(alpha: 0.55),
                        fontSize: (fontSize * 0.34).clamp(
                            TypeScale.bodyLarge, TypeScale.display + Space.md),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                Flexible(
                  // Long verses (Esther 8:9) shrink to fit instead of running
                  // off the bottom of the screen.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: textWidth,
                      child: Text(
                        verse.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Projection.ink,
                          fontFamily: 'Literata',
                          fontSize: fontSize,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
                if (count > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xxl),
                    child: Text(
                      '${index + 1} / $count',
                      style: TextStyle(
                        color: Projection.ink.withValues(alpha: 0.25),
                        fontSize: TypeScale.caption,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
