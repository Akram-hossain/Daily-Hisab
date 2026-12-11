import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../settings_screen.dart';

import 'panel.dart';

import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../theme/palette.dart';
import 'village.dart';

/// Large title + optional trailing control, with the village behind it.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.caption,
    required this.title,
    this.trailing,
    this.showSettings = false,
  });

  final String caption;
  final String title;
  final Widget? trailing;

  /// Settings used to hang off the header of one screen, Today, so from
  /// any other tab you had to go back there first to reach it. Every tab
  /// screen passes this instead, and the gear sits at the end of the row
  /// whether or not the screen has an action of its own. Pushed pages
  /// leave it off: they have a close button, and settings is one tap
  /// behind them.
  final bool showSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.isBn ? caption : caption.toUpperCase(),
                  style: AppText.tracked(AppText.caption, l.isBn)
                      .copyWith(color: c.text3),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: AppText.display(AppText.title, l.isBn)
                      .copyWith(color: c.text),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
          if (showSettings) ...[
            if (trailing != null) const SizedBox(width: 10),
            RoundIconButton(
              icon: Icons.settings_outlined,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.panel,
      shape: const CircleBorder(),
      elevation: Theme.of(context).brightness == Brightness.dark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 19, color: c.textBright),
        ),
      ),
    );
  }
}

/// Wraps a screen body with the base colour and the village artwork.
class VillageScaffold extends StatelessWidget {
  const VillageScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.c.base,
      child: Stack(children: [const VillageBackground(), child]),
    );
  }
}

class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.index,
    required this.onSelect,
  });

  final int index;
  final ValueChanged<int> onSelect;

  /// Tab height, and the whole bar's height including its padding and the
  /// home-indicator inset. The add button floats above the bar rather than
  /// sitting in it, so it has to know where the bar's top edge is.
  static const double tabHeight = 46;

  static double heightOf(BuildContext context) =>
      tabHeight + 11 + 13 + MediaQuery.paddingOf(context).bottom * 0.5 + 1;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final items = [
      (Icons.home_outlined, Icons.home, l.t('today')),
      (Icons.receipt_long_outlined, Icons.receipt_long, l.t('ledger')),
      (Icons.handshake_outlined, Icons.handshake, l.t('debts')),
      (Icons.bar_chart_outlined, Icons.bar_chart, l.t('insight')),
      (Icons.adjust_outlined, Icons.adjust, l.t('limits')),
    ];

    // Every tab gets the same width. The add button used to take a slot in
    // the middle of the row, which worked while there were four tabs and
    // left three on one side and two on the other once there were five.
    // It floats above the bar now, so the row is only ever tabs.
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            // Glass, then gloss: the blur behind it softens whatever
            // scrolls under, and this is the light lying on top.
            gradient: glossGradient(
              c.bar.withValues(alpha: 0.72),
              dark: Theme.of(context).brightness == Brightness.dark,
              lift: 1.6,
            ),
            border: Border(
              top: BorderSide(color: Color.lerp(c.hair, Colors.white, 0.25)!),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            8,
            11,
            8,
            13 + MediaQuery.paddingOf(context).bottom * 0.5,
          ),
          child: SizedBox(
            height: tabHeight,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _Tab(
                      item: items[i],
                      selected: i == index,
                      onTap: () => onSelect(i),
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

class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.selected, required this.onTap});

  final (IconData, IconData, String) item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = selected ? c.accent : c.text4;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? item.$2 : item.$1, size: 21, color: color),
            const SizedBox(height: 6),
            Text(
              item.$3.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'HindSiliguri',
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: context.l.isBn ? 0 : 0.72,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The raised add button. It is placed by the shell, over the page and
/// above the bar, because anything drawn outside its parent's box is
/// painted but never tapped — the bug that made the top of this circle
/// dead for a while.
class AddButton extends StatefulWidget {
  const AddButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<AddButton> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final onTap = widget.onTap;
    // Wet glass: under the pointer a bright spot rises through the fill and
    // the ring sharpens, the way light moves on water when it is tilted.
    final lit = _hover || _down;
    // Glass: the screen behind it is blurred and tinted rather than
    // covered, so the button belongs to the page instead of sitting on
    // top of it. The ring and the inner highlight are what keep it
    // readable once the fill is see-through.
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _down ? 0.94 : (_hover ? 1.04 : 1),
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    c.fill.withValues(alpha: lit ? 0.82 : 0.62),
                    c.fill.withValues(alpha: lit ? 0.5 : 0.34),
                  ],
                ),
                border: Border.all(
                  color: c.fill.withValues(alpha: lit ? 1 : 0.75),
                  width: lit ? 1.4 : 1,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // The highlight itself: a soft pool near the top left
                  // that only appears under the pointer.
                  AnimatedOpacity(
                    opacity: lit ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-0.45, -0.6),
                          radius: 0.95,
                          colors: [
                            Colors.white.withValues(alpha: 0.5),
                            Colors.white.withValues(alpha: 0.08),
                            Colors.white.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.45, 1],
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onTap,
                      onTapDown: (_) => setState(() => _down = true),
                      onTapUp: (_) => setState(() => _down = false),
                      onTapCancel: () => setState(() => _down = false),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(Icons.add, size: 26, color: c.onFill),
                      ),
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
