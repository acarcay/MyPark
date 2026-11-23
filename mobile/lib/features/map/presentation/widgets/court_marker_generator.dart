import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class CourtMarkerGenerator {
  CourtMarkerGenerator._();

  static final Map<String, Uint8List> _cache = {};

  static Future<Uint8List> buildMarkerBytes({
    required int openMatchesCount,
    int activePlayersCount = 0,
  }) async {
    final cacheKey = '${openMatchesCount}_$activePlayersCount';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    const double size = 128.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const center = Offset(size / 2, size / 2);
    final hasActiveMatches = openMatchesCount > 0;
    final hasLivePlayers = activePlayersCount > 0;
    final isHot = hasActiveMatches || hasLivePlayers;

    if (isHot) {
      final glowColor = hasActiveMatches ? AppColors.primary : AppColors.success;
      final glowPaint = Paint()
        ..color = glowColor.withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
      canvas.drawCircle(center, 44, glowPaint);

      final ringPaint = Paint()
        ..color = glowColor.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5;
      canvas.drawCircle(center, 36, ringPaint);
    }

    // Core marker circle
    final corePaint = Paint()
      ..color = hasActiveMatches
          ? AppColors.primary
          : hasLivePlayers
              ? AppColors.surfaceElevated
              : AppColors.surfaceElevated;
    canvas.drawCircle(center, 28, corePaint);

    // Marker border
    final borderPaint = Paint()
      ..color = hasActiveMatches
          ? Colors.white
          : hasLivePlayers
              ? AppColors.success
              : AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawCircle(center, 28, borderPaint);

    // Basketball seam lines inside marker
    final seamPaint = Paint()
      ..color = hasActiveMatches
          ? AppColors.background.withValues(alpha: 0.65)
          : AppColors.secondary.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawLine(
      Offset(center.dx - 24, center.dy),
      Offset(center.dx + 24, center.dy),
      seamPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 24),
      Offset(center.dx, center.dy + 24),
      seamPaint,
    );

    // Bottom pointer triangle
    final pointerPath = Path()
      ..moveTo(center.dx - 10, center.dy + 25)
      ..lineTo(center.dx, center.dy + 42)
      ..lineTo(center.dx + 10, center.dy + 25)
      ..close();
    canvas.drawPath(
      pointerPath,
      Paint()
        ..color = hasActiveMatches
            ? AppColors.primary
            : hasLivePlayers
                ? AppColors.success
                : AppColors.secondary,
    );

    // Top-right badge: Upcoming OPEN matches count
    if (hasActiveMatches) {
      const badgeCenter = Offset(size * 0.74, size * 0.26);
      canvas.drawCircle(badgeCenter, 16, Paint()..color = AppColors.secondary);
      canvas.drawCircle(
        badgeCenter,
        16,
        Paint()
          ..color = AppColors.background
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: openMatchesCount > 9 ? '9+' : '$openMatchesCount',
          style: const TextStyle(
            color: AppColors.background,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(
          badgeCenter.dx - textPainter.width / 2,
          badgeCenter.dy - textPainter.height / 2,
        ),
      );
    }

    // Top-left badge: Live checked-in players count (neon green)
    if (hasLivePlayers) {
      const liveCenter = Offset(size * 0.26, size * 0.26);
      canvas.drawCircle(liveCenter, 16, Paint()..color = AppColors.success);
      canvas.drawCircle(
        liveCenter,
        16,
        Paint()
          ..color = AppColors.background
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      final liveTextPainter = TextPainter(
        text: TextSpan(
          text: activePlayersCount > 9 ? '9+' : '$activePlayersCount',
          style: const TextStyle(
            color: AppColors.background,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      liveTextPainter.paint(
        canvas,
        Offset(
          liveCenter.dx - liveTextPainter.width / 2,
          liveCenter.dy - liveTextPainter.height / 2,
        ),
      );
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();
    _cache[cacheKey] = bytes;
    return bytes;
  }
}
