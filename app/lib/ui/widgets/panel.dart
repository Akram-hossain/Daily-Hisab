import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../theme/palette.dart';

/// A surface. No borders anywhere in this app: panels separate from the
/// background by shadow in light mode and by a top edge light in dark.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.margin = const EdgeInsets.fromLTRB(18, 18, 18, 0),
    this.radius = 28,
    this.glass = false,
    this.sunken = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double radius;

  /// Lets the village artwork show through — used on the hero panels.
  final bool glass;
  final bool sunken;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = glass
        ? c.glass
        : sunken
            ? c.sunken
            : c.panel;

    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: glass || dark ? null : c.panelShadow,
        // The gloss: a lit hairline along the top edge, then a sheen that
        // falls away over the upper third. It is painted as a gradient
        // rather than a one-sided border because BoxDecoration demands a
        // uniform border whenever borderRadius is set, and a top-only one
        // asserts at runtime.
        gradient: glossGradient(color, dark: dark),
      ),
      child: child,
    );

    if (glass) {
      surface = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: surface,
        ),
      );
    }

    return Padding(padding: margin, child: surface);
  }
}

/// The sheen that makes a surface read as glass rather than paint: a lit
/// top edge, a soft fall-off beneath it, and a slight darkening at the
/// foot, which is how a curved wet surface catches a light above it.
LinearGradient glossGradient(Color base, {required bool dark, double lift = 1}) {
  final top = dark ? 0.085 * lift : 0.55 * lift;
  final sheen = dark ? 0.03 * lift : 0.22 * lift;
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, 0.015, 0.34, 1],
    colors: [
      Color.lerp(base, Colors.white, top)!,
      Color.lerp(base, Colors.white, sheen)!,
      base,
      dark ? Color.lerp(base, Colors.black, 0.05)! : base,
    ],
  );
}

/// Tiny uppercase label. Stays at w600 so the titles keep their weight.
class Caption extends StatelessWidget {
  const Caption(this.text, {super.key, this.accent = false, this.small = false});

  final String text;
  final bool accent;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Text(
      // Upper case is a Latin idea; Bengali has no second case, so the
      // call does nothing there, and the tracking that goes with small
      // caps would only pull its conjuncts apart.
      l.isBn ? text : text.toUpperCase(),
      style: AppText.tracked(
        small ? AppText.captionSmall : AppText.caption,
        l.isBn,
      ).copyWith(color: accent ? c.accent : c.text3),
    );
  }
}

class Hair extends StatelessWidget {
  const Hair({super.key, this.margin = const EdgeInsets.symmetric(vertical: 18)});

  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, margin: margin, color: context.c.faint);
}

/// 3px bar. Thin reads as a precision instrument; thick reads as a game.
class Track extends StatelessWidget {
  const Track({super.key, required this.ratio, this.color, this.height = 3});

  final double ratio;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Container(color: c.faint),
            FractionallySizedBox(
              widthFactor: ratio.clamp(0.0, 1.0),
              child: Container(color: color ?? c.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.height = 50,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final double height;

  /// Swaps the icon for a spinner and refuses taps. The label is the
  /// caller's to change — a button that says what it is doing reads
  /// better than one that only spins.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final live = onTap != null && !busy;
    return Material(
      color: live ? c.fill : c.fill.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy) ...[
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: c.onFill,
                  ),
                ),
                const SizedBox(width: 10),
              ] else if (icon != null) ...[
                Icon(icon, size: 16, color: c.onFill),
                const SizedBox(width: 8),
              ],
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: c.onFill,
                  fontFamily: 'HindSiliguri',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.72,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, this.onTap, this.icon});

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: c.faint),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: c.text),
              const SizedBox(width: 8),
            ],
            Text(
              label.toUpperCase(),
              style: TextStyle(
                color: c.text,
                fontFamily: 'HindSiliguri',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.72,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
