import 'package:flutter/material.dart';

class TactilePress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final double scale;
  final double minHitSize;

  const TactilePress({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.scale = 0.97,
    this.minHitSize = 48.0,
  });

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  static const Cubic _snappyCurve = Cubic(0.32, 0.72, 0.0, 1.0);
  bool _pressed = false;

  bool get _canInteract => widget.enabled && widget.onTap != null;

  @override
  void didUpdateWidget(covariant TactilePress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canInteract && _pressed) {
      _pressed = false;
    }
  }

  void _setPressed(bool next) {
    if (_pressed == next) return;
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveScale =
        (_pressed && _canInteract && !disableAnimations) ? widget.scale : 1.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _canInteract ? widget.onTap : null,
      onTapDown: _canInteract ? (_) => _setPressed(true) : null,
      onTapUp: _canInteract ? (_) => _setPressed(false) : null,
      onTapCancel: _canInteract ? () => _setPressed(false) : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.minHitSize,
          minHeight: widget.minHitSize,
        ),
        child: Align(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: AnimatedScale(
            scale: effectiveScale,
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 120),
            curve: _snappyCurve,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
