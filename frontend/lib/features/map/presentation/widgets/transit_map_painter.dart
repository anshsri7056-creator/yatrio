import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Paints an illustrative offline Bhopal street map, route polyline, stop pins,
/// and moving bus/traveller markers without requiring external map SDKs or keys.
class TransitMapPainter extends CustomPainter {
  const TransitMapPainter({
    required this.polylinePoints,
    required this.stopMarkers,
    required this.primaryMarkerProgress,
    this.secondaryMarkerProgress,
    this.zoomScale = 1.0,
    this.panOffset = Offset.zero,
    this.dimmed = false,
  });

  final List<Offset> polylinePoints;
  final List<({Offset point, String label})> stopMarkers;
  final double primaryMarkerProgress;
  final double? secondaryMarkerProgress;
  final double zoomScale;
  final Offset panOffset;
  final bool dimmed;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.mapGround);

    canvas.save();
    final center = Offset(size.width / 2, size.height / 2);
    canvas.translate(center.dx + panOffset.dx, center.dy + panOffset.dy);
    canvas.scale(zoomScale, zoomScale);
    canvas.translate(-center.dx, -center.dy);

    _drawCityFeatures(canvas, size);
    _drawRoadNetwork(canvas, size);
    _drawAreaLabels(canvas, size);
    _drawRoutePolyline(canvas, size);
    _drawStopMarkers(canvas, size);
    _drawBusMarkers(canvas, size);

    canvas.restore();

    if (dimmed) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = AppColors.overlayCharcoal.withValues(alpha: 0.78),
      );
    }
  }

  void _drawCityFeatures(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Upper Lake (Bhojtal) water body on the west side of Bhopal
    final lakePath = Path()
      ..moveTo(0, h * 0.24)
      ..quadraticBezierTo(w * 0.18, h * 0.27, w * 0.26, h * 0.36)
      ..quadraticBezierTo(w * 0.29, h * 0.48, w * 0.16, h * 0.56)
      ..lineTo(0, h * 0.58)
      ..close();
    canvas.drawPath(lakePath, Paint()..color = AppColors.mapWater);

    // Van Vihar & TT Nagar green parks
    final parkPaint = Paint()..color = AppColors.mapPark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.05, h * 0.59, w * 0.22, h * 0.16),
        const Radius.circular(18),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.50, h * 0.62, w * 0.16, h * 0.12),
        const Radius.circular(14),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.72, h * 0.10, w * 0.18, h * 0.14),
        const Radius.circular(14),
      ),
      parkPaint,
    );

    // Urban building blocks
    final blockPaint = Paint()..color = AppColors.mapBlock;
    final blocks = [
      Rect.fromLTWH(w * 0.30, h * 0.12, w * 0.18, h * 0.11),
      Rect.fromLTWH(w * 0.54, h * 0.12, w * 0.14, h * 0.11),
      Rect.fromLTWH(w * 0.34, h * 0.30, w * 0.16, h * 0.10),
      Rect.fromLTWH(w * 0.58, h * 0.30, w * 0.20, h * 0.11),
      Rect.fromLTWH(w * 0.34, h * 0.46, w * 0.14, h * 0.11),
      Rect.fromLTWH(w * 0.60, h * 0.46, w * 0.22, h * 0.12),
      Rect.fromLTWH(w * 0.70, h * 0.64, w * 0.20, h * 0.15),
      Rect.fromLTWH(w * 0.14, h * 0.78, w * 0.24, h * 0.12),
    ];
    for (final rect in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        blockPaint,
      );
    }
  }

  void _drawRoadNetwork(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final minorPaint = Paint()
      ..color = AppColors.mapRoadMinor
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final majorBorderPaint = Paint()
      ..color = AppColors.mapRoadBorder
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final majorPaint = Paint()
      ..color = AppColors.mapRoadMajor
      ..strokeWidth = 8.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Minor grid streets
    final minorPaths = [
      (Offset(w * 0.15, h * 0.10), Offset(w * 0.88, h * 0.10)),
      (Offset(w * 0.28, h * 0.26), Offset(w * 0.90, h * 0.26)),
      (Offset(w * 0.30, h * 0.42), Offset(w * 0.92, h * 0.42)),
      (Offset(w * 0.30, h * 0.60), Offset(w * 0.90, h * 0.60)),
      (Offset(w * 0.12, h * 0.76), Offset(w * 0.86, h * 0.76)),
      (Offset(w * 0.32, h * 0.08), Offset(w * 0.32, h * 0.86)),
      (Offset(w * 0.52, h * 0.08), Offset(w * 0.52, h * 0.86)),
      (Offset(w * 0.70, h * 0.08), Offset(w * 0.70, h * 0.86)),
    ];
    for (final (start, end) in minorPaths) {
      canvas.drawLine(start, end, minorPaint);
    }

    // Major arterial corridors (VIP Road, Link Road, Hamidia Road)
    final arterialPaths = [
      Path()
        ..moveTo(w * 0.08, h * 0.16)
        ..quadraticBezierTo(w * 0.38, h * 0.28, w * 0.92, h * 0.34),
      Path()
        ..moveTo(w * 0.24, h * 0.12)
        ..lineTo(w * 0.46, h * 0.38)
        ..lineTo(w * 0.42, h * 0.86),
      Path()
        ..moveTo(w * 0.46, h * 0.38)
        ..lineTo(w * 0.68, h * 0.48)
        ..lineTo(w * 0.78, h * 0.80),
    ];
    for (final path in arterialPaths) {
      canvas.drawPath(path, majorBorderPaint);
      canvas.drawPath(path, majorPaint);
    }
  }

  void _drawAreaLabels(Canvas canvas, Size size) {
    final labels = [
      ('Upper Lake', Offset(size.width * 0.06, size.height * 0.40)),
      ('VIP Road', Offset(size.width * 0.22, size.height * 0.16)),
      ('MP Nagar', Offset(size.width * 0.62, size.height * 0.49)),
      ('TT Nagar', Offset(size.width * 0.33, size.height * 0.55)),
    ];
    for (final (text, pos) in labels) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            color: Color(0xFF6B7280),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, pos);
    }
  }

  void _drawRoutePolyline(Canvas canvas, Size size) {
    if (polylinePoints.length < 2) return;
    final path = Path();
    final first = _toCanvas(polylinePoints.first, size);
    path.moveTo(first.dx, first.dy);
    for (int i = 1; i < polylinePoints.length; i++) {
      final pt = _toCanvas(polylinePoints[i], size);
      path.lineTo(pt.dx, pt.dy);
    }

    // White halo + vivid brand azure route line
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.white
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.brandAzure
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawStopMarkers(Canvas canvas, Size size) {
    for (int i = 0; i < stopMarkers.length; i++) {
      final marker = stopMarkers[i];
      final pos = _toCanvas(marker.point, size);
      final isEndpoint = i == 0 || i == stopMarkers.length - 1;

      canvas.drawCircle(
        pos,
        isEndpoint ? 7.5 : 5.5,
        Paint()..color = AppColors.white,
      );
      canvas.drawCircle(
        pos,
        isEndpoint ? 5 : 3.5,
        Paint()
          ..color = i == stopMarkers.length - 1
              ? AppColors.green
              : AppColors.royalCobalt,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: marker.label,
          style: const TextStyle(
            color: AppColors.mainText,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            backgroundColor: Color(0xCCFFFFFF),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos + const Offset(8, -6));
    }
  }

  void _drawBusMarkers(Canvas canvas, Size size) {
    final primaryPos = pointOnPolyline(
      polylinePoints,
      primaryMarkerProgress,
      size,
    );
    if (primaryPos != null) {
      // Pulsing halo
      canvas.drawCircle(
        primaryPos,
        22,
        Paint()..color = AppColors.brandAzure.withValues(alpha: 0.22),
      );
      canvas.drawCircle(primaryPos, 12, Paint()..color = AppColors.white);
      canvas.drawCircle(primaryPos, 9, Paint()..color = AppColors.brandAzure);
    }

    if (secondaryMarkerProgress != null) {
      final secondPos = pointOnPolyline(
        polylinePoints,
        secondaryMarkerProgress!,
        size,
      );
      if (secondPos != null) {
        canvas.drawCircle(secondPos, 14, Paint()..color = AppColors.white);
        canvas.drawCircle(
          secondPos,
          11,
          Paint()..color = AppColors.royalCobalt,
        );
        canvas.drawCircle(secondPos, 4, Paint()..color = AppColors.white);
      }
    }
  }

  static Offset _toCanvas(Offset normalized, Size size) {
    return Offset(normalized.dx * size.width, normalized.dy * size.height);
  }

  static Offset? pointOnPolyline(
    List<Offset> points,
    double progress,
    Size size,
  ) {
    if (points.isEmpty) return null;
    if (points.length == 1) return _toCanvas(points.first, size);

    final clamped = progress.clamp(0.0, 1.0);
    double totalLength = 0;
    final segmentLengths = <double>[];
    for (int i = 0; i < points.length - 1; i++) {
      final len = (points[i + 1] - points[i]).distance;
      segmentLengths.add(len);
      totalLength += len;
    }
    if (totalLength == 0) return _toCanvas(points.first, size);

    double target = clamped * totalLength;
    for (int i = 0; i < segmentLengths.length; i++) {
      final segLen = segmentLengths[i];
      if (target <= segLen || i == segmentLengths.length - 1) {
        final t = segLen == 0 ? 0.0 : (target / segLen).clamp(0.0, 1.0);
        final p = Offset.lerp(points[i], points[i + 1], t)!;
        return _toCanvas(p, size);
      }
      target -= math.max(0.0001, segLen);
    }
    return _toCanvas(points.last, size);
  }

  @override
  bool shouldRepaint(covariant TransitMapPainter oldDelegate) {
    return oldDelegate.primaryMarkerProgress != primaryMarkerProgress ||
        oldDelegate.secondaryMarkerProgress != secondaryMarkerProgress ||
        oldDelegate.zoomScale != zoomScale ||
        oldDelegate.panOffset != panOffset ||
        oldDelegate.dimmed != dimmed ||
        oldDelegate.polylinePoints != polylinePoints;
  }
}
