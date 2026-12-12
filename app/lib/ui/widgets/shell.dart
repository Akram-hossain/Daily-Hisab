import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'panel.dart';

import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../theme/palette.dart';
import 'village.dart';

/// Where the app can go. One list: the bar at the bottom of a phone and
/// the rail down the side of a window are two drawings of it.
List<(IconData, IconData, String)> destinations(L l) => [
  (Icons.cottage_outlined, Icons.cottage_rounded, l.t('today')),
  (Icons.auto_stories_outlined, Icons.auto_stories_rounded, l.t('ledger')),
  (Icons.handshake_outlined, Icons.handshake_rounded, l.t('debts')),
  (Icons.insights_outlined, Icons.insights_rounded, l.t('insight')),
  (Icons.tune_outlined, Icons.tune_rounded, l.t('settings')),
];

/// Past this the window is a desktop one: the bar moves to the side and
/// the content stops stretching. Below it, a phone.
const double kWideWindow = 900;

bool isWideWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kWideWindow;

/// How wide a column of this app's content should ever get. Past this a
/// line of a ledger is a long run of empty space with a number at the
/// end of it, and the eye loses which row it is on.
const double kReadableWidth = 680;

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
                  style: AppText.tracked(
                    AppText.caption,
                    l.isBn,
                  ).copyWith(color: c.text3),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: AppText.display(
                    AppText.title,
                    l.isBn,
                  ).copyWith(color: c.text),
                ),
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
  const AppTabBar({super.key, required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  /// Tab height, and the whole bar's height including its padding and the
  /// home-indicator inset. The add button floats above the bar rather than
  /// sitting in it, so it has to know where the bar's top edge is.
  static const double tabHeight = 46;

  /// The gap above the icons. It clears the notch: the bite reaches
  /// [_notchRadius] + [_notchCentreY] below the bar's top edge and the
  /// middle tab sits directly under it, so with the old 11 the debts
  /// icon was pressed against the curve.
  static const double _topInset = 21;

  static double heightOf(BuildContext context) =>
      tabHeight +
      _topInset +
      13 +
      MediaQuery.paddingOf(context).bottom * 0.5 +
      1;

  /// How far the add button's circle reaches past the bar's top edge,
  /// and how much wider than the button the bite out of the bar is. The
  /// button is 56 across and dips 12 into the bar — see app.dart, which
  /// places it from [heightOf].
  static const double _notchRadius = 34;
  static const double _notchCentreY = -16;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final items = destinations(l);

    final height = heightOf(context);

    // Every tab gets the same width. The add button used to take a slot in
    // the middle of the row, which worked while there were four tabs and
    // left three on one side and two on the other once there were five.
    // It floats above the bar now, so the row is only ever tabs — and the
    // bar curves away from it rather than running straight underneath.
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final notch = Rect.fromCircle(
          center: Offset(width / 2, _notchCentreY),
          radius: _notchRadius,
        );
        final outline = const CircularNotchedRectangle().getOuterPath(
          Offset.zero & Size(width, height),
          notch,
        );

        return SizedBox(
          height: height,
          child: Stack(
            children: [
              ClipPath(
                clipper: _BarShape(outline),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Glass, then gloss: the blur behind it softens
                      // whatever scrolls under, and these are the light
                      // lying on top.
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: glossGradient(
                            c.bar.withValues(alpha: 0.72),
                            dark: dark,
                            lift: 1.6,
                          ),
                        ),
                      ),
                      // A broad sheen across the middle and a tighter one
                      // riding the top edge: water reads as wet because
                      // the light on it is in two layers, a soft one in
                      // the body and a sharp one at the surface.
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, -1.1),
                            radius: 1.25,
                            colors: [
                              Colors.white.withValues(alpha: dark ? 0.1 : 0.5),
                              Colors.white.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.75],
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(
                                alpha: dark ? 0.14 : 0.45,
                              ),
                              Colors.white.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.09],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // The hairline follows the bite, which a Border cannot do.
              Positioned.fill(
                child: CustomPaint(
                  painter: _BarEdge(
                    outline,
                    Color.lerp(c.hair, Colors.white, dark ? 0.25 : 0.55)!,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  8,
                  _topInset,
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
            ],
          ),
        );
      },
    );
  }
}

/// Clips the bar to its notched outline.
class _BarShape extends CustomClipper<Path> {
  const _BarShape(this.outline);

  final Path outline;

  @override
  Path getClip(Size size) => outline;

  @override
  bool shouldReclip(_BarShape old) => old.outline != outline;
}

/// Draws the top edge, bite included.
class _BarEdge extends CustomPainter {
  const _BarEdge(this.outline, this.colour);

  final Path outline;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = colour,
    );
  }

  @override
  bool shouldRepaint(_BarEdge old) =>
      old.outline != outline || old.colour != colour;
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
                // A heavy ring. The button sits just above the bar now
                // and is see-through, so a hairline let it dissolve into
                // whatever scrolled under it; this holds its edge.
                border: Border.all(
                  color: c.fill.withValues(alpha: lit ? 1 : 0.92),
                  width: lit ? 3.4 : 2.8,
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

/// Lets a screen send the shell to another tab.
///
/// Home has several figures that are really questions — what did the
/// week come to, how much is left — and the answer is a whole tab away.
/// Without this they are print; with it they are the way there.
class TabSwitch extends InheritedWidget {
  const TabSwitch({super.key, required this.go, required super.child});

  final ValueChanged<int> go;

  static ValueChanged<int>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabSwitch>()?.go;

  @override
  bool updateShouldNotify(TabSwitch oldWidget) => false;
}

/// The side navigation, for a window wide enough to have a side.
///
/// Same five places as the bar, written out, plus the add button — which
/// on a phone floats over the bar because the thumb is near it, and on a
/// desktop belongs at the top of the list where the pointer starts.
class AppNavRail extends StatelessWidget {
  const AppNavRail({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  static const double width = 244;
  static const double _rowHeight = 46;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final items = destinations(l);

    return ClipRect(
      child: BackdropFilter(
        // Same glass as everything else. Without the blur the village
        // behind it draws straight through, and the horizon line cutting
        // across the middle of the rail reads as a seam.
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: width,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: c.hair)),
            gradient: glossGradient(
              c.panel.withValues(alpha: dark ? 0.62 : 0.74),
              dark: dark,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Text(
                  l.t('app'),
                  style: AppText.title.copyWith(fontSize: 19),
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: l.t('newEntry'),
                icon: Icons.add_rounded,
                height: 46,
                onTap: onAdd,
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      top: _rowHeight * index,
                      left: 0,
                      right: 0,
                      height: _rowHeight,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: c.fill,
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadius.control,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < items.length; i++)
                          SizedBox(
                            height: _rowHeight,
                            child: InkWell(
                              onTap: () => onSelect(i),
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      i == index ? items[i].$2 : items[i].$1,
                                      size: 19,
                                      color: i == index ? c.onFill : c.text3,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: AnimatedDefaultTextStyle(
                                        duration: const Duration(
                                          milliseconds: 280,
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'HindSiliguri',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: i == index
                                              ? c.onFill
                                              : c.text2,
                                        ),
                                        child: Text(
                                          items[i].$3,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 11, color: c.text5),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l.t('fullyOffline'),
                      maxLines: 2,
                      style: AppText.captionSmall.copyWith(
                        color: c.text5,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
