import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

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
  });

  final String caption;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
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
                  caption.toUpperCase(),
                  style: AppText.caption.copyWith(color: c.text3),
                ),
                const SizedBox(height: 6),
                Text(title, style: AppText.title.copyWith(color: c.text)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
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
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final items = [
      (Icons.home_outlined, Icons.home, l.t('today')),
      (Icons.receipt_long_outlined, Icons.receipt_long, l.t('ledger')),
      (Icons.handshake_outlined, Icons.handshake, l.t('debts')),
      null,
      (Icons.bar_chart_outlined, Icons.bar_chart, l.t('insight')),
      (Icons.adjust_outlined, Icons.adjust, l.t('limits')),
    ];

    // The add button is drawn rising out of the bar. It used to do that
    // with a Transform inside the bar, which moved the paint but not the
    // box that collects taps: the top third of the circle hung outside the
    // bar and simply ignored a finger. Here the bar is inset by that much
    // instead and the button is a sibling, so the whole circle is inside
    // something that can be tapped.
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: _addOverhang),
          child: ClipRect(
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
                    top: BorderSide(
                      color: Color.lerp(c.hair, Colors.white, 0.25)!,
                    ),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(
                  8,
                  11,
                  8,
                  13 + MediaQuery.paddingOf(context).bottom * 0.5,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: items[i] == null
                            // Holds the slot open; the button is above.
                            ? const SizedBox(height: _addSize)
                            : _Tab(
                                item: items[i]!,
                                selected: _tabIndex(i) == index,
                                onTap: () => onSelect(_tabIndex(i)),
                              ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _addSize,
          child: Center(
            // The glow sits outside the clip, since ClipOval would cut a
            // shadow drawn inside it.
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: c.fill.withValues(alpha: 0.33),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: _AddButton(onTap: onAdd),
            ),
          ),
        ),
      ],
    );
  }

  /// How far the add button rises above the bar, and how wide it is.
  static const double _addOverhang = 19;
  static const double _addSize = 56;

  /// The raised add button sits in the middle of five slots but is not a
  /// tab, so slots 3 and 4 map to tabs 2 and 3.
  /// The bar has one slot that holds no tab — the gap the add button
  /// rises through — so every slot past it names a tab one lower.
  static const _gapSlot = 3;

  int _tabIndex(int slot) => slot > _gapSlot ? slot - 1 : slot;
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
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.72,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatefulWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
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
