import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../theme/palette.dart';
import 'panel.dart';
import 'shell.dart';

/// Opens a drawer. Every drawer in the app comes through here, so they
/// all rise the same way, sit on the same surface and are dismissed the
/// same way.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    sheetAnimationStyle: kSheetMotion,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    // On a wide window the drawer stays a drawer's width and comes up in
    // the middle, rather than stretching across the monitor.
    constraints: const BoxConstraints(maxWidth: 560),
    builder: builder,
  );
}

/// The drawer itself: one surface, one header, one way out.
///
/// The drawers had drifted apart — most were attached to the bottom edge
/// with a 34pt top radius, one floated as a card with a 26pt radius all
/// round, and the only way to shut any of them was to guess that the
/// scrim or a downward drag would do it. There is a close button now, in
/// the top right of all of them.
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.leading,
    this.action,
    this.topInset = 80,
  });

  final String title;
  final String? subtitle;

  /// A control that belongs beside the title rather than in the body —
  /// the expense/income switch, for instance.
  final Widget? leading;

  /// An extra round button to the left of the close button.
  final Widget? action;

  final Widget child;

  /// How much of the screen is left showing above the drawer.
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      // Lifts clear of the keyboard, so a field never ends up under it.
      padding: EdgeInsets.only(
        top: topInset,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ClipRSuperellipse(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            decoration: BoxDecoration(
              gradient: glossGradient(
                // Lighter than it was: the drawer is glass over the
                // page, not a card laid on top of it.
                c.panel.withValues(alpha: dark ? 0.76 : 0.84),
                dark: dark,
                lift: 1.3,
              ),
              border: Border(
                top: BorderSide(
                  color: Color.lerp(c.hair, Colors.white, 0.22)!,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.faint,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 16, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: AppText.display(
                                  AppText.sheetTitle,
                                  context.l.isBn,
                                ).copyWith(color: c.text),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  subtitle!,
                                  style: AppText.rowSub
                                      .copyWith(color: c.text3),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (leading != null) ...[
                          const SizedBox(width: 10),
                          leading!,
                        ],
                        if (action != null) ...[
                          const SizedBox(width: 8),
                          action!,
                        ],
                        const SizedBox(width: 8),
                        RoundIconButton(
                          icon: Icons.close,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  Flexible(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
