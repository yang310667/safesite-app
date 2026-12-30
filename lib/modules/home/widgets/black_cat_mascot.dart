import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

enum BlackCatAction { running, sitting, yawning, lickingPaw, happyHop }

/// Original 2D minimalist cartoon black cat mascot for the Home Dashboard footer.
///
/// Design & technical guarantees:
/// - 100% original CustomPainter vector artwork (zero external assets/APIs/network).
/// - Dedicated bottom runway on Home only; never overlaps KPIs, buttons, or BottomNav.
/// - Automatically stops animations when leaving Home tab, app enters background,
///   user disables mascot in settings, or OS "Reduce Motion" is enabled.
class BlackCatMascot extends StatefulWidget {
  /// True only while the Home tab is the active tab.
  final bool isHomeTabActive;

  /// User preference toggle from Personal Settings (`AccountProfileView`).
  final bool enabled;

  /// Optional seed for deterministic behavior in tests.
  final int? randomSeed;

  /// When false (default), avoids infinite ticker loops inside `flutter test`
  /// `pumpAndSettle()` calls; real Android/iOS runs always animate smoothly.
  final bool allowRepeatInTests;

  const BlackCatMascot({
    super.key,
    required this.isHomeTabActive,
    required this.enabled,
    this.randomSeed,
    this.allowRepeatInTests = false,
  });

  @override
  State<BlackCatMascot> createState() => _BlackCatMascotState();
}

