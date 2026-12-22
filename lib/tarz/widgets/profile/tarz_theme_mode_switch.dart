import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tarz_theme_controller.dart';

/// Day / Night sürüşdürülən (drag + tap) mövzu keçidi.
///
/// Sola çəkəndə → qaranlıq rejim (`NIGHT MODE`, `t = 0.0`).
/// Sağa çəkəndə → işıqlı rejim (`DAY MODE`, `t = 1.0`).
class TarzThemeModeSwitch extends StatefulWidget {
  const TarzThemeModeSwitch({super.key});

  @override
  State<TarzThemeModeSwitch> createState() => _TarzThemeModeSwitchState();
}

class _TarzThemeModeSwitchState extends State<TarzThemeModeSwitch>
    with SingleTickerProviderStateMixin {
  static const double _width = 124;
  static const double _height = 38;
  static const double _borderWidth = 1;
  static const double _innerGap = 1.5;
  static const double _knobSize = _height - (_borderWidth * 2) - (_innerGap * 2);
  static const double _travel =
      _width - (_borderWidth * 2) - (_innerGap * 2) - _knobSize;
  static const Duration _duration = Duration(milliseconds: 220);

  late final AnimationController _controller;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _duration,
      value: TarzThemeController.instance.isDark ? 0.0 : 1.0,
    );
    TarzThemeController.instance.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    TarzThemeController.instance.removeListener(_onThemeChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (!mounted || _dragging) return;
    final target = TarzThemeController.instance.isDark ? 0.0 : 1.0;
    if ((_controller.value - target).abs() > 0.001) {
      _controller.animateTo(target, curve: Curves.easeOutCubic);
    }
  }

  void _handleTap() {
    TarzThemeController.instance.toggle();
  }

  void _handleDragStart(DragStartDetails details) {
    _dragging = true;
    _controller.stop();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final next = (_controller.value + details.delta.dx / _travel).clamp(0.0, 1.0);
    _controller.value = next;
  }

  void _handleDragEnd(DragEndDetails details) {
    _dragging = false;
    final velocity = details.primaryVelocity ?? 0.0;
    final bool targetDark;
    if (velocity < -120) {
      targetDark = true;
    } else if (velocity > 120) {
      targetDark = false;
    } else {
      targetDark = _controller.value < 0.5;
    }

    final target = targetDark ? 0.0 : 1.0;
    _controller.animateTo(target, curve: Curves.easeOutCubic);
    TarzThemeController.instance.setDark(targetDark);
  }

  void _handleDragCancel() {
    _dragging = false;
    final target = TarzThemeController.instance.isDark ? 0.0 : 1.0;
    _controller.animateTo(target, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TarzThemeController.instance,
      builder: (context, _) {
        final isDark = TarzThemeController.instance.isDark;
        return Semantics(
          button: true,
          toggled: isDark,
          label: isDark ? 'Qaranlıq rejim' : 'İşıqlı rejim',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleTap,
            onHorizontalDragStart: _handleDragStart,
            onHorizontalDragUpdate: _handleDragUpdate,
            onHorizontalDragEnd: _handleDragEnd,
            onHorizontalDragCancel: _handleDragCancel,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                final trackColor = Color.lerp(
                  const Color(0xFF000000),
                  const Color(0xFFE6E7E9),
                  t,
                )!;
                final trackBorderColor = Color.lerp(
                  const Color(0xFF2E2E35),
                  const Color(0xFFD5D7DB),
                  t,
                )!;
                final knobBorderColor = Color.lerp(
                  const Color(0xFF121212),
                  const Color(0xFFB4B7BC),
                  t,
                )!;
                final dayOpacity = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
                final nightOpacity = ((0.65 - t) / 0.65).clamp(0.0, 1.0);

                return Container(
                  width: _width,
                  height: _height,
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: trackBorderColor,
                      width: _borderWidth,
                    ),
                  ),
                  child: Stack(
                    children: [
                      if (dayOpacity > 0)
                        Positioned(
                          left: 10,
                          right: _knobSize + 4,
                          top: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: dayOpacity,
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: const Text(
                                    'DAY MODE',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                      color: Color(0xFF121212),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (nightOpacity > 0)
                        Positioned(
                          left: _knobSize + 4,
                          right: 10,
                          top: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: nightOpacity,
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: const Text(
                                    'NIGHT MODE',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: _innerGap + (_travel * t),
                        top: _innerGap,
                        width: _knobSize,
                        height: _knobSize,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: knobBorderColor,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Opacity(
                                  opacity: t.clamp(0.0, 1.0),
                                  child: const CustomPaint(
                                    size: Size(22, 22),
                                    painter: _SunOutlinePainter(),
                                  ),
                                ),
                                Opacity(
                                  opacity: (1.0 - t).clamp(0.0, 1.0),
                                  child: const CustomPaint(
                                    size: Size(22, 22),
                                    painter: _MoonStarsOutlinePainter(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _SunOutlinePainter extends CustomPainter {
  const _SunOutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = const Color(0xFF121212)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, 4.1, paint);

    const rayStart = 6.2;
    const rayEnd = 8.9;
    for (var i = 0; i < 8; i++) {
      final angle = i * (math.pi / 4);
      final dx = math.cos(angle);
      final dy = math.sin(angle);
      canvas.drawLine(
        Offset(center.dx + dx * rayStart, center.dy + dy * rayStart),
        Offset(center.dx + dx * rayEnd, center.dy + dy * rayEnd),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SunOutlinePainter oldDelegate) => false;
}

class _MoonStarsOutlinePainter extends CustomPainter {
  const _MoonStarsOutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF121212)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final outer = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width * 0.42, size.height * 0.54),
          radius: 7.4,
        ),
      );
    final inner = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width * 0.58, size.height * 0.42),
          radius: 6.2,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, inner);
    canvas.drawPath(crescent, paint);

    _drawFourPointStar(
      canvas,
      Offset(size.width * 0.67, size.height * 0.30),
      2.6,
      paint,
    );
    _drawFourPointStar(
      canvas,
      Offset(size.width * 0.80, size.height * 0.18),
      1.9,
      paint,
    );
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final innerR = radius * 0.32;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + innerR, center.dy - innerR)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx + innerR, center.dy + innerR)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - innerR, center.dy + innerR)
      ..lineTo(center.dx - radius, center.dy)
      ..lineTo(center.dx - innerR, center.dy - innerR)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MoonStarsOutlinePainter oldDelegate) => false;
}
