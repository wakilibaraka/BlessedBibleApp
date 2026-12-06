import 'package:flutter/material.dart';

/// The reflection under the Verse of the Day card.
///
/// Shown whole: the card scrolls, so clamping the excerpt to a fixed number of
/// lines used to end long commentaries with an ellipsis, which reads like the
/// entry itself ran out. The pool only offers entries with real prose, so
/// whatever arrives here is worth the space.
class VotdReflection extends StatelessWidget {
  final String excerpt;

  const VotdReflection({super.key, required this.excerpt});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      excerpt,
      style: theme.textTheme.bodySmall?.copyWith(
        height: 1.60,
        color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.82),
      ),
    );
  }
}
