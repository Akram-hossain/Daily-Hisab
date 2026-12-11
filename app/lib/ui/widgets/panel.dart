import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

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
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: glass || dark ? null : c.panelShadow,
        // In dark mode the edge light is painted as a gradient instead of a
        // top-only border: BoxDecoration requires a uniform border whenever
        // borderRadius is set, and a one-sided border asserts at runtime.
        gradient: dark && !glass
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.012, 0.03],
                colors: [
                  Color.lerp(color, Colors.white, 0.07)!,
                  color,
                  color,
                ],
              )
            : null,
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

/// Tiny uppercase label. Stays at w600 so the titles keep their weight.
class Caption extends StatelessWidget {
  const Caption(this.text, {super.key, this.accent = false, this.small = false});

  final String text;
  final bool accent;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Text(
      text.toUpperCase(),
      style: (small ? AppText.captionSmall : AppText.caption).copyWith(
        color: accent ? c.accent : c.text3,
      ),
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
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.fill,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: c.onFill),
                const SizedBox(width: 8),
              ],
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: c.onFill,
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
