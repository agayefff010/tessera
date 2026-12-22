import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/tarz_colors.dart';

/// Ekranın ortasında qısa müddət görünən incə yarı-şəffaf bildiriş kartı.
abstract final class TarzFlashMessage {
  static OverlayEntry? _current;

  static void show(
    BuildContext context,
    String message, {
    Duration visibleFor = const Duration(milliseconds: 1200),
  }) {
    if (_current?.mounted ?? false) _current!.remove();
    _current = null;

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _FlashMessageBubble(
        message: message,
        visibleFor: visibleFor,
        onDismissed: () {
          if (entry.mounted) entry.remove();
          if (_current == entry) _current = null;
        },
      ),
    );

    _current = entry;
    overlay.insert(entry);
  }
}

class _FlashMessageBubble extends StatefulWidget {
  const _FlashMessageBubble({
    required this.message,
    required this.visibleFor,
    required this.onDismissed,
  });

  final String message;
  final Duration visibleFor;
  final VoidCallback onDismissed;

  @override
  State<_FlashMessageBubble> createState() => _FlashMessageBubbleState();
}

class _FlashMessageBubbleState extends State<_FlashMessageBubble>
    with SingleTickerProviderStateMixin {
  static final BorderRadius _borderRadius = BorderRadius.circular(14);

  late final AnimationController _controller;
  late final CurvedAnimation _opacity;
  late final CurvedAnimation _scaleCurve;
  late final CurvedAnimation _slideCurve;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _scaleCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
    _slideCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(_scaleCurve);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(_slideCurve);

    _controller.forward();
    _dismissTimer = Timer(widget.visibleFor, _dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted) return;
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _opacity.dispose();
    _scaleCurve.dispose();
    _slideCurve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;

    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox.expand(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FadeTransition(
                opacity: _opacity,
                child: SlideTransition(
                  position: _slide,
                  child: ScaleTransition(
                    scale: _scale,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: _borderRadius,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: c.isDark ? 0.36 : 0.08,
                            ),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: c.isDark ? 0.2 : 0.04,
                            ),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: _borderRadius,
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 300),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: c.surface.withValues(alpha: 0.93),
                              borderRadius: _borderRadius,
                              border: Border.all(color: c.border, width: 1),
                            ),
                            child: Text(
                              widget.message,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: c.ink,
                                height: 1.25,
                                letterSpacing: -0.1,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
