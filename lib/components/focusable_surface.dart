import 'package:flutter/material.dart';

class FocusableSurface extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final BorderRadius borderRadius;

  final bool autofocus;
  final FocusNode? focusNode;

  final bool showBorder;

  final EdgeInsetsGeometry? padding;

  final Color? focusBackgroundColor;
  final Color? focusBorderColor;
  final Color? focusShadowColor;
  final Color? unfocusBackgroundColor;

  const FocusableSurface({
    super.key,
    required this.child,
    this.onPressed,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.autofocus = false,
    this.focusNode,

    this.showBorder = true,

    this.padding = const EdgeInsets.all(8),

    this.focusBackgroundColor,
    this.focusBorderColor,
    this.focusShadowColor,
    this.unfocusBackgroundColor,
  });

  @override
  State<FocusableSurface> createState() => _FocusableSurfaceState();
}

class _FocusableSurfaceState extends State<FocusableSurface> {
  bool _focused = false;
  bool _showFocus = false;
  DateTime? _lastActivateTime;

  void _handleFocusChange(bool focused) {
    if (_focused == focused) return;
    setState(() => _focused = focused);
  }

  void _handleShowFocus(bool show) {
    if (_showFocus == show) return;
    setState(() => _showFocus = show);
  }

  void _activate() {
    final now = DateTime.now();
    if (_lastActivateTime != null &&
        now.difference(_lastActivateTime!) < const Duration(milliseconds: 300)) {
      return;
    }
    _lastActivateTime = now;
    
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bool showTvStyle = _focused && _showFocus;

    final effectiveUnfocusBg =
        widget.unfocusBackgroundColor ?? Colors.transparent;
    final effectiveFocusBg = widget.focusBackgroundColor ?? Colors.transparent;

    final effectiveFocusBorder =
        widget.focusBorderColor ?? const Color(0xB3FFFFFF);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _activate,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onFocusChange: _handleFocusChange,
        onShowFocusHighlight: _handleShowFocus,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: AnimatedScale(
          scale: showTvStyle ? 1.08 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              color: _focused ? effectiveFocusBg : effectiveUnfocusBg,
              borderRadius: widget.borderRadius,
              border:
                  widget.showBorder
                      ? (_focused
                          ? Border.all(color: effectiveFocusBorder, width: 2)
                          : Border.all(color: Colors.transparent, width: 1.0))
                      : null,

              boxShadow:
                  _focused
                      ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 18,
                          spreadRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                      : null,
            ),
            child: Padding(
              padding: widget.padding ?? const EdgeInsets.all(8),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
