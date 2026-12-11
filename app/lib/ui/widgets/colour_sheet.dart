import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../theme/palette.dart';
import 'panel.dart';
import 'sheet.dart';

/// Three sliders rather than a colour wheel: a wheel wants a precise
/// drag on a small glass surface, and this is a thing somebody sets once.
/// Hue, richness, brightness — each is one word and one direction.
class ColourSheet extends StatefulWidget {
  const ColourSheet({super.key, required this.initial});

  final Color initial;

  @override
  State<ColourSheet> createState() => _ColourSheetState();
}

class _ColourSheetState extends State<ColourSheet> {
  late HSLColor _hsl = HSLColor.fromColor(widget.initial);

  Color get _colour => _hsl.toColor();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return AppSheet(
      title: l.t('pickColour'),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: _colour,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.hair),
                    boxShadow: [
                      BoxShadow(
                        color: _colour.withValues(alpha: 0.4),
                        blurRadius: 26,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _Slide(
                label: l.t('hue'),
                value: _hsl.hue / 360,
                track: const [
                  Color(0xFFE2655F),
                  Color(0xFFE5B65C),
                  Color(0xFF9BD35F),
                  Color(0xFF5FD39B),
                  Color(0xFF5BA8E8),
                  Color(0xFFB07FE8),
                  Color(0xFFE2655F),
                ],
                onChanged: (v) =>
                    setState(() => _hsl = _hsl.withHue(v * 360)),
              ),
              _Slide(
                label: l.t('saturation'),
                value: _hsl.saturation,
                track: [
                  _hsl.withSaturation(0).toColor(),
                  _hsl.withSaturation(1).toColor(),
                ],
                onChanged: (v) =>
                    setState(() => _hsl = _hsl.withSaturation(v)),
              ),
              _Slide(
                label: l.t('lightness'),
                value: _hsl.lightness,
                track: [
                  Colors.black,
                  _hsl.withLightness(0.5).toColor(),
                  Colors.white,
                ],
                onChanged: (v) => setState(
                    () => _hsl = _hsl.withLightness(v.clamp(0.08, 0.95))),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                height: 52,
                label: l.t('useColour'),
                onTap: () => Navigator.of(context).pop(_colour),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled slider on a painted track, so the track itself shows what
/// moving it will do.
class _Slide extends StatelessWidget {
  const _Slide({
    required this.label,
    required this.value,
    required this.track,
    required this.onChanged,
  });

  final String label;
  final double value;
  final List<Color> track;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Caption(label, small: true),
          const SizedBox(height: 8),
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 14,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: track),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: c.hair),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 0,
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 10),
                  thumbColor: Colors.white,
                ),
                child: Slider(value: value, onChanged: onChanged),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


/// Opens the mixer and gives back what was chosen, or null.
Future<Color?> pickColour(BuildContext context, Color initial) =>
    showAppSheet<Color>(
      context,
      builder: (_) => ColourSheet(initial: initial),
    );