class _BlackCatMascotState extends State<BlackCatMascot>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _ticker;
  late final math.Random _rng;

  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;
  double _xFraction = 0.22; // Normalized [0.08 .. 0.92]
  bool _facingRight = true;
  BlackCatAction _action = BlackCatAction.running;
  bool _wearingHelmet = true;

  double _phase = 0.0;
  double _stateTimer = 0.0;
  double _nextStateDuration = 3.2;
  double _blinkTimer = 0.0;
  double _blinkProgress = 0.0;
  double _heartBurstProgress = 0.0; // > 0 while hearts float upward
  String _bubbleText = '';

  Duration _lastTick = Duration.zero;
  bool _reduceMotion = false;

  static const List<String> _safetyCheers = [
    '喵～安全帽戴好囉！',
    '巡檢辛苦了 ♡',
    '工地安全第一！',
    '喵嗚～保持警覺！',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rng = math.Random(widget.randomSeed ?? 42);
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..addListener(_onFrame);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncTickerState();
  }

  @override
  void didUpdateWidget(covariant BlackCatMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isHomeTabActive != widget.isHomeTabActive ||
        oldWidget.enabled != widget.enabled) {
      _syncTickerState();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    _syncTickerState();
  }

  bool get _isHeadlessFlutterTest {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  bool get _shouldAnimate =>
      widget.enabled &&
      widget.isHomeTabActive &&
      _lifecycleState == AppLifecycleState.resumed &&
      !_reduceMotion &&
      (widget.allowRepeatInTests || !_isHeadlessFlutterTest);

  void _syncTickerState() {
    if (_shouldAnimate) {
      if (!_ticker.isAnimating) {
        _lastTick = Duration.zero;
        _ticker.repeat();
      }
    } else {
      if (_ticker.isAnimating) {
        _ticker.stop();
      }
      _lastTick = Duration.zero;
    }
  }

  void _onFrame() {
    final elapsed = _ticker.lastElapsedDuration ?? Duration.zero;
    double dt = 0.016;
    if (_lastTick != Duration.zero && elapsed > _lastTick) {
      dt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
      dt = dt.clamp(0.001, 0.05);
    }
    _lastTick = elapsed;

    _phase += dt * 7.5;
    _stateTimer += dt;
    _blinkTimer += dt;

    // Periodic natural blink every ~3.4 seconds
    if (_blinkTimer > 3.4) {
      final b = (_blinkTimer - 3.4) / 0.18;
      if (b >= 1.0) {
        _blinkTimer = 0.0;
        _blinkProgress = 0.0;
      } else {
        _blinkProgress = math.sin(b * math.pi);
      }
    }

    // Heart burst decay after tap
    if (_heartBurstProgress > 0) {
      _heartBurstProgress = (_heartBurstProgress - dt * 0.72).clamp(0.0, 1.0);
      if (_heartBurstProgress == 0) {
        _bubbleText = '';
      }
    }

    // Behavior transitions
    if (_action == BlackCatAction.running) {
      const double speed = 0.15; // fraction of runway width per second
      _xFraction += (_facingRight ? 1 : -1) * speed * dt;
      if (_xFraction >= 0.91) {
        _xFraction = 0.91;
        _facingRight = false;
      } else if (_xFraction <= 0.09) {
        _xFraction = 0.09;
        _facingRight = true;
      }
    }

    if (_stateTimer >= _nextStateDuration) {
      _pickNextAction();
    }

    if (mounted) setState(() {});
  }

  void _pickNextAction() {
    _stateTimer = 0.0;
    if (_action == BlackCatAction.running) {
      final roll = _rng.nextDouble();
      if (roll < 0.42) {
        _action = BlackCatAction.sitting;
        _nextStateDuration = 2.0 + _rng.nextDouble() * 1.4;
      } else if (roll < 0.72) {
        _action = BlackCatAction.yawning;
        _nextStateDuration = 1.9 + _rng.nextDouble() * 0.7;
      } else {
        _action = BlackCatAction.lickingPaw;
        _nextStateDuration = 2.2 + _rng.nextDouble() * 1.0;
      }
    } else {
      _action = BlackCatAction.running;
      _nextStateDuration = 2.8 + _rng.nextDouble() * 2.4;
      // Occasionally put on or take off the yellow safety helmet
      if (_rng.nextDouble() < 0.45) {
        _wearingHelmet = !_wearingHelmet;
      }
    }
  }

  void _handleCatTap() {
    setState(() {
      _action = _reduceMotion
          ? BlackCatAction.sitting
          : BlackCatAction.happyHop;
      _stateTimer = 0.0;
      _nextStateDuration = 1.35;
      _heartBurstProgress = 1.0;
      _wearingHelmet = true; // Playfully puts on the yellow safety helmet!
      _bubbleText = _safetyCheers[_rng.nextInt(_safetyCheers.length)];
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return const SizedBox.shrink();
    }

    return Container(
      key: const Key('home_black_cat_mascot'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pets_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              const Flexible(
                child: Text(
                  'SafeSite 巡檢小黑貓',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _reduceMotion ? '已依系統減少動態' : '輕點互動 · 巡檢中',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 70,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final catSize = 54.0;
                final centerX = (width * _xFraction).clamp(
                  catSize / 2 + 4,
                  math.max(catSize / 2 + 4, width - catSize / 2 - 4),
                );

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Minimal ground line + tiny subtle safety cones on runway ends
                    Positioned(
                      left: 4,
                      right: 4,
                      bottom: 4,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBorder.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // Interactive Black Cat positioned smoothly along runway
                    Positioned(
                      left: centerX - catSize / 2,
                      bottom: 5,
                      child: Semantics(
                        label: 'SafeSite 小黑貓吉祥物，點擊互動',
                        button: true,
                        child: GestureDetector(
                          key: const Key('black_cat_tap_target'),
                          behavior: HitTestBehavior.opaque,
                          onTap: _handleCatTap,
                          child: SizedBox(
                            width: catSize,
                            height: 60,
                            child: CustomPaint(
                              painter: _BlackCatPainter(
                                action: _reduceMotion
                                    ? BlackCatAction.sitting
                                    : _action,
                                facingRight: _facingRight,
                                phase: _reduceMotion ? 0.0 : _phase,
                                blinkProgress: _reduceMotion
                                    ? 0.0
                                    : _blinkProgress,
                                wearingHelmet: _wearingHelmet,
                                heartBurstProgress: _heartBurstProgress,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Playful short toast bubble on tap (never blocks other UI)
                    if (_bubbleText.isNotEmpty)
                      Positioned(
                        left: (centerX - 66)
                            .clamp(0.0, math.max(0.0, width - 136))
                            .toDouble(),
                        top: -2,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: _reduceMotion
                                ? 1.0
                                : (_heartBurstProgress * 1.4).clamp(0.0, 1.0),
                            child: Container(
                              key: const Key('black_cat_heart_bubble'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySurface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.primaryBorder,
                                ),
                              ),
                              child: Text(
                                _bubbleText,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BlackCatPainter extends CustomPainter {
  final BlackCatAction action;
  final bool facingRight;
  final double phase;
  final double blinkProgress;
  final bool wearingHelmet;
  final double heartBurstProgress;

  _BlackCatPainter({
    required this.action,
    required this.facingRight,
    required this.phase,
    required this.blinkProgress,
    required this.wearingHelmet,
    required this.heartBurstProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final furPaint = Paint()
      ..color = const Color(0xFF1A1E26)
      ..style = PaintingStyle.fill;
    final furHighlight = Paint()
      ..color = const Color(0xFF2B3240)
      ..style = PaintingStyle.fill;
    final innerEarPaint = Paint()
      ..color = const Color(0xFFD98B96)
      ..style = PaintingStyle.fill;
    final yellowEyePaint = Paint()
      ..color = const Color(0xFFFACC15)
      ..style = PaintingStyle.fill;
    final pupilPaint = Paint()
      ..color = const Color(0xFF111827)
      ..style = PaintingStyle.fill;
    final shinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final tailStroke = Paint()
      ..color = const Color(0xFF1A1E26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    final cx = size.width * 0.5;
    final groundY = size.height - 2;

    // Gentle shadow beneath cat
    final hopOffset = action == BlackCatAction.happyHop
        ? (math.sin(phase * 1.4).abs() * 7.5)
        : (action == BlackCatAction.running
              ? (math.sin(phase * 2.0).abs() * 2.2)
              : 0.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY - 1),
        width: (26 - hopOffset * 0.6).clamp(16.0, 28.0).toDouble(),
        height: 4.5,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );

    canvas.save();
    canvas.translate(cx, groundY - hopOffset);
    if (!facingRight) {
      canvas.scale(-1.0, 1.0);
    }

    // 1. Naturally swaying tail behind body
    final tailSwing = math.sin(phase * 0.85) * 6.0;
    final tailPath = Path()
      ..moveTo(-10, -10)
      ..cubicTo(
        -22,
        -12 + tailSwing * 0.4,
        -24,
        -26 + tailSwing,
        -17 + tailSwing * 0.35,
        -31,
      );
    canvas.drawPath(tailPath, tailStroke);

    // 2. Body (running oblong vs cute seated teardrop)
    final isSeated =
        action == BlackCatAction.sitting ||
        action == BlackCatAction.yawning ||
        action == BlackCatAction.lickingPaw;
    if (isSeated) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-2, -12), width: 21, height: 22),
        furPaint,
      );
      // Tucked front paws
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(4, -3.5), width: 8, height: 5),
        furHighlight,
      );
    } else {
      // Running / Hopping body
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-14, -20, 26, 15),
          const Radius.circular(8),
        ),
        furPaint,
      );
      // Animated little legs
      final stride = math.sin(phase * 2.0) * 4.5;
      final legPaint = Paint()
        ..color = const Color(0xFF1A1E26)
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(-8, -7), Offset(-9 - stride, -1.5), legPaint);
      canvas.drawLine(Offset(-3, -7), Offset(-2 + stride, -1.5), legPaint);
      canvas.drawLine(Offset(5, -7), Offset(6 + stride, -1.5), legPaint);
      canvas.drawLine(Offset(9, -7), Offset(8 - stride, -1.5), legPaint);
    }

    // 3. Head
    final headCenter = isSeated ? const Offset(2, -26) : const Offset(9, -25);
    canvas.drawCircle(headCenter, 11.5, furPaint);

    // Pointed ears
    final leftEar = Path()
      ..moveTo(headCenter.dx - 9.5, headCenter.dy - 5)
      ..lineTo(headCenter.dx - 11.5, headCenter.dy - 16.5)
      ..lineTo(headCenter.dx - 2.5, headCenter.dy - 10)
      ..close();
    final rightEar = Path()
      ..moveTo(headCenter.dx + 2.5, headCenter.dy - 10)
      ..lineTo(headCenter.dx + 10.5, headCenter.dy - 16.5)
      ..lineTo(headCenter.dx + 9.5, headCenter.dy - 5)
      ..close();
    canvas.drawPath(leftEar, furPaint);
    canvas.drawPath(rightEar, furPaint);

    // Subtle inner ears
    final leftInner = Path()
      ..moveTo(headCenter.dx - 8.2, headCenter.dy - 7)
      ..lineTo(headCenter.dx - 9.8, headCenter.dy - 13.5)
      ..lineTo(headCenter.dx - 4.5, headCenter.dy - 9.5)
      ..close();
    final rightInner = Path()
      ..moveTo(headCenter.dx + 4.5, headCenter.dy - 9.5)
      ..lineTo(headCenter.dx + 9.0, headCenter.dy - 13.5)
      ..lineTo(headCenter.dx + 8.0, headCenter.dy - 7)
      ..close();
    canvas.drawPath(leftInner, innerEarPaint);
    canvas.drawPath(rightInner, innerEarPaint);

    // 4. Big round yellow eyes (or cute happy/yawning arcs)
    final eyeY = headCenter.dy - 1.0;
    final leftEyeX = headCenter.dx - 3.6;
    final rightEyeX = headCenter.dx + 4.4;

    if (action == BlackCatAction.happyHop || action == BlackCatAction.yawning) {
      final arcPaint = Paint()
        ..color = const Color(0xFFFACC15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(leftEyeX, eyeY + 0.5),
          width: 6,
          height: 5,
        ),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(rightEyeX, eyeY + 0.5),
          width: 6,
          height: 5,
        ),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
    } else {
      final eyeHeight = (6.6 * (1.0 - blinkProgress * 0.85)).clamp(1.2, 6.6);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(leftEyeX, eyeY),
          width: 6.2,
          height: eyeHeight,
        ),
        yellowEyePaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(rightEyeX, eyeY),
          width: 6.2,
          height: eyeHeight,
        ),
        yellowEyePaint,
      );
      if (eyeHeight > 2.6) {
        canvas.drawCircle(Offset(leftEyeX + 0.6, eyeY), 1.7, pupilPaint);
        canvas.drawCircle(Offset(rightEyeX + 0.6, eyeY), 1.7, pupilPaint);
        canvas.drawCircle(Offset(leftEyeX - 0.5, eyeY - 1.0), 0.9, shinePaint);
        canvas.drawCircle(Offset(rightEyeX - 0.5, eyeY - 1.0), 0.9, shinePaint);
      }
    }

    // Nose & mouth (yawning little pink 'o' vs tiny nose)
    canvas.drawCircle(
      Offset(headCenter.dx + 0.6, headCenter.dy + 3.0),
      1.3,
      innerEarPaint,
    );
    if (action == BlackCatAction.yawning) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(headCenter.dx + 0.6, headCenter.dy + 6.2),
          width: 4.6,
          height: 5.0,
        ),
        Paint()..color = const Color(0xFFE07A88),
      );
    }

    // Whiskers
    final whiskerPaint = Paint()
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(headCenter.dx + 8, headCenter.dy + 2),
      Offset(headCenter.dx + 14, headCenter.dy + 1),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(headCenter.dx + 8, headCenter.dy + 4),
      Offset(headCenter.dx + 14, headCenter.dy + 5),
      whiskerPaint,
    );

    // Licking paw action: raise little black paw gently near cheek
    if (action == BlackCatAction.lickingPaw) {
      final lickBob = math.sin(phase * 1.8) * 2.2;
      canvas.drawCircle(
        Offset(headCenter.dx + 6.5, headCenter.dy + 6.5 + lickBob),
        3.2,
        furHighlight,
      );
    }

    // 5. Optional cute yellow construction safety helmet!
    if (wearingHelmet) {
      final hatCenter = Offset(headCenter.dx, headCenter.dy - 9.2);
      final helmetPaint = Paint()
        ..color = const Color(0xFFFACC15)
        ..style = PaintingStyle.fill;
      final helmetRimPaint = Paint()
        ..color = const Color(0xFFEAB308)
        ..style = PaintingStyle.fill;

      // Helmet dome
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(hatCenter.dx, hatCenter.dy + 1.5),
          width: 18,
          height: 14,
        ),
        math.pi,
        math.pi,
        true,
        helmetPaint,
      );
      // Helmet brim
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(hatCenter.dx + 1.0, hatCenter.dy + 1.6),
            width: 21,
            height: 3.4,
          ),
          const Radius.circular(2),
        ),
        helmetRimPaint,
      );
      // Tiny SafeSite white safety cross emblem on helmet
      final crossPaint = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(hatCenter.dx, hatCenter.dy - 3.6),
        Offset(hatCenter.dx, hatCenter.dy - 0.6),
        crossPaint,
      );
      canvas.drawLine(
        Offset(hatCenter.dx - 1.5, hatCenter.dy - 2.1),
        Offset(hatCenter.dx + 1.5, hatCenter.dy - 2.1),
        crossPaint,
      );
    }

    canvas.restore();

    // 6. Floating cute hearts on tap (unflipped so hearts stay upright)
    if (heartBurstProgress > 0.02) {
      final rise = (1.0 - heartBurstProgress) * 20.0;
      final alpha = heartBurstProgress.clamp(0.0, 1.0);
      _drawHeart(
        canvas,
        Offset(cx - 10, groundY - 40 - rise),
        5.5,
        const Color(0xFFFB7185).withValues(alpha: alpha),
      );
      _drawHeart(
        canvas,
        Offset(cx + 12, groundY - 44 - rise * 1.15),
        4.5,
        const Color(0xFFF43F5E).withValues(alpha: alpha * 0.9),
      );
    }
  }

  void _drawHeart(Canvas canvas, Offset center, double size, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(center.dx, center.dy + size * 0.35)
      ..cubicTo(
        center.dx - size,
        center.dy - size * 0.35,
        center.dx - size * 0.55,
        center.dy - size * 1.1,
        center.dx,
        center.dy - size * 0.45,
      )
      ..cubicTo(
        center.dx + size * 0.55,
        center.dy - size * 1.1,
        center.dx + size,
        center.dy - size * 0.35,
        center.dx,
        center.dy + size * 0.35,
      )
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _BlackCatPainter oldDelegate) {
    return oldDelegate.action != action ||
        oldDelegate.facingRight != facingRight ||
        oldDelegate.phase != phase ||
        oldDelegate.blinkProgress != blinkProgress ||
        oldDelegate.wearingHelmet != wearingHelmet ||
        oldDelegate.heartBurstProgress != heartBurstProgress;
  }
}
