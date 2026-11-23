import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/avatar_jersey_models.dart';

class PlayerAvatarWidget extends StatefulWidget {
  final AvatarConfig avatarConfig;
  final JerseyConfig jerseyConfig;
  final String jerseyNumber;
  final String? teamTag;
  final double size;
  final bool animate;

  const PlayerAvatarWidget({
    super.key,
    required this.avatarConfig,
    this.jerseyConfig = const JerseyConfig(),
    this.jerseyNumber = '23',
    this.teamTag,
    this.size = 220,
    this.animate = true,
  });

  @override
  State<PlayerAvatarWidget> createState() => _PlayerAvatarWidgetState();
}

class _PlayerAvatarWidgetState extends State<PlayerAvatarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PlayerAvatarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = parseHexColor(
      widget.jerseyConfig.accentColor,
      fallback: AppColors.secondary,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final phase = widget.animate ? _controller.value : 0.0;
        final breathY = math.sin(phase * 2 * math.pi) * (widget.size * 0.012);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _PlayerAvatarPainter(
                  avatarConfig: widget.avatarConfig,
                  jerseyConfig: widget.jerseyConfig,
                  animPhase: phase,
                ),
              ),
              Positioned(
                bottom: widget.size * 0.075 - breathY * 0.6,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.teamTag != null &&
                        widget.teamTag!.trim().isNotEmpty)
                      Text(
                        widget.teamTag!.toUpperCase(),
                        style: GoogleFonts.chakraPetch(
                          fontSize: widget.size * 0.055,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                          color: accentColor,
                          shadows: const [
                            Shadow(
                              color: Colors.black87,
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      widget.jerseyNumber,
                      style: GoogleFonts.chakraPetch(
                        fontSize: widget.size * 0.16,
                        height: 1.0,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: accentColor,
                            blurRadius: 0,
                            offset: const Offset(1.5, 1.5),
                          ),
                          const Shadow(
                            color: Colors.black87,
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlayerAvatarPainter extends CustomPainter {
  final AvatarConfig avatarConfig;
  final JerseyConfig jerseyConfig;
  final double animPhase;

  _PlayerAvatarPainter({
    required this.avatarConfig,
    required this.jerseyConfig,
    required this.animPhase,
  });

  void _paintJerseyPattern(
    Canvas canvas,
    Rect bounds,
    Color primary,
    Color secondary,
    Color accent,
  ) {
    final w = bounds.width;
    final h = bounds.height;

    if (jerseyConfig.pattern == 'gradient') {
      final gradPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, secondary],
        ).createShader(bounds);
      canvas.drawRect(bounds, gradPaint);
      return;
    }

    // Base fill
    canvas.drawRect(bounds, Paint()..color = primary);
    final secPaint = Paint()..color = secondary;

    switch (jerseyConfig.pattern) {
      case 'striped':
        const stripeCount = 5;
        final stripeWidth = w / (stripeCount * 2);
        for (int i = 0; i < stripeCount; i++) {
          final x = bounds.left + (i * 2 + 1) * stripeWidth;
          canvas.drawRect(Rect.fromLTWH(x, bounds.top, stripeWidth, h), secPaint);
        }
        break;

      case 'hoops':
        const hoopCount = 4;
        final hoopHeight = h / (hoopCount * 2);
        for (int i = 0; i < hoopCount; i++) {
          final y = bounds.top + (i * 2 + 1) * hoopHeight;
          canvas.drawRect(Rect.fromLTWH(bounds.left, y, w, hoopHeight), secPaint);
        }
        break;

      case 'chevron':
        for (int i = 0; i < 2; i++) {
          final offset = i * h * 0.22;
          final chev = Path()
            ..moveTo(bounds.left, bounds.top + h * 0.18 + offset)
            ..lineTo(bounds.center.dx, bounds.top + h * 0.44 + offset)
            ..lineTo(bounds.right, bounds.top + h * 0.18 + offset)
            ..lineTo(bounds.right, bounds.top + h * 0.30 + offset)
            ..lineTo(bounds.center.dx, bounds.top + h * 0.56 + offset)
            ..lineTo(bounds.left, bounds.top + h * 0.30 + offset)
            ..close();
          canvas.drawPath(
            chev,
            i == 0 ? secPaint : (Paint()..color = accent.withValues(alpha: 0.7)),
          );
        }
        break;

      case 'sash':
        final sash = Path()
          ..moveTo(bounds.left - w * 0.1, bounds.top + h * 0.15)
          ..lineTo(bounds.left + w * 0.22, bounds.top)
          ..lineTo(bounds.right + w * 0.1, bounds.bottom - h * 0.1)
          ..lineTo(bounds.right - w * 0.22, bounds.bottom)
          ..close();
        canvas.drawPath(sash, secPaint);
        break;

      case 'halves':
        canvas.drawRect(
          Rect.fromLTWH(bounds.center.dx, bounds.top, w / 2, h),
          secPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(bounds.center.dx - 2, bounds.top, 4, h),
          Paint()..color = accent,
        );
        break;

      case 'lightning':
        final bolt = Path()
          ..moveTo(bounds.left + w * 0.62, bounds.top)
          ..lineTo(bounds.left + w * 0.28, bounds.top + h * 0.48)
          ..lineTo(bounds.left + w * 0.52, bounds.top + h * 0.48)
          ..lineTo(bounds.left + w * 0.35, bounds.bottom)
          ..lineTo(bounds.left + w * 0.74, bounds.top + h * 0.42)
          ..lineTo(bounds.left + w * 0.50, bounds.top + h * 0.42)
          ..close();
        canvas.drawPath(bolt, secPaint);
        break;

      case 'camo':
        final camoDark = Paint()..color = secondary.withValues(alpha: 0.85);
        final camoAccent = Paint()..color = accent.withValues(alpha: 0.45);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bounds.left + w * 0.08, bounds.top + h * 0.12, w * 0.36, h * 0.18),
            const Radius.circular(12),
          ),
          camoDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bounds.left + w * 0.48, bounds.top + h * 0.25, w * 0.42, h * 0.22),
            const Radius.circular(14),
          ),
          camoAccent,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bounds.left + w * 0.18, bounds.top + h * 0.54, w * 0.46, h * 0.20),
            const Radius.circular(12),
          ),
          camoDark,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bounds.left + w * 0.54, bounds.top + h * 0.68, w * 0.34, h * 0.18),
            const Radius.circular(10),
          ),
          camoAccent,
        );
        break;

      case 'city_grid':
        final gridPaint = Paint()
          ..color = secondary.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        const step = 14.0;
        for (double d = -h; d < w + h; d += step) {
          canvas.drawLine(
            Offset(bounds.left + d, bounds.top),
            Offset(bounds.left + d + h, bounds.bottom),
            gridPaint,
          );
          canvas.drawLine(
            Offset(bounds.left + d + h, bounds.top),
            Offset(bounds.left + d, bounds.bottom),
            gridPaint,
          );
        }
        break;

      case 'solid':
      default:
        break;
    }
  }

  void _paintHeadband(Canvas canvas, double w, double h, Color primary, Color accent) {
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.255),
        width: w * 0.355,
        height: h * 0.052,
      ),
      Radius.circular(w * 0.02),
    );
    canvas.drawRRect(bandRect, Paint()..color = primary);
    canvas.drawLine(
      Offset(w * 0.325, h * 0.255),
      Offset(w * 0.675, h * 0.255),
      Paint()
        ..color = accent
        ..strokeWidth = 2.0,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    final wave = math.sin(animPhase * 2 * math.pi);
    final pulse = (wave + 1) / 2;
    final bodyBob = wave * h * 0.010;
    final headBob = math.sin(animPhase * 2 * math.pi - 0.35) * h * 0.013;

    final skin =
        parseHexColor(avatarConfig.skinColor, fallback: const Color(0xFFC68642));
    final skinDark = Color.lerp(skin, Colors.black, 0.22)!;
    final skinHighlight = Color.lerp(skin, Colors.white, 0.16)!;
    final hair =
        parseHexColor(avatarConfig.hairColor, fallback: const Color(0xFF141414));
    final hairHighlight = Color.lerp(hair, Colors.white, 0.18)!;
    final jerseyPrimary =
        parseHexColor(jerseyConfig.primaryColor, fallback: AppColors.primary);
    final jerseySecondary =
        parseHexColor(jerseyConfig.secondaryColor, fallback: AppColors.surface);
    final jerseyAccent =
        parseHexColor(jerseyConfig.accentColor, fallback: AppColors.secondary);

    // 1. Pulsing Neon Aura & Court Backdrop
    final auraPaint = Paint()
      ..color = jerseyPrimary.withValues(alpha: 0.14 + pulse * 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(center, w * (0.46 + pulse * 0.015), auraPaint);

    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.2),
        colors: [
          jerseyPrimary.withValues(alpha: 0.30),
          AppColors.surfaceElevated,
          AppColors.background,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: w * 0.47));
    canvas.drawCircle(center, w * 0.47, bgPaint);

    final ringPaint = Paint()
      ..color = jerseyAccent.withValues(alpha: 0.45 + pulse * 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(center, w * 0.47, ringPaint);

    canvas.save();
    final clipCircle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: w * 0.47));
    canvas.clipPath(clipCircle);

    final skinPaint = Paint()..color = skin;
    final skinShadowPaint = Paint()..color = skinDark;

    // 2. Athletic Shoulders & Arms
    canvas.save();
    canvas.translate(0, bodyBob);

    final bodySkinPath = Path()
      ..moveTo(w * 0.12, h * 1.02)
      ..quadraticBezierTo(w * 0.15, h * 0.64, w * 0.36, h * 0.59)
      ..lineTo(w * 0.64, h * 0.59)
      ..quadraticBezierTo(w * 0.85, h * 0.64, w * 0.88, h * 1.02)
      ..close();
    canvas.drawPath(bodySkinPath, skinPaint);

    // Compression Arm Sleeves (left / right / both)
    if (avatarConfig.armSleeve != 'none') {
      final sleevePaint = Paint()..color = const Color(0xFF1A1E29);
      final sleeveBandPaint = Paint()
        ..color = jerseyAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.015;

      if (avatarConfig.armSleeve == 'left_sleeve' ||
          avatarConfig.armSleeve == 'both_sleeves') {
        final leftSleeve = Path()
          ..moveTo(w * 0.12, h * 1.02)
          ..quadraticBezierTo(w * 0.145, h * 0.72, w * 0.27, h * 0.71)
          ..lineTo(w * 0.24, h * 1.02)
          ..close();
        canvas.drawPath(leftSleeve, sleevePaint);
        canvas.drawLine(
          Offset(w * 0.16, h * 0.78),
          Offset(w * 0.265, h * 0.78),
          sleeveBandPaint,
        );
      }

      if (avatarConfig.armSleeve == 'right_sleeve' ||
          avatarConfig.armSleeve == 'both_sleeves') {
        final rightSleeve = Path()
          ..moveTo(w * 0.88, h * 1.02)
          ..quadraticBezierTo(w * 0.855, h * 0.72, w * 0.73, h * 0.71)
          ..lineTo(w * 0.76, h * 1.02)
          ..close();
        canvas.drawPath(rightSleeve, sleevePaint);
        canvas.drawLine(
          Offset(w * 0.735, h * 0.78),
          Offset(w * 0.84, h * 0.78),
          sleeveBandPaint,
        );
      }
    }

    final shoulderRimPaint = Paint()
      ..color = skinHighlight.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.015;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.25, h * 0.72), width: w * 0.14, height: h * 0.16),
      2.6,
      1.6,
      false,
      shoulderRimPaint,
    );

    // 3. Neck
    final neckRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.56),
        width: w * 0.155,
        height: h * 0.16,
      ),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(neckRect, skinPaint);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.505),
        width: w * 0.16,
        height: h * 0.06,
      ),
      skinShadowPaint,
    );

    // 4. Basketball Tank-Top Jersey
    final jerseyPath = Path()
      ..moveTo(w * 0.23, h * 1.02)
      ..lineTo(w * 0.27, h * 0.71)
      ..quadraticBezierTo(w * 0.34, h * 0.67, w * 0.34, h * 0.59)
      ..lineTo(w * 0.40, h * 0.59)
      ..lineTo(w * 0.50, h * 0.70)
      ..lineTo(w * 0.60, h * 0.59)
      ..lineTo(w * 0.66, h * 0.59)
      ..quadraticBezierTo(w * 0.66, h * 0.67, w * 0.73, h * 0.71)
      ..lineTo(w * 0.77, h * 1.02)
      ..close();

    canvas.save();
    canvas.clipPath(jerseyPath);

    final jerseyBounds = Rect.fromLTRB(w * 0.22, h * 0.58, w * 0.78, h * 1.02);
    _paintJerseyPattern(
      canvas,
      jerseyBounds,
      jerseyPrimary,
      jerseySecondary,
      jerseyAccent,
    );

    // Diagonal jersey sheen highlight
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(jerseyBounds);
    canvas.drawRect(jerseyBounds, sheenPaint);

    // Side accent panels
    final sidePanelPaint = Paint()..color = jerseyAccent.withValues(alpha: 0.85);
    canvas.drawRect(Rect.fromLTWH(w * 0.23, h * 0.71, w * 0.032, h * 0.31), sidePanelPaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.738, h * 0.71, w * 0.032, h * 0.31), sidePanelPaint);
    canvas.restore();

    // Jersey V-neck & armhole trim
    final trimPaint = Paint()
      ..color = jerseyAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.020
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final collarPath = Path()
      ..moveTo(w * 0.39, h * 0.59)
      ..lineTo(w * 0.50, h * 0.70)
      ..lineTo(w * 0.61, h * 0.59);
    canvas.drawPath(collarPath, trimPaint);

    final leftArmhole = Path()
      ..moveTo(w * 0.34, h * 0.59)
      ..quadraticBezierTo(w * 0.34, h * 0.67, w * 0.27, h * 0.71);
    final rightArmhole = Path()
      ..moveTo(w * 0.66, h * 0.59)
      ..quadraticBezierTo(w * 0.66, h * 0.67, w * 0.73, h * 0.71);
    canvas.drawPath(leftArmhole, trimPaint);
    canvas.drawPath(rightArmhole, trimPaint);

    // Streetball Chain / Bling around neck
    if (avatarConfig.chain != 'none') {
      final isGold = avatarConfig.chain == 'gold_chain';
      final chainColor = isGold ? const Color(0xFFFACC15) : const Color(0xFFE5E7EB);
      final chainPaint = Paint()
        ..color = chainColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = avatarConfig.chain == 'iced_pendant' ? w * 0.018 : w * 0.014
        ..strokeCap = StrokeCap.round;

      final chainPath = Path()
        ..moveTo(w * 0.415, h * 0.57)
        ..quadraticBezierTo(w * 0.50, h * 0.665, w * 0.585, h * 0.57);
      canvas.drawPath(chainPath, chainPaint);

      if (avatarConfig.chain == 'iced_pendant') {
        final pendant = Path()
          ..moveTo(w * 0.50, h * 0.625)
          ..lineTo(w * 0.535, h * 0.66)
          ..lineTo(w * 0.50, h * 0.695)
          ..lineTo(w * 0.465, h * 0.66)
          ..close();
        canvas.drawPath(pendant, Paint()..color = AppColors.secondary);
        canvas.drawPath(
          pendant,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }

    canvas.restore(); // end bodyBob

    // 5. Head, Ears & Stylized Face
    canvas.save();
    canvas.translate(0, headBob);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.32, h * 0.36), width: w * 0.065, height: h * 0.095),
      skinShadowPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.68, h * 0.36), width: w * 0.065, height: h * 0.095),
      skinShadowPaint,
    );

    final headRect = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.345), width: w * 0.34, height: h * 0.365),
      topLeft: Radius.circular(w * 0.16),
      topRight: Radius.circular(w * 0.16),
      bottomLeft: Radius.circular(w * 0.145),
      bottomRight: Radius.circular(w * 0.145),
    );
    canvas.drawRRect(headRect, skinPaint);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.45, h * 0.25), width: w * 0.11, height: h * 0.04),
      Paint()..color = skinHighlight.withValues(alpha: 0.25),
    );

    // Eyes
    final eyeWhitePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = const Color(0xFF14171F);
    final glintPaint = Paint()..color = Colors.white;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.425, h * 0.34), width: w * 0.06, height: h * 0.032),
      eyeWhitePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.575, h * 0.34), width: w * 0.06, height: h * 0.032),
      eyeWhitePaint,
    );
    canvas.drawCircle(Offset(w * 0.428, h * 0.34), w * 0.015, pupilPaint);
    canvas.drawCircle(Offset(w * 0.578, h * 0.34), w * 0.015, pupilPaint);
    canvas.drawCircle(Offset(w * 0.433, h * 0.335), w * 0.005, glintPaint);
    canvas.drawCircle(Offset(w * 0.583, h * 0.335), w * 0.005, glintPaint);

    // Eyebrows
    final browPaint = Paint()
      ..color = hair
      ..strokeWidth = w * 0.016
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.385, h * 0.305), Offset(w * 0.46, h * 0.312), browPaint);
    canvas.drawLine(Offset(w * 0.54, h * 0.312), Offset(w * 0.615, h * 0.305), browPaint);

    // Nose
    final nosePaint = Paint()
      ..color = skinDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.013
      ..strokeCap = StrokeCap.round;
    final nosePath = Path()
      ..moveTo(w * 0.50, h * 0.34)
      ..lineTo(w * 0.485, h * 0.395)
      ..lineTo(w * 0.515, h * 0.395);
    canvas.drawPath(nosePath, nosePaint);

    // Mouth
    final mouthPaint = Paint()
      ..color = const Color(0xFF3E1F14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.014
      ..strokeCap = StrokeCap.round;
    final mouthPath = Path()
      ..moveTo(w * 0.45, h * 0.44)
      ..quadraticBezierTo(w * 0.51, h * 0.465, w * 0.56, h * 0.433);
    canvas.drawPath(mouthPath, mouthPaint);

    // 7. Hair Styles (12 options)
    final hairPaint = Paint()..color = hair;
    final hairHighlightPaint = Paint()
      ..color = hairHighlight.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012
      ..strokeCap = StrokeCap.round;

    switch (avatarConfig.hairStyle) {
      case 'afro':
        canvas.drawCircle(Offset(w * 0.50, h * 0.205), w * 0.195, hairPaint);
        canvas.drawCircle(Offset(w * 0.35, h * 0.245), w * 0.115, hairPaint);
        canvas.drawCircle(Offset(w * 0.65, h * 0.245), w * 0.115, hairPaint);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.50, h * 0.20), width: w * 0.26, height: h * 0.20),
          3.4,
          1.8,
          false,
          hairHighlightPaint,
        );
        break;

      case 'headband_afro':
        canvas.drawCircle(Offset(w * 0.50, h * 0.195), w * 0.195, hairPaint);
        canvas.drawCircle(Offset(w * 0.35, h * 0.235), w * 0.11, hairPaint);
        canvas.drawCircle(Offset(w * 0.65, h * 0.235), w * 0.11, hairPaint);
        _paintHeadband(canvas, w, h, jerseyPrimary, jerseyAccent);
        break;

      case 'curly_top':
        for (int i = 0; i < 6; i++) {
          final cx = w * (0.36 + i * 0.056);
          final cy = h * (0.18 + (i % 2) * 0.018);
          canvas.drawCircle(Offset(cx, cy), w * 0.055, hairPaint);
        }
        for (int i = 0; i < 5; i++) {
          final cx = w * (0.385 + i * 0.056);
          canvas.drawCircle(Offset(cx, h * 0.15), w * 0.05, hairPaint);
        }
        break;

      case 'braids':
        for (int i = 0; i < 6; i++) {
          final bx = w * (0.355 + i * 0.058);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(bx - w * 0.016, h * 0.155, w * 0.032, h * 0.12),
              Radius.circular(w * 0.016),
            ),
            hairPaint,
          );
        }
        // Hanging side braids
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.30, h * 0.22, w * 0.028, h * 0.18),
            Radius.circular(w * 0.014),
          ),
          hairPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.672, h * 0.22, w * 0.028, h * 0.18),
            Radius.circular(w * 0.014),
          ),
          hairPaint,
        );
        break;

      case 'dreads':
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.50, h * 0.265), width: w * 0.36, height: h * 0.22),
          3.14,
          3.14,
          true,
          hairPaint,
        );
        for (int i = 0; i < 7; i++) {
          final dx = w * (0.34 + i * 0.053);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(dx - w * 0.018, h * 0.175, w * 0.036, h * 0.17),
              Radius.circular(w * 0.02),
            ),
            hairPaint,
          );
        }
        break;

      case 'man_bun':
        canvas.drawCircle(Offset(w * 0.50, h * 0.105), w * 0.068, hairPaint);
        final bunBase = Path()
          ..moveTo(w * 0.33, h * 0.27)
          ..quadraticBezierTo(w * 0.35, h * 0.15, w * 0.50, h * 0.15)
          ..quadraticBezierTo(w * 0.65, h * 0.15, w * 0.67, h * 0.27)
          ..close();
        canvas.drawPath(bunBase, hairPaint);
        break;

      case 'mohawk':
        final hawk = Path()
          ..moveTo(w * 0.44, h * 0.26)
          ..lineTo(w * 0.42, h * 0.10)
          ..lineTo(w * 0.50, h * 0.07)
          ..lineTo(w * 0.58, h * 0.10)
          ..lineTo(w * 0.56, h * 0.26)
          ..close();
        canvas.drawPath(hawk, hairPaint);
        break;

      case 'spiky':
        final spiky = Path()
          ..moveTo(w * 0.33, h * 0.27)
          ..lineTo(w * 0.35, h * 0.14)
          ..lineTo(w * 0.41, h * 0.20)
          ..lineTo(w * 0.46, h * 0.11)
          ..lineTo(w * 0.51, h * 0.19)
          ..lineTo(w * 0.57, h * 0.11)
          ..lineTo(w * 0.61, h * 0.20)
          ..lineTo(w * 0.66, h * 0.14)
          ..lineTo(w * 0.67, h * 0.27)
          ..close();
        canvas.drawPath(spiky, hairPaint);
        break;

      case 'headband_fade':
        final hFadePath = Path()
          ..moveTo(w * 0.33, h * 0.26)
          ..quadraticBezierTo(w * 0.34, h * 0.14, w * 0.50, h * 0.14)
          ..quadraticBezierTo(w * 0.66, h * 0.14, w * 0.67, h * 0.26)
          ..close();
        canvas.drawPath(hFadePath, hairPaint);
        _paintHeadband(canvas, w, h, jerseyPrimary, jerseyAccent);
        break;

      case 'buzz':
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.50, h * 0.285), width: w * 0.34, height: h * 0.24),
          3.14,
          3.14,
          true,
          Paint()..color = hair.withValues(alpha: 0.78),
        );
        break;

      case 'bald':
        break;

      case 'fade':
      default:
        final fadePath = Path()
          ..moveTo(w * 0.33, h * 0.275)
          ..quadraticBezierTo(w * 0.34, h * 0.145, w * 0.50, h * 0.145)
          ..quadraticBezierTo(w * 0.66, h * 0.145, w * 0.67, h * 0.275)
          ..quadraticBezierTo(w * 0.50, h * 0.235, w * 0.33, h * 0.275)
          ..close();
        canvas.drawPath(fadePath, hairPaint);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.48, h * 0.19), width: w * 0.18, height: h * 0.06),
          3.3,
          1.9,
          false,
          hairHighlightPaint,
        );
        break;
    }

    // 8. Facial Hair Styles (9 options)
    switch (avatarConfig.facialHair) {
      case 'goatee':
        final goateePaint = Paint()
          ..color = hair
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.017;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.50, h * 0.46), width: w * 0.12, height: h * 0.08),
            Radius.circular(w * 0.03),
          ),
          goateePaint,
        );
        break;

      case 'chin_strap':
        final strapPath = Path()
          ..moveTo(w * 0.335, h * 0.37)
          ..quadraticBezierTo(w * 0.34, h * 0.525, w * 0.50, h * 0.525)
          ..quadraticBezierTo(w * 0.66, h * 0.525, w * 0.665, h * 0.37);
        canvas.drawPath(
          strapPath,
          Paint()
            ..color = hair
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.022
            ..strokeCap = StrokeCap.round,
        );
        break;

      case 'mustache':
        final stachePaint = Paint()
          ..color = hair
          ..strokeWidth = w * 0.020
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(w * 0.43, h * 0.422), Offset(w * 0.50, h * 0.414), stachePaint);
        canvas.drawLine(Offset(w * 0.50, h * 0.414), Offset(w * 0.57, h * 0.422), stachePaint);
        break;

      case 'handlebar':
        final barPath = Path()
          ..moveTo(w * 0.40, h * 0.445)
          ..quadraticBezierTo(w * 0.42, h * 0.41, w * 0.50, h * 0.415)
          ..quadraticBezierTo(w * 0.58, h * 0.41, w * 0.60, h * 0.445);
        canvas.drawPath(
          barPath,
          Paint()
            ..color = hair
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.020
            ..strokeCap = StrokeCap.round,
        );
        break;

      case 'soul_patch':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.50, h * 0.48), width: w * 0.04, height: h * 0.045),
            Radius.circular(w * 0.015),
          ),
          hairPaint,
        );
        break;

      case 'boxed_beard':
        final boxedPath = Path()
          ..moveTo(w * 0.335, h * 0.37)
          ..quadraticBezierTo(w * 0.34, h * 0.525, w * 0.50, h * 0.525)
          ..quadraticBezierTo(w * 0.66, h * 0.525, w * 0.665, h * 0.37)
          ..lineTo(w * 0.63, h * 0.435)
          ..quadraticBezierTo(w * 0.50, h * 0.475, w * 0.37, h * 0.435)
          ..close();
        canvas.drawPath(boxedPath, hairPaint);
        final stache = Paint()
          ..color = hair
          ..strokeWidth = w * 0.016
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(w * 0.43, h * 0.42), Offset(w * 0.57, h * 0.42), stache);
        break;

      case 'full_beard':
        final beardPath = Path()
          ..moveTo(w * 0.325, h * 0.365)
          ..quadraticBezierTo(w * 0.32, h * 0.565, w * 0.50, h * 0.565)
          ..quadraticBezierTo(w * 0.68, h * 0.565, w * 0.675, h * 0.365)
          ..lineTo(w * 0.62, h * 0.42)
          ..quadraticBezierTo(w * 0.50, h * 0.465, w * 0.38, h * 0.42)
          ..close();
        canvas.drawPath(beardPath, hairPaint);
        break;

      case 'stubble':
        final stubblePath = Path()
          ..moveTo(w * 0.34, h * 0.385)
          ..quadraticBezierTo(w * 0.35, h * 0.525, w * 0.50, h * 0.525)
          ..quadraticBezierTo(w * 0.65, h * 0.525, w * 0.66, h * 0.385)
          ..close();
        canvas.drawPath(stubblePath, Paint()..color = hair.withValues(alpha: 0.28));
        break;

      case 'none':
      default:
        break;
    }

    // 9. Eyewear Accessories (shades, sport_visor, goggles, round_glasses)
    switch (avatarConfig.eyewear) {
      case 'shades':
        final framePaint = Paint()..color = const Color(0xFF0D0F14);
        final rimPaint = Paint()
          ..color = jerseyAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        final leftLens = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.425, h * 0.34), width: w * 0.115, height: h * 0.065),
          Radius.circular(w * 0.02),
        );
        final rightLens = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.575, h * 0.34), width: w * 0.115, height: h * 0.065),
          Radius.circular(w * 0.02),
        );
        canvas.drawRRect(leftLens, framePaint);
        canvas.drawRRect(rightLens, framePaint);
        canvas.drawRRect(leftLens, rimPaint);
        canvas.drawRRect(rightLens, rimPaint);
        canvas.drawLine(Offset(w * 0.482, h * 0.335), Offset(w * 0.518, h * 0.335), rimPaint);
        break;

      case 'sport_visor':
        final visorRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.50, h * 0.338), width: w * 0.30, height: h * 0.065),
          Radius.circular(w * 0.03),
        );
        canvas.drawRRect(
          visorRect,
          Paint()
            ..shader = LinearGradient(
              colors: [jerseyPrimary, jerseyAccent],
            ).createShader(visorRect.outerRect),
        );
        canvas.drawRRect(
          visorRect,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        break;

      case 'goggles':
        final strapPaint = Paint()
          ..color = const Color(0xFF1F2937)
          ..strokeWidth = w * 0.022;
        canvas.drawLine(Offset(w * 0.325, h * 0.34), Offset(w * 0.365, h * 0.34), strapPaint);
        canvas.drawLine(Offset(w * 0.635, h * 0.34), Offset(w * 0.675, h * 0.34), strapPaint);
        final goggleFill = Paint()..color = AppColors.secondary.withValues(alpha: 0.22);
        final goggleRim = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        final lg = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.425, h * 0.34), width: w * 0.11, height: h * 0.072),
          Radius.circular(w * 0.03),
        );
        final rg = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.575, h * 0.34), width: w * 0.11, height: h * 0.072),
          Radius.circular(w * 0.03),
        );
        canvas.drawRRect(lg, goggleFill);
        canvas.drawRRect(rg, goggleFill);
        canvas.drawRRect(lg, goggleRim);
        canvas.drawRRect(rg, goggleRim);
        canvas.drawLine(Offset(w * 0.48, h * 0.335), Offset(w * 0.52, h * 0.335), goggleRim);
        break;

      case 'round_glasses':
        final wirePaint = Paint()
          ..color = const Color(0xFFFACC15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;
        canvas.drawCircle(Offset(w * 0.425, h * 0.34), w * 0.052, wirePaint);
        canvas.drawCircle(Offset(w * 0.575, h * 0.34), w * 0.052, wirePaint);
        canvas.drawLine(Offset(w * 0.477, h * 0.338), Offset(w * 0.523, h * 0.338), wirePaint);
        break;

      case 'none':
      default:
        break;
    }

    canvas.restore(); // end headBob

    // 9. Animated Dribbling Streetball
    final bounce = math.sin(animPhase * 4 * math.pi).abs();
    final ballCenter = Offset(w * 0.80, h * 0.78 - bounce * h * 0.06);
    final ballRadius = w * 0.075;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.80, h * 0.86),
        width: ballRadius * (1.8 - bounce * 0.5),
        height: ballRadius * 0.45,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    canvas.save();
    canvas.translate(ballCenter.dx, ballCenter.dy);
    canvas.rotate(animPhase * 2 * math.pi);
    canvas.drawCircle(Offset.zero, ballRadius, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      Offset.zero,
      ballRadius,
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final seam = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(-ballRadius, 0), Offset(ballRadius, 0), seam);
    canvas.drawLine(Offset(0, -ballRadius), Offset(0, ballRadius), seam);
    canvas.restore();

    canvas.restore(); // end clipCircle
  }

  @override
  bool shouldRepaint(covariant _PlayerAvatarPainter oldDelegate) {
    return oldDelegate.animPhase != animPhase ||
        oldDelegate.avatarConfig.skinColor != avatarConfig.skinColor ||
        oldDelegate.avatarConfig.hairStyle != avatarConfig.hairStyle ||
        oldDelegate.avatarConfig.hairColor != avatarConfig.hairColor ||
        oldDelegate.avatarConfig.facialHair != avatarConfig.facialHair ||
        oldDelegate.avatarConfig.eyewear != avatarConfig.eyewear ||
        oldDelegate.avatarConfig.armSleeve != avatarConfig.armSleeve ||
        oldDelegate.avatarConfig.chain != avatarConfig.chain ||
        oldDelegate.jerseyConfig.pattern != jerseyConfig.pattern ||
        oldDelegate.jerseyConfig.primaryColor != jerseyConfig.primaryColor ||
        oldDelegate.jerseyConfig.secondaryColor != jerseyConfig.secondaryColor ||
        oldDelegate.jerseyConfig.accentColor != jerseyConfig.accentColor;
  }
}
