import 'dart:async';
import 'dart:io';
import '../../services/projector_remote.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/localized_book_names.dart';
import '../../data/models/bible_model.dart';
import '../../models/share_content.dart' show cleanShareText;
import '../../l10n/l10n.dart';
import '../../services/window_mode.dart';
import '../../state/bible_provider.dart';
import '../../state/translation_provider.dart';
import '../../theme/design_tokens.dart';

/// Scripture for a projector or a second display: one verse at a time, huge
/// type, black background, no app chrome.
///
/// Opening it fills the display with a chrome-free window, and leaving it puts
/// the window back. A presentation remote sends arrow keys, so they drive
/// everything:
///   right / down / space / enter / page down   next verse
///   left / up / page up                        previous verse
///   B    black the screen out
///   R    hide or show the reference
///   F    fullscreen on or off
///   + / -  bigger or smaller text
///   esc  back to the reader
///
/// The whole surface is also clickable, left half back and right half forward,
/// because a presenter may only have a mouse on the lectern. A click while the
/// screen is blacked out brings the verse back rather than stepping through the
/// chapter unseen.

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

  /// Verse *number* to open on, not an index: the reader passes the verse at
  /// the top of its viewport. A number the chapter does not have lands on the
  /// nearest verse.
  final int startVerse;

  @override
  ConsumerState<PresentScreen> createState() => _PresentScreenState();
}

class _PresentScreenState extends ConsumerState<PresentScreen> {
  int _index = 0;
  bool _blank = false;
  bool _showReference = true;
  bool _showHints = true;
  bool _fullScreen = false;
  double _scale = 1.0;
  Timer? _hintTimer;
  ProjectorRemote? _remote;
  bool _openingRemote = false;

