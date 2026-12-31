import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/agents.dart';
import '../theme.dart';

/// App khulte hi kuch second ka animation: saare agents ke rang milkar
/// ek gola bante hain. Chhoo kar chhod sakte hain.
class AppIntro extends StatefulWidget {
  final VoidCallback onDone;
  const AppIntro({super.key, required this.onDone});

  @override
  State<AppIntro> createState() => _AppIntroState();
}

class _AppIntroState extends State<AppIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3000));
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(_finish);
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _part(double v, double from, double to) =>
      Curves.easeOutCubic.transform(((v - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Material(
          color: AppColors.bg,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final v = _c.value;
              const name = 'VEDANT AI';
              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(painter: _IntroPainter(v)),
                  Align(
                    alignment: const Alignment(0, 0.38),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // ek ek akshar upar aata hai
                              for (var i = 0; i < name.length; i++)
                                Transform.translate(
                                  offset: Offset(
                                      0,
                                      24 *
                                          (1 -
                                              _part(v, 0.45 + i * 0.03,
                                                  0.65 + i * 0.03))),
                                  child: Opacity(
                                    opacity: _part(
                                        v, 0.45 + i * 0.03, 0.65 + i * 0.03),
                                    child: Text(name[i],
                                        style: sora(
                                            size: 34,
                                            weight: FontWeight.w800,
                                            spacing: 4)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Opacity(
                          opacity: _part(v, 0.72, 0.92),
                          child: Text('Aapka apna AI assistant',
                              style: inter(
                                  size: 14, color: AppColors.textSecondary)),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
}

class _IntroPainter extends CustomPainter {
  final double v;
  _IntroPainter(this.v);

  @override
  void paint(Canvas cv, Size s) {
    final c = Offset(s.width / 2, s.height * 0.40);
    final gather = Curves.easeInOutCubic.transform((v / 0.5).clamp(0.0, 1.0));
    final orb = Curves.easeOutBack.transform(((v - 0.38) / 0.3).clamp(0.0, 1.0));
    final gold = kAgents.first.c1;

    // har agent ke rang ka ek bindu, ghoomta hua beech me aata hai
    for (var i = 0; i < kAgents.length; i++) {
      final col = kAgents[i].c1;
      for (var k = 0; k < 6; k++) {
        final g = gather - k * 0.035;
        final angle =
            i * 2 * math.pi / kAgents.length + g.clamp(0.0, 1.0) * 3.4;
        final dist = s.longestSide * 0.55 * (1 - g.clamp(0.0, 1.0)) + 34 * (1 - orb);
        final p = c + Offset(math.cos(angle), math.sin(angle)) * dist;
        final fade = (1 - k / 6) * (1 - orb.clamp(0.0, 1.0));
        cv.drawCircle(p, 7.0 - k,
            Paint()..color = col.withOpacity((0.95 * fade).clamp(0.0, 1.0)));
      }
    }

    if (orb <= 0) return;
    // failti leherein
    for (var k = 0; k < 3; k++) {
      final f = ((v - 0.45 - k * 0.12) / 0.4).clamp(0.0, 1.0);
      if (f == 0 || f == 1) continue;
      cv.drawCircle(
          c,
          60 + f * 190,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = gold.withOpacity(0.5 * (1 - f)));
    }
    final r = 58.0 * orb;
    cv.drawCircle(
      c,
      r * 2.1,
      Paint()
        ..shader = RadialGradient(colors: [
          gold.withOpacity(0.45),
          gold.withOpacity(0),
        ]).createShader(Rect.fromCircle(center: c, radius: r * 2.1)),
    );
    cv.drawCircle(
      c,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kAgents.first.c1, kAgents.first.c2],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final mark = Path()
      ..moveTo(c.dx - r * 0.42, c.dy - r * 0.34)
      ..lineTo(c.dx, c.dy + r * 0.42)
      ..lineTo(c.dx + r * 0.42, c.dy - r * 0.34);
    cv.drawPath(
      mark,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.17
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.onAcc,
    );
  }

  @override
  bool shouldRepaint(covariant _IntroPainter old) => old.v != v;
}
