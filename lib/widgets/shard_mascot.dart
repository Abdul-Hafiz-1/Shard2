import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/shard_style.dart';

/// Shardling — the Shard mascot.
///
/// A warm terracotta blob with a golden asterisk spark, built for squash-and-
/// stretch, eye contact and tiny reactions (the Duolingo school of character
/// animation) while keeping Claude's calm, friendly orange palette.
///
/// The widget is a self-contained state machine: idle breathing, random
/// blinks, pointer-following eyes, tap hops and mood-driven faces. It is also
/// the runtime fallback for the Rive artboard described in
/// `assets/rive/shardling/RIVE_SPEC.md`.
enum MascotMood {
  /// Default: soft breathing, slow blink, eyes follow the pointer.
  idle,

  /// Wider eyes, spark perks up (voice input / waiting for the user).
  listening,

  /// Looks up and away, spark spins faster (models are thinking).
  thinking,

  /// Mouth flaps, small head bob (tokens are streaming in).
  talking,

  /// Big smile, hop + sparkles (answer landed, task completed).
  happy,

  /// Droopy brows, small frown (error / no models selected).
  sad,
}

class ShardMascot extends StatefulWidget {
  const ShardMascot({
    super.key,
    this.size = 160,
    this.mood = MascotMood.idle,
    this.onTap,
    this.trackPointer = true,
    this.showShadow = true,
  });

  /// Square edge length in logical pixels.
  final double size;

  /// Drives the face + secondary motion.
  final MascotMood mood;

  /// Called after the tap reaction (hop + wave) starts.
  final VoidCallback? onTap;

  /// Make the eyes follow the mouse / finger.
  final bool trackPointer;

  /// Ground shadow under the character.
  final bool showShadow;

  @override
  State<ShardMascot> createState() => _ShardMascotState();
}

class _ShardMascotState extends State<ShardMascot>
    with TickerProviderStateMixin {
  late final AnimationController _idle;
  late final AnimationController _blink;
  late final AnimationController _hop;
  late final AnimationController _wave;
  late final AnimationController _talk;
  late final AnimationController _pointer;
  late final Listenable _repaint;

  Animation<Offset> _look = const AlwaysStoppedAnimation(Offset.zero);
  Offset _lookTarget = Offset.zero;

  final math.Random _rng = math.Random();
  Timer? _blinkTimer;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _hop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 880),
    );
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
    _talk = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _pointer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _repaint = Listenable.merge([_idle, _blink, _hop, _wave, _talk, _pointer]);
    _scheduleBlink(delayMs: 1500);
    _syncMood(initialise: true);
  }

  @override
  void didUpdateWidget(covariant ShardMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) _syncMood();
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _idle.dispose();
    _blink.dispose();
    _hop.dispose();
    _wave.dispose();
    _talk.dispose();
    _pointer.dispose();
    super.dispose();
  }

  void _syncMood({bool initialise = false}) {
    final mood = widget.mood;

    if (mood == MascotMood.talking) {
      if (!_talk.isAnimating) _talk.repeat();
    } else if (_talk.isAnimating) {
      _talk.stop();
      _talk.value = 0;
    }

    if (!initialise) {
      if (mood == MascotMood.happy || mood == MascotMood.listening) {
        _hop.forward(from: 0);
        _wave.forward(from: 0);
      }
      // Thinking people blink less — a tiny, cheap personality beat.
      if (mood == MascotMood.thinking) _scheduleBlink(delayMs: 2400);
    }
  }

  void _scheduleBlink({int? delayMs}) {
    _blinkTimer?.cancel();
    final wait = delayMs ?? 2200 + _rng.nextInt(2800);
    _blinkTimer = Timer(Duration(milliseconds: wait), _runBlink);
  }

  Future<void> _runBlink() async {
    if (!mounted) return;
    try {
      await _blink.forward(from: 0);
      if (!mounted) return;
      await _blink.reverse();
      if (!mounted) return;

      // Occasional double blink — cheap, and it reads as "alive".
      if (_rng.nextDouble() < 0.22) {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        if (!mounted) return;
        await _blink.forward(from: 0);
        if (!mounted) return;
        await _blink.reverse();
        if (!mounted) return;
      }
    } catch (_) {
      // Controller disposed mid-blink.
    }
    if (mounted) _scheduleBlink();
  }

  void _updateLook(Offset local) {
    if (!widget.trackPointer || widget.size <= 0) return;
    final half = widget.size / 2;
    final target = Offset(
      ((local.dx - half) / half).clamp(-1.0, 1.0),
      ((local.dy - half) / half).clamp(-1.0, 1.0),
    );
    if ((target - _lookTarget).distance < 0.04) return;
    _lookTarget = target;
    _look = Tween<Offset>(
      begin: _look.value,
      end: target,
    ).animate(CurvedAnimation(parent: _pointer, curve: Curves.easeOutCubic));
    _pointer.forward(from: 0);
  }

  void _resetLook() {
    _lookTarget = Offset.zero;
    _look = Tween<Offset>(
      begin: _look.value,
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _pointer, curve: Curves.easeOutCubic));
    _pointer.forward(from: 0);
  }

  void _handleTap() {
    HapticFeedback.selectionClick();
    _hop.forward(from: 0);
    _wave.forward(from: 0);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    Widget body = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _repaint,
              builder: (context, _) => CustomPaint(
                painter: _ShardlingPainter(
                  idle: _idle.value,
                  blink: _blink.value,
                  hop: _hop.value,
                  wave: _wave.value,
                  talk: _talk.value,
                  look: _look.value,
                  mood: widget.mood,
                  showShadow: widget.showShadow,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.trackPointer) {
      body = MouseRegion(
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onHover: (event) => _updateLook(event.localPosition),
        onExit: (_) => _resetLook(),
        child: body,
      );
    }

    return body;
  }
}