  Future<void> _openRemote() async {
    if (_openingRemote) return;
    _openingRemote = true;
    try {
      final remote = _remote ??
          await ProjectorRemote.start((command) {
            if (!mounted) return;
            switch (command) {
              case 'previous':
                _previous();
              case 'next':
                _next();
              case 'blank':
                _toggleBlank();
            }
          });
      if (!mounted) {
        await remote.close();
        return;
      }
      _remote = remote;
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(dialog.l10n.presentPhoneRemote),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(dialog.l10n.presentRemoteInstructions),
            const SizedBox(height: 12),
            SelectableText(remote.url.toString()),
          ])),
          actions: [
            TextButton(
                onPressed: () {
                  _remote = null;
                  remote.close().ignore();
                  Navigator.pop(dialog);
                },
                child: Text(dialog.l10n.presentRemoteStop)),
            TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(dialog.l10n.commonClose)),
          ],
        ),
      );
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.l10n.presentRemoteUnavailable),
        ));
      }
    } finally {
      _openingRemote = false;
    }
  }

  /// The chapter on screen, so the hardware key handler can move through it.
  List<BibleVerse> _verses = const [];

  ChapterKey get _chapterKey => (
        translationId: ref.read(activeTranslationProvider),
        bookNumber: widget.bookNumber,
        chapterNumber: widget.chapterNumber,
      );

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKey);
    // Align now if the chapter is already cached; the listener in build does
    // the same when it arrives from the database.
    _alignToStartVerse(
        _versesFor(ref.read(translationChapterProvider(_chapterKey)).value));
    _enterFullScreen();
    _restartHintTimer();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    _hintTimer?.cancel();
    _remote?.close().ignore();
    // Leaving the projector hands the window back in its normal chrome.
    if (_fullScreen) {
      _fullScreen = false;
      unawaited(WindowMode.setFullScreen(false));
    }
    super.dispose();
  }

  void _enterFullScreen() {
    if (!WindowMode.isSupported) return;
    _fullScreen = true;
    unawaited(WindowMode.setFullScreen(true));
  }

  /// Verse numbers are not indexes: a chapter can start anywhere, and the
  /// reader hands us a number from the top of its viewport.
  void _alignToStartVerse(List<BibleVerse> verses) {
    if (verses.isEmpty) return;
    final at = verses.indexWhere((v) => v.number >= widget.startVerse);
    _index = at < 0 ? verses.length - 1 : at;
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
    final chapterKey = (
      translationId: ref.watch(activeTranslationProvider),
      bookNumber: widget.bookNumber,
      chapterNumber: widget.chapterNumber,
    );
    final chapter = ref.watch(translationChapterProvider(chapterKey));
    // The chapter arrives asynchronously on a cold open; align to the reader's
    // verse as soon as it does.
    ref.listen(translationChapterProvider(chapterKey), (previous, next) {
      final arrived = _versesFor(next.value);
      if (arrived.isEmpty) return;
      setState(() => _alignToStartVerse(arrived));
    });

    final verses = _versesFor(chapter.value);
    // Key handling lives on the state object (it is not tied to a focus
    // node), so it needs the chapter currently on screen.
    _verses = verses;
    final lastIndex = verses.isEmpty ? 0 : verses.length - 1;
    final index = _index.clamp(0, lastIndex);
    final verse = verses.isEmpty ? null : verses[index];

    return Scaffold(
      backgroundColor: Projection.background,
      body: Focus(
        autofocus: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            // A tap on a blacked-out screen brings the verse back instead of
            // stepping through the chapter behind it: a stray touch during
            // the sermon recovers the picture, and the operator keeps the
            // verse they were on.
            if (_blank) {
              _wakeHints();
              setState(() => _blank = false);
              return;
            }
            final width = MediaQuery.sizeOf(context).width;
            if (details.localPosition.dx < width / 2) {
              _previous();
            } else {
              _next();
            }
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: _blank
                    ? const ColoredBox(color: Projection.background)
                    : _buildVerse(context, verse, index, verses.length),
              ),
              if (!_blank && _showHints && Platform.isMacOS)
                PositionedDirectional(
                    top: 12,
                    end: 12,
                    child: SafeArea(
                        child: IconButton(
                      tooltip: context.l10n.presentPhoneRemote,
                      color: Projection.ink,
                      onPressed: _openRemote,
                      icon: const Icon(Icons.phone_iphone),
                    ))),
              if (!_blank && _showHints)
                Positioned(
                  left: Space.xxl,
                  right: Space.xxl,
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
    );
  }

  void _next() {
    if (_verses.isEmpty) return;
    _wakeHints();
    setState(() => _index = (_index + 1).clamp(0, _verses.length - 1));
  }

  void _previous() {
    if (_verses.isEmpty) return;
    _wakeHints();
    setState(() => _index = (_index - 1).clamp(0, _verses.length - 1));
  }

  void _resize(double delta) {
    _wakeHints();
    setState(() => _scale = (_scale + delta).clamp(0.6, 2.6));
  }

  void _toggleBlank() {
    _wakeHints();
    setState(() => _blank = !_blank);
  }

  void _toggleReference() {
    _wakeHints();
    setState(() => _showReference = !_showReference);
  }

  Future<void> _toggleFullScreen() async {
    if (!WindowMode.isSupported) return;
    _wakeHints();
    final wanted = !_fullScreen;
    setState(() => _fullScreen = wanted);
    await WindowMode.setFullScreen(wanted);
  }

  /// Back to the reader, or wherever the projector was opened from.
  void _leave() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
  }

  /// Keys are read off the hardware keyboard rather than a focus node: a
  /// presentation remote has to work even when some other widget in the tree
  /// holds focus, which is exactly how the remote went dead on a Mac.
  bool _handleKey(KeyEvent event) {
    if (event is KeyUpEvent || _openingRemote) return false;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowRight:
      case LogicalKeyboardKey.arrowDown:
      case LogicalKeyboardKey.space:
      case LogicalKeyboardKey.enter:
      case LogicalKeyboardKey.pageDown:
        _next();
        return true;
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.arrowUp:
      case LogicalKeyboardKey.pageUp:
        _previous();
        return true;
      case LogicalKeyboardKey.keyB:
        _toggleBlank();
        return true;
      case LogicalKeyboardKey.keyR:
        _toggleReference();
        return true;
      case LogicalKeyboardKey.keyP when Platform.isMacOS:
        unawaited(_openRemote());
        return true;
      case LogicalKeyboardKey.keyF:
        unawaited(_toggleFullScreen());
        return true;
      // `+` is shift and equals on a Mac keyboard, which arrives as `add`
      // with a modifier held, so both keys count.
      case LogicalKeyboardKey.equal:
      case LogicalKeyboardKey.add:
      case LogicalKeyboardKey.numpadAdd:
        _resize(0.15);
        return true;
      case LogicalKeyboardKey.minus:
      case LogicalKeyboardKey.numpadSubtract:
        _resize(-0.15);
        return true;
      case LogicalKeyboardKey.escape:
        _leave();
        return true;
      default:
        return false;
    }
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
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // The database marks Jesus' words with `‹ ›` and supplied
                      // words with brackets; the reader turns those into
                      // colour, the projector shows plain white.
                      final text = cleanShareText(verse.text);
                      final style = TextStyle(
                        color: Projection.ink,
                        fontFamily: 'Literata',
                        fontSize: fontSize,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      );
                      // A long verse keeps the width of the display and loses
                      // type size instead. Scaling the whole block down would
                      // leave a narrow column of small text in the middle of a
                      // projector screen.
                      // The fitted size fills the width; the scale-down is a
                      // safety net for the rare verse whose measured height
                      // sits a line over.
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: textWidth,
                          child: Text(
                            text,
                            textAlign: TextAlign.center,
                            style: style.copyWith(
                              fontSize: _fitFontSize(
                                text,
                                style,
                                textWidth,
                                box.maxHeight * 0.97,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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

/// The largest type size at which [text] still fits the space left over after
/// the reference and the verse counter, never larger than the shared
/// projection size and never smaller than the legibility floor.
double _fitFontSize(
  String text,
  TextStyle style,
  double maxWidth,
  double maxHeight,
) {
  final base = style.fontSize ?? Projection.maxTextSize;
  if (!maxHeight.isFinite || base <= Projection.minTextSize) return base;

  double lo = Projection.minTextSize;
  double hi = base;
  double fits = lo;
  for (var i = 0; i < 12; i++) {
    final mid = (lo + hi) / 2;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(fontSize: mid)),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    if (painter.height <= maxHeight) {
      fits = mid;
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return fits;
}
