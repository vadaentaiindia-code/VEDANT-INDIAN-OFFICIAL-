import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/agents.dart';
import '../state/assistant_state.dart';
import '../theme.dart';
import 'orb.dart';

/// Agent ko bulane par poori screen wala animation. Har agent ka alag.
class AgentIntro extends StatefulWidget {
  final Agent agent;
  final String line;
  final VoidCallback onSkip;
  const AgentIntro({
    super.key,
    required this.agent,
    required this.line,
    required this.onSkip,
  });

  @override
  State<AgentIntro> createState() => _AgentIntroState();
}

class _AgentIntroState extends State<AgentIntro>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _t = ValueNotifier(0);
  late final Ticker _tk;

  @override
  void initState() {
    super.initState();
    _tk = createTicker((d) => _t.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _tk.dispose();
    _t.dispose();
    super.dispose();
  }

  // shuru se aakhir tak 0 -> 1
  static double _in(double t, double from, double to) =>
      Curves.easeOutCubic.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final a = widget.agent;
    final still = MediaQuery.of(context).disableAnimations;
    _tk.muted = still;
    final screen = MediaQuery.of(context).size;
    final inset = MediaQuery.of(context).padding;
    final size =
        math.min(240.0, math.min(screen.width * 0.6, screen.height * 0.3));
    // gola aur peeche ka animation, dono isi ek jagah par tikte hain
    final orbY = screen.height * 0.42;
    final shadow = [Shadow(color: a.skin.bg, blurRadius: 10)];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onSkip,
      child: Material(
        color: a.skin.bg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.25),
              radius: 1.1,
              colors: [a.skin.deep, a.skin.bg],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _ScenePainter(_t, a, still, orbY / screen.height)),
              ValueListenableBuilder<double>(
                valueListenable: _t,
                builder: (_, value, __) {
                  final t = still ? 9.0 : value;
                  final pop = _in(t, 0.1, 0.9);
                  final name = _in(t, 0.5, 1.3);
                  final shown = (math.max(0.0, t - 0.8) * 32).floor();
                  final chars = widget.line.characters;
                  return Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: orbY - size / 2,
                        height: size,
                        child: Center(
                          child: Transform.scale(
                            scale: 0.3 + 0.7 * pop,
                            child: Opacity(
                              opacity: pop,
                              child: Orb(
                                  state: OrbState.speaking,
                                  agent: a,
                                  size: size),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 24,
                        right: 24,
                        top: orbY + size / 2 + 18,
                        child: Column(
                          children: [
                            Opacity(
                              opacity: name,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  a.name.toUpperCase(),
                                  style: sora(
                                    size: 40,
                                    weight: FontWeight.w800,
                                    color: a.c1,
                                    spacing: 2 + 12 * (1 - name),
                                  ).copyWith(shadows: shadow),
                                ),
                              ),
                            ),
                            Opacity(
                              opacity: _in(t, 0.9, 1.6),
                              child: Text(a.tagline,
                                  textAlign: TextAlign.center,
                                  style: inter(
                                          size: 13.5,
                                          color: AppColors.textSecondary)
                                      .copyWith(shadows: shadow)),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 28,
                        right: 28,
                        bottom: inset.bottom + 24,
                        child: Column(
                          children: [
                            SizedBox(
                              height: 120,
                              child: Text(
                                chars.take(shown).toString(),
                                textAlign: TextAlign.center,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: sora(
                                        size: 18,
                                        weight: FontWeight.w500,
                                        height: 1.45)
                                    .copyWith(shadows: shadow),
                              ),
                            ),
                            Text('Aage badhne ke liye chhuein',
                                style: inter(
                                    size: 11.5,
                                    color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Har agent ke peeche uska apna chalta hua scene.
class _ScenePainter extends CustomPainter {
  final ValueNotifier<double> time;
  final Agent a;
  final bool still;
  final double centerY; // gola screen ki kitni oonchai par hai (0..1)
  _ScenePainter(this.time, this.a, this.still, this.centerY)
      : super(repaint: time);

  // 0..1 ke beech hamesha wahi "random" number
  static double _r(int i) => (math.sin(i * 127.1 + 311.7) * 43758.5453) % 1.0;

  Paint _fill(Color c, double op) =>
      Paint()..color = c.withOpacity(op.clamp(0.0, 1.0));

  Paint _line(Color c, double op, [double w = 1.4]) => _fill(c, op)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas cv, Size s) {
    final t = still ? 3.0 : time.value;
    final grow = Curves.easeOutCubic.transform((t / 1.4).clamp(0.0, 1.0));
    final c = Offset(s.width / 2, s.height * centerY);
    final far = s.longestSide;
    final c1 = a.c1, c2 = a.c2;

    switch (a.id) {
      case 'vedant': // suraj ki kirnein
        for (var i = 0; i < 28; i++) {
          final g = i * math.pi / 14 + t * 0.18;
          final len = far * grow * (i.isEven ? 0.62 : 0.42);
          final d = Offset(math.cos(g), math.sin(g));
          cv.drawLine(c + d * 130, c + d * (130 + len * (0.8 + 0.2 * math.sin(t * 2 + i))),
              _line(i.isEven ? c1 : c2, 0.22, i.isEven ? 5 : 2));
        }
        break;
      case 'meera': // udti pankhudiyan
        for (var i = 0; i < 34; i++) {
          final speed = 30 + 50 * _r(i);
          final y = s.height + 40 - ((t * speed + _r(i + 50) * (s.height + 80)) % (s.height + 80));
          final x = _r(i + 9) * s.width + math.sin(t * 1.2 + i) * 22;
          cv.save();
          cv.translate(x, y);
          cv.rotate(t * (0.4 + _r(i + 3)) + i);
          final w = (8 + 12 * _r(i + 7)) * grow;
          cv.drawOval(Rect.fromCenter(center: Offset.zero, width: w, height: w * 1.9),
              _fill(i % 3 == 0 ? c2 : c1, 0.34));
          cv.restore();
        }
        break;
      case 'jarvis': // ghoomte chaukor jaal
        for (var k = 0; k < 6; k++) {
          cv.save();
          cv.translate(c.dx, c.dy);
          cv.rotate((k.isEven ? 1 : -1) * t * (0.12 + k * 0.03) + k * 0.35);
          final half = (125.0 + k * 34) * grow;
          final box = Rect.fromCircle(center: Offset.zero, radius: half);
          cv.drawRect(box, _line(k.isEven ? c1 : c2, 0.42 - k * 0.05));
          for (final p in [box.topLeft, box.topRight, box.bottomLeft, box.bottomRight]) {
            cv.drawCircle(p, 2.6, _fill(c1, 0.7 - k * 0.09));
          }
          cv.restore();
        }
        break;
      case 'friday': // tez raftaar lakeerein
        for (var i = 0; i < 40; i++) {
          final speed = 260 + 420 * _r(i);
          final span = s.width + 260;
          final x = ((t * speed + _r(i + 20) * span) % span) - 130;
          final y = _r(i + 40) * s.height;
          final len = (40 + 90 * _r(i + 5)) * grow;
          cv.drawLine(Offset(x, y), Offset(x - len, y + len * 0.35),
              _line(i % 2 == 0 ? c1 : c2, 0.45, 1.5 + 2 * _r(i + 11)));
        }
        break;
      case 'vision': // dheere khilta phool
        final r = 62.0;
        for (var i = 0; i < 19; i++) {
          final ring = i == 0 ? 0 : i < 7 ? 1 : 2;
          final g = ring == 1
              ? i * math.pi / 3
              : (i - 7) * math.pi / 6;
          final dist = ring * r * (ring == 2 ? 0.93 : 1.0);
          final p = c + Offset(math.cos(g + t * 0.1), math.sin(g + t * 0.1)) * dist * grow;
          final show = ((t - ring * 0.45) / 0.9).clamp(0.0, 1.0);
          cv.drawCircle(p, r * show * (1 + 0.04 * math.sin(t * 1.5 + i)),
              _line(ring == 1 ? c2 : c1, 0.30));
        }
        break;
      case 'ultron': // toota hua signal
        final beat = (t * 9).floor();
        for (var i = 0; i < 26; i++) {
          final k = i * 31 + beat;
          if (_r(k) < 0.45) continue;
          final y = _r(i + 2) * s.height;
          final w = s.width * (0.12 + 0.6 * _r(k + 1)) * grow;
          final x = _r(k + 2) * (s.width - w);
          cv.drawRect(Rect.fromLTWH(x, y, w, 1.5 + 9 * _r(k + 3)),
              _fill(i % 3 == 0 ? c2 : c1, 0.16 + 0.22 * _r(k + 4)));
        }
        break;
      case 'karen': // khushi ki leherein
        for (var i = 0; i < 5; i++) {
          final p = i == 0 ? c : Offset(_r(i) * s.width, _r(i + 8) * s.height);
          for (var k = 0; k < 3; k++) {
            final f = (t * 0.55 + k / 3 + _r(i + 4)) % 1.0;
            cv.drawCircle(p, (i == 0 ? 120 + f * 190 : 10 + f * 80) * grow,
                _line(k.isEven ? c1 : c2, 0.55 * (1 - f), 2.4));
          }
        }
        break;
      case 'guru': // gyaan ke grah
        for (var k = 0; k < 4; k++) {
          cv.save();
          cv.translate(c.dx, c.dy);
          cv.rotate(k * math.pi / 4 + t * 0.05);
          final rx = (140.0 + k * 22) * grow, ry = (52.0 + k * 12) * grow;
          cv.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
              _line(c2, 0.30));
          final g = t * (1.1 - k * 0.18) + k * 2;
          final p = Offset(math.cos(g) * rx, math.sin(g) * ry);
          cv.drawCircle(p, 7, _fill(c1, 0.95));
          cv.drawCircle(p, 15, _fill(c1, 0.22));
          cv.restore();
        }
        for (var i = 0; i < 24; i++) {
          final y = s.height - ((t * (18 + 30 * _r(i)) + _r(i + 33) * s.height) % s.height);
          cv.drawCircle(Offset(_r(i + 61) * s.width, y), 1.5 + 2 * _r(i + 5), _fill(c1, 0.55));
        }
        break;
      case 'arya': // upar jaata business
        final n = 12;
        final gap = s.width / n;
        for (var i = 0; i < n; i++) {
          final rise = ((t - i * 0.08) / 1.2).clamp(0.0, 1.0);
          final h = s.height * (0.07 + 0.026 * i + 0.025 * math.sin(t * 2 + i)) *
              Curves.easeOutBack.transform(rise);
          cv.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(i * gap + 3, s.height - h, gap - 6, h + 8),
                  const Radius.circular(6)),
              _fill(Color.lerp(c2, c1, i / n)!, 0.26));
        }
        for (var k = 1; k < 7; k++) {
          cv.drawLine(Offset(0, s.height * k / 7), Offset(s.width, s.height * k / 7),
              _line(c1, 0.07, 1));
        }
        break;
      case 'doom': // shahi heere
        for (var k = 0; k < 8; k++) {
          final h = (110.0 + k * 40) * grow * (1 + 0.025 * math.sin(t * 1.4 - k * 0.6));
          final path = Path()
            ..moveTo(c.dx, c.dy - h * 1.25)
            ..lineTo(c.dx + h, c.dy)
            ..lineTo(c.dx, c.dy + h * 1.25)
            ..lineTo(c.dx - h, c.dy)
            ..close();
          cv.drawPath(path, _line(k.isEven ? c1 : c2, 0.40 - k * 0.04, k.isEven ? 3 : 1));
        }
        break;
      case 'venom': // gehri behti dhaarein
        for (var k = 0; k < 9; k++) {
          final base = s.height * (0.08 + k * 0.11);
          final path = Path()..moveTo(0, base);
          for (var x = 0.0; x <= s.width + 8; x += 8) {
            path.lineTo(
                x,
                base +
                    grow * 26 * math.sin(x * 0.016 + t * 1.6 + k) +
                    grow * 14 * math.sin(x * 0.041 - t * 2.3 + k * 2));
          }
          cv.drawPath(path, _line(k % 3 == 0 ? c1 : c2, 0.30, 2 + 3 * _r(k)));
        }
        break;
      case 'deadpool': // comic wala dhamaka
        for (var x = 0; x * 26 < s.width + 26; x++) {
          for (var y = 0; y * 26 < s.height + 26; y++) {
            final p = Offset(x * 26.0 + (y.isOdd ? 13 : 0), y * 26.0);
            final wave = math.sin((p - c).distance * 0.03 - t * 5);
            cv.drawCircle(p, (1.6 + 2.2 * wave).clamp(0.0, 4.0) * grow, _fill(c2, 0.34));
          }
        }
        final burst = Path();
        for (var i = 0; i <= 32; i++) {
          final g = i * math.pi / 16 + math.sin(t * 2) * 0.06;
          final r = (i.isEven ? 190.0 : 138.0) * grow * (1 + 0.04 * math.sin(t * 7 + i));
          final p = c + Offset(math.cos(g), math.sin(g)) * r;
          i == 0 ? burst.moveTo(p.dx, p.dy) : burst.lineTo(p.dx, p.dy);
        }
        cv.drawPath(burst, _fill(c1, 0.20));
        cv.drawPath(burst, _line(c1, 0.70, 3));
        break;
      default:
        for (var k = 0; k < 4; k++) {
          final f = (t * 0.4 + k / 4) % 1.0;
          cv.drawCircle(c, 110 + f * 220, _line(c1, 0.4 * (1 - f)));
        }
    }
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) =>
      old.a.id != a.id || old.still != still || old.centerY != centerY;
}