/// Mascot + a small speech bubble that cycles friendly one-liners on tap.
class ShardMascotBanner extends StatefulWidget {
  const ShardMascotBanner({
    super.key,
    required this.isDark,
    this.mood = MascotMood.idle,
    this.size = 152,
    this.captions = const [
      'Hi, I\u2019m Shardling.',
      'Ask me anything \u2014 I bring backup.',
      'Tap me again. I can do this all day.',
      'Four models. One answer. Zero drama.',
    ],
  });

  final bool isDark;
  final MascotMood mood;
  final double size;
  final List<String> captions;

  @override
  State<ShardMascotBanner> createState() => _ShardMascotBannerState();
}

class _ShardMascotBannerState extends State<ShardMascotBanner> {
  int _index = 0;

  void _next() {
    if (widget.captions.length < 2) return;
    setState(() => _index = (_index + 1) % widget.captions.length);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShardMascot(size: widget.size, mood: widget.mood, onTap: _next),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.18),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: Container(
            key: ValueKey<int>(_index),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: ShardColors.layer01(isDark),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: ShardColors.borderSubtle(isDark)),
            ),
            child: Text(
              widget.captions[_index],
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: ShardColors.textMuted(isDark),
                height: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Vector character
// ---------------------------------------------------------------------------

const Color _clayDeep = Color(0xFFC24E2B);
const Color _clayBase = Color(0xFFF3784B);
const Color _clayLight = Color(0xFFFFA67A);
const Color _ink = Color(0xFF4A2116);
const Color _cream = Color(0xFFFFF7EE);
const Color _gold = Color(0xFFFBBF24);

class _ShardlingPainter extends CustomPainter {
  _ShardlingPainter({
    required this.idle,
    required this.blink,
    required this.hop,
    required this.wave,
    required this.talk,
    required this.look,
    required this.mood,
    required this.showShadow,
  });

  final double idle;
  final double blink;
  final double hop;
  final double wave;
  final double talk;
  final Offset look;
  final MascotMood mood;
  final bool showShadow;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 200.0;
    canvas.save();
    canvas.translate(
      (size.width - 200 * scale) / 2,
      (size.height - 200 * scale) / 2,
    );
    canvas.scale(scale);

    // Keep headroom for the hop + sparkles, and breathing room on all sides.
    canvas.translate(100, 104);
    canvas.scale(0.94);
    canvas.translate(-100, -104);

    final breath = math.sin(idle * 2 * math.pi);

    // --- Hop envelope: crouch -> air -> land -------------------------------
    var lift = 0.0;
    var squash = 1.0;
    if (hop > 0 && hop < 1) {
      if (hop < 0.16) {
        final k = Curves.easeOut.transform(hop / 0.16);
        squash = 1 - 0.12 * k;
      } else if (hop < 0.74) {
        final k = (hop - 0.16) / 0.58;
        lift = 24 * math.sin(k * math.pi);
        squash = 1 + 0.035 * math.sin(k * math.pi);
      } else {
        final k = (hop - 0.74) / 0.26;
        squash = 1 - 0.08 * math.sin(k * math.pi);
      }
    }

    // --- Ground shadow -----------------------------------------------------
    if (showShadow) {
      final air = (lift / 24).clamp(0.0, 1.0);
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(100, 181),
          width: 86 - 26 * air,
          height: 15 - 4 * air,
        ),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.30 * (1 - 0.45 * air))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }

    // --- Character group (squashes about the feet) -------------------------
    canvas.save();
    canvas.translate(0, 12 - lift);
    canvas.translate(100, 171);
    canvas.scale(
      (1 + (1 - squash) * 0.7) * (1 - 0.006 * breath),
      squash * (1 + 0.012 * breath),
    );
    canvas.translate(-100, -171);

    _paintFeet(canvas);
    _paintArms(canvas);

    final bodyPath = _bodyPath();
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_clayLight, _clayBase, _clayDeep],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTRB(40, 40, 160, 166)),
    );
    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x33A63F22),
    );

    // Soft rim light, upper-left — sells the squishy volume.
    canvas.drawPath(
      Path()
        ..moveTo(61, 78)
        ..cubicTo(67, 59, 82, 49, 99, 47),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.20),
    );

    _paintCheeks(canvas);
    _paintEyes(canvas);
    _paintBrows(canvas);
    _paintMouth(canvas);
    _paintAntenna(canvas);
    _paintSparkles(canvas);

    canvas.restore();
    canvas.restore();
  }

  Path _bodyPath() => Path()
    ..moveTo(100, 43)
    ..cubicTo(128, 43, 152, 62, 156, 94)
    ..cubicTo(160, 126, 151, 150, 127, 160)
    ..cubicTo(114, 165, 86, 165, 73, 160)
    ..cubicTo(49, 150, 40, 126, 44, 94)
    ..cubicTo(48, 62, 72, 43, 100, 43)
    ..close();

  void _paintFeet(Canvas canvas) {
    final paint = Paint()..color = _clayDeep;
    for (final x in const [70.0, 104.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 152, 26, 19),
          const Radius.circular(9.5),
        ),
        paint,
      );
    }
  }

  void _paintArms(Canvas canvas) {
    // Celebration: both flippers pop up and out. Small arms on a round body
    // hide behind the silhouette when rotated, so lift + scale reads better.
    final waveEnv = (wave > 0 && wave < 1) ? math.sin(wave * math.pi) : 0.0;
    final lift = 9.0 * waveEnv;
    final grow = 1 + 0.12 * waveEnv;
    final bob = math.sin(idle * 2 * math.pi) * 1.2;

    final armPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_clayBase, _clayDeep],
      ).createShader(const Rect.fromLTWH(30, 100, 140, 30));
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0x33A63F22);

    // Left
    canvas.save();
    canvas.translate(54, 119 - lift + bob);
    canvas.rotate(0.22 * waveEnv);
    canvas.translate(-17, 0);
    canvas.scale(grow);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 32, height: 19),
      armPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 32, height: 19),
      rimPaint,
    );
    canvas.restore();

    // Right
    canvas.save();
    canvas.translate(146, 118 - lift + bob);
    canvas.rotate(-0.22 * waveEnv);
    canvas.translate(17, 0);
    canvas.scale(grow);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 32, height: 19),
      armPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 32, height: 19),
      rimPaint,
    );
    canvas.restore();
  }

  void _paintCheeks(Canvas canvas) {
    final paint = Paint()
      ..color = const Color(0xFFFF9E76).withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(61, 115), width: 23, height: 13),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(139, 115), width: 23, height: 13),
      paint,
    );
  }

  void _paintEyes(Canvas canvas) {
    final open = (1 - blink).clamp(0.0, 1.0);
    final eyeScale = mood == MascotMood.listening ? 1.06 : 1.0;

    Offset bias = Offset.zero;
    switch (mood) {
      case MascotMood.thinking:
        bias = const Offset(-0.55, -0.7);
        break;
      case MascotMood.sad:
        bias = const Offset(0, 0.55);
        break;
      case MascotMood.happy:
        bias = const Offset(0, -0.15);
        break;
      case MascotMood.idle:
      case MascotMood.listening:
      case MascotMood.talking:
        break;
    }

    final gaze = Offset(
      (look.dx * 0.9 + bias.dx).clamp(-1.0, 1.0),
      (look.dy * 0.9 + bias.dy).clamp(-1.0, 1.0),
    );
    final shift = Offset(gaze.dx * 5.0, gaze.dy * 4.5);

    _paintEye(canvas, const Offset(82, 96), open, shift, eyeScale);
    _paintEye(canvas, const Offset(118, 96), open, shift, eyeScale);
  }

  void _paintEye(
    Canvas canvas,
    Offset center,
    double open,
    Offset shift,
    double scale,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);

    final eyeRect = Rect.fromCenter(
      center: Offset.zero,
      width: 30,
      height: 33 * (0.05 + 0.95 * open),
    );
    canvas.drawOval(eyeRect, Paint()..color = _cream);
    canvas.drawOval(
      eyeRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0x33A63F22),
    );

    if (open > 0.3) {
      final pupil = Offset(shift.dx * 0.8, shift.dy * 0.8);
      canvas.drawOval(
        Rect.fromCenter(center: pupil, width: 13.5, height: 15.5 * open),
        Paint()..color = _ink,
      );
      // Specular highlight — the single biggest "cute" lever.
      canvas.drawCircle(
        pupil + const Offset(-3.4, -4.2),
        3.1,
        Paint()..color = Colors.white.withValues(alpha: 0.95),
      );
      canvas.drawCircle(
        pupil + const Offset(3.0, 3.6),
        1.5,
        Paint()..color = Colors.white.withValues(alpha: 0.5),
      );
    }
    canvas.restore();

    if (open <= 0.3) {
      canvas.drawPath(
        Path()
          ..moveTo(center.dx - 12.5, center.dy)
          ..quadraticBezierTo(
            center.dx,
            center.dy + 4,
            center.dx + 12.5,
            center.dy,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..color = _ink,
      );
    }
  }

  void _paintBrows(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF9E3D1F).withValues(alpha: 0.85);
    final path = Path();

    switch (mood) {
      case MascotMood.happy:
        path
          ..moveTo(65, 74)
          ..quadraticBezierTo(80, 64, 95, 73)
          ..moveTo(105, 73)
          ..quadraticBezierTo(120, 64, 135, 74);
        break;
      case MascotMood.thinking:
        path
          ..moveTo(66, 78)
          ..quadraticBezierTo(80, 73, 94, 77)
          ..moveTo(106, 68)
          ..quadraticBezierTo(120, 63, 134, 69);
        break;
      case MascotMood.sad:
        path
          ..moveTo(66, 83)
          ..quadraticBezierTo(80, 76, 94, 70)
          ..moveTo(106, 70)
          ..quadraticBezierTo(120, 76, 134, 83);
        break;
      case MascotMood.idle:
      case MascotMood.listening:
      case MascotMood.talking:
        path
          ..moveTo(66, 76)
          ..quadraticBezierTo(81, 69, 95, 74)
          ..moveTo(105, 74)
          ..quadraticBezierTo(119, 69, 134, 76);
        break;
    }

    canvas.drawPath(path, paint);
  }

  void _paintMouth(Canvas canvas) {
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    final cavity = Paint()..color = const Color(0xFF57241A);

    switch (mood) {
      case MascotMood.talking:
        final flap = 0.5 + 0.5 * math.sin(talk * 2 * math.pi * 3);
        final height = 4 + 10 * flap;
        final rect = Rect.fromCenter(
          center: const Offset(100, 119),
          width: 19,
          height: height + 5,
        );
        canvas.drawOval(rect, cavity);
        canvas.save();
        canvas.clipPath(Path()..addOval(rect));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(100, 122 + height * 0.22),
            width: 11,
            height: 5.5,
          ),
          Paint()..color = const Color(0xFFF07C6A),
        );
        canvas.restore();
        break;

      case MascotMood.happy:
        final mouth = Path()
          ..moveTo(86, 113)
          ..quadraticBezierTo(100, 135, 114, 113)
          ..close();
        canvas.drawPath(mouth, cavity);
        canvas.save();
        canvas.clipPath(mouth);
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(100, 132),
            width: 15,
            height: 11,
          ),
          Paint()..color = const Color(0xFFF07C6A),
        );
        canvas.restore();
        canvas.drawPath(
          mouth,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = _ink.withValues(alpha: 0.6),
        );
        break;

      case MascotMood.sad:
        canvas.drawPath(
          Path()
            ..moveTo(91, 124)
            ..quadraticBezierTo(100, 117, 109, 124),
          outline,
        );
        break;

      case MascotMood.thinking:
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(100, 120), width: 8, height: 8),
          cavity,
        );
        break;

      case MascotMood.idle:
      case MascotMood.listening:
        canvas.drawPath(
          Path()
            ..moveTo(91, 116)
            ..quadraticBezierTo(100, 125, 109, 116),
          outline,
        );
        break;
    }
  }

  void _paintAntenna(Canvas canvas) {
    final sway = math.sin(idle * 2 * math.pi + 0.6) * 2.2;
    canvas.drawPath(
      Path()
        ..moveTo(100, 50)
        ..quadraticBezierTo(100 + sway * 0.4, 38, 100 + sway, 29),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF9A3B1F),
    );

    final spin =
        idle * 2 * math.pi * 0.10 +
        (mood == MascotMood.thinking ? idle * 2 * math.pi * 1.2 : 0);
    final pulse =
        1 +
        0.06 * math.sin(idle * 2 * math.pi * 2) +
        (mood == MascotMood.listening ? 0.10 : 0);

    canvas.save();
    canvas.translate(100 + sway * 1.15, 23);
    canvas.rotate(spin);
    canvas.scale(pulse);

    canvas.drawCircle(
      Offset.zero,
      8,
      Paint()
        ..color = _gold.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    final spoke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..color = _gold;
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      canvas.drawLine(
        Offset(math.cos(a) * 2.5, math.sin(a) * 2.5),
        Offset(math.cos(a) * 10, math.sin(a) * 10),
        spoke,
      );
    }
    canvas.drawCircle(
      Offset.zero,
      2.6,
      Paint()..color = const Color(0xFFFFE9A8),
    );
    canvas.restore();
  }

  void _paintSparkles(Canvas canvas) {
    if (hop <= 0 || hop >= 1) return;
    final env = math.sin(hop * math.pi);
    if (env <= 0) return;

    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + (i - 2) * 0.62;
      final dist = 64 + 20 * hop;
      final c = Offset(100 + math.cos(a) * dist, 104 + math.sin(a) * dist);
      _drawSparkle(canvas, c, 5.5 * env, _gold.withValues(alpha: 0.9 * env));
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(
        center.dx + r * 0.18,
        center.dy - r * 0.18,
        center.dx + r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + r * 0.18,
        center.dy + r * 0.18,
        center.dx,
        center.dy + r,
      )
      ..quadraticBezierTo(
        center.dx - r * 0.18,
        center.dy + r * 0.18,
        center.dx - r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - r * 0.18,
        center.dy - r * 0.18,
        center.dx,
        center.dy - r,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ShardlingPainter old) =>
      old.idle != idle ||
      old.blink != blink ||
      old.hop != hop ||
      old.wave != wave ||
      old.talk != talk ||
      old.look != look ||
      old.mood != mood ||
      old.showShadow != showShadow;
}
