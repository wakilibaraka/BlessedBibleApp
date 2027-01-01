import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../theme/design_tokens.dart';

enum StudySheetTab { commentary, wordStudy }

/// Two-tab switch for the verse study sheet: Commentary and Word study.
class StudyTabBar extends StatelessWidget {
  final StudySheetTab selected;
  final ValueChanged<StudySheetTab> onChanged;

  const StudyTabBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: kMinTouchTarget),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        children: [
          _StudyTabButton(
            key: const ValueKey('study_tab_commentary'),
            label: context.l10n.studyCommentaryEyebrow,
            icon: Icons.menu_book_rounded,
            selected: selected == StudySheetTab.commentary,
            onTap: () => onChanged(StudySheetTab.commentary),
          ),
          _StudyTabButton(
            key: const ValueKey('study_tab_word_study'),
            label: context.l10n.studyWordStudy,
            icon: Icons.translate_rounded,
            selected: selected == StudySheetTab.wordStudy,
            onTap: () => onChanged(StudySheetTab.wordStudy),
          ),
        ],
      ),
    );
  }
}

class _StudyTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _StudyTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface.withValues(alpha: 0.65);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: Motion.of(context, Motion.normal),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.all(3),
            constraints: const BoxConstraints(minHeight: kMinTouchTarget - 6),
            decoration: BoxDecoration(
              color: selected ? theme.primaryColor : Colors.transparent,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: foreground,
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
}
