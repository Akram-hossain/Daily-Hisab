import 'package:flutter/material.dart';

/// A tap target that answers the finger.
///
/// A bare GestureDetector shows nothing at all when it is pressed, so a tap
/// on a custom-painted tile — a category, a colour swatch, a filter chip —
/// looked identical whether it had registered or not. This dips and shrinks
/// the child while it is held, which is the whole of the feedback: it says
/// "I felt that" before the action it triggers has finished.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.95,
  });

  final Widget child;

  /// Null disables the target: no feedback, no callback.
  final VoidCallback? onTap;

  /// How far it shrinks while held. Small tiles want to move less.
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      // Opaque so the gaps inside a tile still belong to it.
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _down ? 0.7 : 1,
          duration: const Duration(milliseconds: 90),
          child: widget.child,
        ),
      ),
    );
  }
}
