import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'aarast_journey_profile.dart';
import 'aarast_v3_foundations.dart';

/// The journey's pictures: the fireworks (prototype `v3/lights.dart`) and
/// the splash photo. The drawn night sky with its wedding lights went with
/// the band over the way in (D185).
///
/// Painted with solid colours, opacity and blur only (DECISIONS 2026-10-22,
/// D3): the visual contract bans gradients and shadows.
abstract final class JourneyArt {
  /// The warm bulb colour.
  static const warm = Color(0xFFFFE3A3);
}

/// One firework: where (0..1 of the size), its colour and its radius.
typedef JourneyBurst = (Offset, Color, double);

/// Fireworks behind the lights.
class JourneyFireworksPainter extends CustomPainter {
  const JourneyFireworksPainter({required this.bursts, this.alpha = 0.8});

  /// The three bursts drawn over the plan's sky; the small one is the
  /// plan's middle shade.
  static List<JourneyBurst> burstsFor(JourneyAccent accent) => [
    (const Offset(0.28, 0.45), AarastV3Color.saffron, 44.0),
    (const Offset(0.66, 0.38), JourneyArt.warm, 52.0),
    (const Offset(0.86, 0.62), accent.primaryMid, 30.0),
  ];

  final List<JourneyBurst> bursts;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(3);
    for (final burst in bursts) {
      final c = Offset(burst.$1.dx * size.width, burst.$1.dy * size.height);
      canvas.drawCircle(
        c,
        burst.$3 * 0.5,
        Paint()
          ..color = burst.$2.withValues(alpha: alpha * 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
      for (var i = 0; i < 28; i++) {
        final a = i * 2 * math.pi / 28 + rnd.nextDouble() * 0.1;
        final r = burst.$3 * (0.75 + rnd.nextDouble() * 0.25);
        final paint = Paint()
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..color = burst.$2.withValues(alpha: alpha);
        final dir = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(c + dir * r * 0.35, c + dir * r, paint);
        canvas.drawCircle(
          c + dir * r,
          1.6,
          Paint()..color = burst.$2.withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant JourneyFireworksPainter old) =>
      old.bursts != bursts || old.alpha != alpha;
}

/// The splash photo: the night sky and its fireworks, in their natural
/// colours, melting into the kit's solid [base] at the bottom. The asset
/// is the sky alone, cut to what is drawn, so nothing is decoded to be hidden.
class JourneyCelebrationSky extends StatelessWidget {
  const JourneyCelebrationSky({
    required this.base,
    this.alignment = Alignment.topCenter,
    this.fadeFrom = 0.55,
    super.key,
  });

  static const asset = 'assets/images/journey/celebration_sky.jpg';

  final Color base;

  /// Which part of the photo a frame shorter than it keeps: the opening's
  /// tall sky keeps its top; a short hero keeps its middle, where the
  /// bursts are.
  final Alignment alignment;

  /// Where the melt into [base] starts, as a share of the height: lower in
  /// a short hero whose words take only its foot.
  final double fadeFrom;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ColoredBox(
        color: base,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              alignment: alignment,
              excludeFromSemantics: true,
              // On a cold start the photo decodes a frame or two after the
              // night is drawn: it comes in softly, not with a jump.
              frameBuilder: (context, child, frame, synchronous) => synchronous
                  ? child
                  : AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: AarastV3Motion.standard,
                      curve: AarastV3Motion.curve,
                      child: child,
                    ),
            ),
            CustomPaint(painter: _FadeIntoPainter(base, from: fadeFrom)),
          ],
        ),
      ),
    );
  }
}

/// A solid band at the bottom, softened by blur so the sky melts into it.
class _FadeIntoPainter extends CustomPainter {
  const _FadeIntoPainter(this.color, {this.from = 0.55});

  final Color color;

  /// Where the melt starts, as a share of the height.
  final double from;

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height * from;
    // Reach four blur radii past every other edge, so only the top fades.
    final reach = size.height * 0.32;
    canvas.drawRect(
      Rect.fromLTRB(-reach, top, size.width + reach, size.height + reach),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.height * 0.08),
    );
    // The solid floor starts only where the blur is already opaque (more
    // than three blur radii below its edge), so no seam shows.
    canvas.drawRect(
      Rect.fromLTRB(0, size.height * (from + 0.25), size.width, size.height),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _FadeIntoPainter old) =>
      old.color != color || old.from != from;
}
