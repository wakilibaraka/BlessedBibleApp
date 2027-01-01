import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/bible_provider.dart';
import '../../state/commentary_provider.dart';
import '../../state/read_location_provider.dart';
import '../../state/study_provider.dart';
import '../../theme/design_tokens.dart';
import '../screens/commentary_hub_screen.dart';

/// Picks a random commented verse, shows the casting lots animation, then
/// opens the study hub on that verse. Shared by the Study FAB and the Today
/// quick action so both behave the same.
Future<void> castLotsForRandomVerse(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  void fail() => messenger.showSnackBar(SnackBar(
        content: Text(l10n.navCastLotsError),
        behavior: SnackBarBehavior.floating,
      ));

  final available = ref.read(commentaryProvider.notifier).versesWithCommentary;
  if (available.isEmpty) return fail();
  final randomVerse = available[math.Random().nextInt(available.length)];
  final lastSpaceIdx = randomVerse.lastIndexOf(' ');
  if (lastSpaceIdx == -1) return fail();
  final bookName = randomVerse.substring(0, lastSpaceIdx);
  final refParts = randomVerse.substring(lastSpaceIdx + 1).split(':');
  final chapter = refParts.length == 2 ? int.tryParse(refParts[0]) : null;
  final verseNum = refParts.length == 2 ? int.tryParse(refParts[1]) : null;
  if (chapter == null || verseNum == null) return fail();

  final flatChapters = ref.read(flatChaptersProvider);
  try {
    final fc = flatChapters.firstWhere(
        (c) => c.book.name == bookName && c.chapter.number == chapter);
    if (verseNum < 1 || verseNum > fc.chapter.verses.length) return fail();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CastingLotsDialog(),
    );
    if (!context.mounted) return;
    unawaited(HapticFeedback.selectionClick());
    ref.read(readLocationProvider.notifier).updateLocation(
          bookAbbrev: fc.book.abbreviation,
          bookName: bookName,
          chapter: chapter,
          verse: verseNum,
        );
    ref
        .read(activeStudyVerseProvider.notifier)
        .setVerse('$bookName $chapter:$verseNum');
    await Navigator.of(context).push(CupertinoPageRoute<void>(
      builder: (_) => CommentaryHubScreen(
        book: bookName,
        chapter: chapter,
        verse: verseNum,
        verseText: fc.chapter.verses[verseNum - 1].text,
      ),
    ));
  } catch (_) {
    fail();
  }
}

/// The animated "Casting lots..." dialog shown while a random verse is picked.
class CastingLotsDialog extends StatefulWidget {
  const CastingLotsDialog({super.key});

  @override
  State<CastingLotsDialog> createState() => _CastingLotsDialogState();
}

class _CastingLotsDialogState extends State<CastingLotsDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _rotation;
  late final Animation<double> _scale;
  late final Animation<double> _ring;
  late final Animation<double> _labelFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Motion.slow * 2,
    );

    _rotation = Tween<double>(begin: 0, end: 4 * math.pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    _scale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.65, end: 1.2)
              .chain(CurveTween(curve: Curves.easeOutBack)),
          weight: 35),
      TweenSequenceItem(
          tween: Tween(begin: 1.2, end: 1.0)
              .chain(CurveTween(curve: Curves.bounceOut)),
          weight: 65),
    ]).animate(_controller);

    _ring = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.75, curve: Curves.easeOutCubic),
    );

    _labelFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.6, curve: Curves.easeOut),
    );

    _controller.forward().then((_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final palette = context.palette;
    // Reduced motion: the dialog still shows for its time, but the die
    // stays still and the label appears at once.
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final badgeSize = Space.huge * 1.5;

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.xxxl,
          vertical: Space.xxl,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: Radii.all(Radii.xxl),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: Space.xxl,
              offset: const Offset(0, Space.sm),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: Space.huge * 2,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  if (reduceMotion) return Center(child: child);
                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: 0.85 + _ring.value * 0.85,
                        child: Opacity(
                          opacity: (1 - _ring.value) * 0.45,
                          child: Container(
                            width: badgeSize,
                            height: badgeSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: accent),
                            ),
                          ),
                        ),
                      ),
                      Transform.scale(
                        scale: _scale.value,
                        child: Transform.rotate(
                          angle: _rotation.value,
                          child: child,
                        ),
                      ),
                    ],
                  );
                },
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.12),
                  ),
                  child: Icon(
                    Icons.casino_rounded,
                    size: Space.huge,
                    color: accent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.lg),
            FadeTransition(
              opacity: reduceMotion
                  ? const AlwaysStoppedAnimation<double>(1)
                  : _labelFade,
              child: Text(
                context.l10n.navCastingLots,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
