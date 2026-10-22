import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One piece of falling confetti.
class ConfettiPiece {
  const ConfettiPiece({
    required this.center,
    required this.width,
    required this.height,
    required this.rotation,
    required this.color,
    required this.opacity,
  });

  final Offset center;
  final double width;
  final double height;
  final double rotation;
  final Color color;
  final double opacity;

  bool get visible => opacity > 0;
}

const List<Color> _colors = <Color>[
  Color(0xFF16834B),
  Color(0xFFF3B43F),
  Color(0xFF3FB27F),
  Color(0xFFF7D67A),
];

/// Every piece for a given [progress] of the celebration.
///
/// The pieces are deterministic so the burst looks the same on every run, and
/// every piece has left the screen by the time [progress] reaches 1, which is
/// where the summary's animation stops.
List<ConfettiPiece> confettiPieces(double progress, Size size) {
  if (progress <= 0 || size.isEmpty) return const <ConfettiPiece>[];
  final random = math.Random(2026);
  final pieces = <ConfettiPiece>[];

  for (var i = 0; i < 54; i++) {
    final x = random.nextDouble();
    final delay = random.nextDouble() * 0.3;
    final drift = 14 + random.nextDouble() * 18;
    final spin = (random.nextDouble() - 0.5) * 14;
    final rotation = random.nextDouble() * math.pi;
    final width = 4.0 + random.nextDouble() * 5;
    final height = 7.0 + random.nextDouble() * 9;
    final color = _colors[random.nextInt(_colors.length)];
    final lift = random.nextDouble() * 60;

    // Normalised so the slowest pieces finish exactly at progress 1.
    final window = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
    if (window <= 0) continue;

    final fade = window > 0.82 ? (1 - window) / 0.18 : 1.0;
    final dx = x * size.width + math.sin(window * math.pi * 2 + i) * drift;
    final dy = -40 - lift + window * (size.height + 140 + lift);

    pieces.add(
      ConfettiPiece(
        center: Offset(dx, dy),
        width: width,
        height: height,
        rotation: rotation + spin * window,
        color: color,
        opacity: fade.clamp(0.0, 1.0),
      ),
    );
  }
  return pieces;
}

/// Paints the confetti burst used by the level summary.
class ConfettiPainter extends CustomPainter {
  ConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final piece in confettiPieces(progress, size)) {
      if (!piece.visible) continue;
      canvas.save();
      canvas.translate(piece.center.dx, piece.center.dy);
      canvas.rotate(piece.rotation);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.width,
            height: piece.height,
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = piece.color.withValues(alpha: piece.opacity),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
