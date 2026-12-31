import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/agents.dart';
import '../state/assistant_state.dart';

class _D extends ChangeNotifier {
  double sec = 0, halo = 0, swirl = 0, mL = 0, mT = 0, mS = 0;
  AgentSkin skin = kAgents.first.skin;
  String kind = 'vedant';
  bool lite = false;
  void tick() => notifyListeners();
}

class Orb extends StatefulWidget {
  final OrbState state;
  final Agent agent;
  final double size;
  const Orb(
      {super.key,
      required this.state,
      required this.agent,
      this.size = 320});

  @override
  State<Orb> createState() => _OrbWidgetState();
}

class _OrbWidgetState extends State<Orb> with SingleTickerProviderStateMixin {
  final _d = _D();
  late final Ticker _tk;
  double _last = 0;
  bool _first = true;

  @override
  void initState() {
    super.initState();
    _tk = createTicker(_onTick)..start();
  }

  void _onTick(Duration el) {
    final s = el.inMicroseconds / 1e6;
    final dt = math.min(0.1, s - _last);
    _last = s;
    final st = widget.state;
    final k = math.min(1.0, dt / 0.3);
    _d.mL += ((st == OrbState.listening ? 1.0 : 0.0) - _d.mL) * k;
    _d.mT += ((st == OrbState.thinking ? 1.0 : 0.0) - _d.mT) * k;
    _d.mS += ((st == OrbState.speaking ? 1.0 : 0.0) - _d.mS) * k;
    final target = widget.agent.skin;
    _d.kind = target.kind;
    _d.skin = AgentSkin.lerp(_d.skin, target, math.min(1.0, dt * 6));
    _d.lite = widget.size < 120;
    _d.sec = s;
    _d.halo += dt * (1 + 2.0 * _d.mT + 0.2 * _d.mL + 0.6 * _d.mS);
    _d.swirl += dt * 2 * math.pi / (16 - 10 * _d.mL);
    _d.tick();
  }

  @override
  void dispose() {
    _tk.dispose();
    _d.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    _tk.muted = reduce;
    if (_first || reduce) {
      _d.skin = widget.agent.skin;
      _d.kind = widget.agent.skin.kind;
      _d.mL = widget.state == OrbState.listening ? 1 : 0;
      _d.mT = widget.state == OrbState.thinking ? 1 : 0;
      _d.mS = widget.state == OrbState.speaking ? 1 : 0;
      _d.lite = widget.size < 120;
      _first = false;
    }
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _OrbPainter(_d),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  final _D d;
  _OrbPainter(this.d) : super(repaint: d);

  Paint _stroke(Color c, double w, {StrokeCap cap = StrokeCap.butt}) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = cap
    ..color = c;

  void _dash(Canvas c, double r, List<double> pat, double rot, Paint p) {
    final circ = 2 * math.pi * r;
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    var pos = 0.0;
    var i = 0;
    while (pos < circ) {
      final len = pat[i % pat.length];
      if (i.isEven) {
        c.drawArc(rect, rot + pos / r, math.min(len, circ - pos) / r, false, p);
      }
      pos += len;
      i++;
    }
  }

  void _hex(Canvas c, double r, double rot, Paint p) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = rot + i * math.pi / 3;
      final pt = Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    c.drawPath(path, p);
  }

  void _petals(Canvas c, double rot, int n, double dist, double rx, double ry,
      Color a, Color b, double op) {
    final rect =
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [a.withOpacity(op), b.withOpacity(0.05)],
      ).createShader(rect);
    for (var i = 0; i < n; i++) {
      c.save();
      c.rotate(rot + i * 2 * math.pi / n);
      c.translate(0, -dist);
      c.drawOval(rect, p);
      c.restore();
    }
  }

  void _halo(Canvas cv, AgentSkin sk) {
    final h = d.halo;
    switch (d.kind) {
      case 'jarvis':
        _dash(cv, 100, [120, 40, 20, 40], h * 0.5,
            _stroke(sk.acc.withOpacity(0.85), 2.5));
        cv.drawCircle(
            Offset.zero, 118, _stroke(sk.acc2.withOpacity(0.5), 0.8));
        _dash(cv, 140, [10, 8], -h * 0.35,
            _stroke(sk.acc2.withOpacity(0.7), 5));
        break;
      case 'friday':
        _dash(cv, 116, [2.2, 7.2], h * 0.3,
            _stroke(sk.acc.withOpacity(0.85), 14));
        _dash(cv, 140, [3, 6], -h * 0.4, _stroke(sk.acc2.withOpacity(0.7), 1));
        final r = Rect.fromCircle(center: Offset.zero, radius: 128);
        cv.drawArc(
          r,
          h * 0.9,
          math.pi / 2,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..shader = SweepGradient(
              startAngle: 0,
              endAngle: math.pi / 2,
              colors: [sk.acc2.withOpacity(0), sk.acc2],
              transform: GradientRotation(h * 0.9),
            ).createShader(r),
        );
        break;
      case 'vision':
        _hex(cv, 140, h * 0.25, _stroke(sk.acc.withOpacity(0.75), 1.2));
        _hex(cv, 118, -h * 0.3, _stroke(sk.acc2.withOpacity(0.65), 1.2));
        _hex(cv, 100, 0.2, _stroke(Colors.white.withOpacity(0.25), 1));
        break;
      case 'ultron':
        _dash(cv, 138, [2.2, 16], h * 0.2,
            _stroke(sk.acc.withOpacity(0.85), 22));
        _dash(cv, 148, [6, 6], -h * 0.3,
            _stroke(const Color(0xFF8F9BA8).withOpacity(0.6), 1.2));
        break;
      case 'karen':
        _dash(cv, 140, [0.1, 6], h * 0.2,
            _stroke(sk.acc.withOpacity(0.8), 2, cap: StrokeCap.round));
        cv.drawArc(Rect.fromCircle(center: Offset.zero, radius: 120), h * 0.8,
            150 / 120, false, _stroke(sk.acc, 3, cap: StrokeCap.round));
        _dash(cv, 104, [0.1, 6], -h * 0.3,
            _stroke(sk.acc2.withOpacity(0.8), 2, cap: StrokeCap.round));
        break;
      case 'guru':
        // gyan ki phailti lehrein
        for (var i = 0; i < 4; i++) {
          final p = (d.sec * 0.3 + i / 4) % 1.0;
          cv.drawCircle(Offset.zero, 92 + p * 62,
              _stroke(sk.acc.withOpacity((1 - p) * 0.85), 3));
        }
        break;
      case 'arya':
        // gol ghere me badhte-ghatte chart bar
        for (var i = 0; i < 40; i++) {
          final a = i * math.pi / 20;
          final len = 10 + 26 * (0.5 + 0.5 * math.sin(d.sec * 3 + i * 0.9));
          final dir = Offset(math.cos(a), math.sin(a));
          cv.drawLine(dir * 104, dir * (104 + len),
              _stroke((i.isEven ? sk.acc : sk.acc2).withOpacity(0.85), 4));
        }
        break;
      case 'deadpool':
        // ulti disha me ghoomte nukeele ghere
        for (var n = 0; n < 2; n++) {
          final path = Path();
          for (var i = 0; i < 24; i++) {
            final a = i * math.pi / 12 + h * (n == 0 ? 1.4 : -1.0);
            final r = i.isEven ? 134.0 + n * 14 : 106.0 + n * 8;
            final x = math.cos(a) * r, y = math.sin(a) * r;
            i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
          }
          path.close();
          cv.drawPath(path,
              _stroke((n == 0 ? sk.acc : sk.acc2).withOpacity(0.8), 3.0 - n));
        }
        break;
      case 'doom':
        // lohe jaise do ashtkon aur beech me hari lakeerein
        for (final ring in [
          [142.0, h * 0.18, 3.0],
          [112.0, -h * 0.25, 1.2],
        ]) {
          final path = Path();
          for (var i = 0; i < 8; i++) {
            final a = ring[1] + i * math.pi / 4;
            final x = math.cos(a) * ring[0], y = math.sin(a) * ring[0];
            i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
          }
          path.close();
          cv.drawPath(path, _stroke(sk.acc2.withOpacity(0.75), ring[2]));
        }
        _dash(cv, 126, [26, 14], h * 0.35, _stroke(sk.acc.withOpacity(0.9), 6));
        break;
      case 'venom':
        // behti hui lehrdaar lakeerein
        for (var n = 0; n < 3; n++) {
          final path = Path();
          for (var i = 0; i <= 120; i++) {
            final a = i * math.pi / 60;
            final r = 112.0 +
                n * 14 +
                9 * math.sin(a * (5 + n) + h * (n.isEven ? 2 : -2));
            final x = math.cos(a) * r, y = math.sin(a) * r;
            i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
          }
          path.close();
          cv.drawPath(path,
              _stroke((n == 1 ? sk.acc2 : sk.acc).withOpacity(0.7), 3.0 - n));
        }
        break;
      default:
        _petals(cv, h * 0.2, 8, 100, 19, 56, sk.acc, sk.acc2, 0.7);
        _petals(cv, -h * 0.3 + math.pi / 8, 8, 125, 10, 28, sk.acc2, sk.acc,
            0.6);
    }
  }

  void _sphere(Canvas cv, AgentSkin sk) {
    final sec = d.sec;
    final sr = 85.0 *
        (1 +
            0.03 *
                d.mS *
                (1 + math.sin(sec * 9) * 0.6 + math.sin(sec * 5.3) * 0.4));
    final rect = Rect.fromCircle(center: Offset.zero, radius: sr);
    cv.save();
    cv.clipPath(Path()..addOval(rect));

    cv.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.3),
            radius: 0.95,
            colors: [sk.deep, const Color(0xFF05030A)],
          ).createShader(rect));

    final sc = 1 - 0.5 * d.mT;
    void blob(Color c, double dia, double per, double ph, double ax, double ay,
        double op) {
      final a = sec * 2 * math.pi / per + ph;
      final ctr = Offset(math.cos(a) * ax * sc, math.sin(a * 1.3) * ay * sc);
      final r = dia / 2 * 1.35 * (1 - 0.25 * d.mT);
      cv.drawCircle(
        ctr,
        r,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
                  colors: [c.withOpacity(op), c.withOpacity(0)])
              .createShader(Rect.fromCircle(center: ctr, radius: r)),
      );
    }

    blob(sk.acc, 110, 9, 0, 30, 26, 0.85);
    blob(sk.acc2, 100, 11, 2, 32, 24, 0.8);
    blob(Colors.white, 70, 7, 4, 24, 30, 0.55);

    cv.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withOpacity(0),
              Colors.white.withOpacity(0.12),
              Colors.white.withOpacity(0.5),
            ],
            stops: const [0.6, 0.88, 1.0],
          ).createShader(rect));

    final rc = Offset(0, sr * 0.9);
    cv.drawCircle(
      rc,
      sr * 0.7,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = RadialGradient(colors: [
          sk.acc2.withOpacity(0.4),
          sk.acc2.withOpacity(0),
        ]).createShader(Rect.fromCircle(center: rc, radius: sr * 0.7)),
    );

    cv.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.softLight
          ..shader = SweepGradient(
            colors: const [
              Color(0x00FFFFFF),
              Color(0x59FFFFFF),
              Color(0x00FFFFFF),
              Color(0x33FFFFFF),
              Color(0x00FFFFFF),
            ],
            transform: GradientRotation(d.swirl),
          ).createShader(rect));

    cv.save();
    cv.translate(-sr * 0.28, -sr * 0.48);
    cv.rotate(-24 * math.pi / 180);
    final sp = Rect.fromCenter(
        center: Offset.zero, width: sr * 2 * 0.46, height: sr * 2 * 0.26);
    cv.drawOval(
        sp,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withOpacity(0.85),
              Colors.white.withOpacity(0)
            ],
          ).createShader(sp));
    cv.restore();

    final rf = Rect.fromCenter(
        center: Offset(sr * 0.3, sr * 0.66),
        width: sr * 2 * 0.30,
        height: sr * 2 * 0.12);
    cv.drawOval(
        rf,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.white.withOpacity(0.25),
              Colors.white.withOpacity(0)
            ],
          ).createShader(rf));

    if (d.kind == 'karen') {
      final y = -sr + ((sec % 3.5) / 3.5) * sr * 2;
      final sl = Rect.fromLTWH(-sr, y - 2, sr * 2, 4);
      cv.drawRect(
          sl,
          Paint()
            ..shader = LinearGradient(colors: [
              sk.acc.withOpacity(0),
              sk.acc,
              sk.acc.withOpacity(0),
            ]).createShader(sl));
    }
    cv.restore();
    cv.drawCircle(
        Offset.zero, sr, _stroke(Colors.white.withOpacity(0.18), 1));
  }

  @override
  void paint(Canvas cv, Size size) {
    final sk = d.skin;
    final sec = d.sec;
    final lite = d.lite;
    final k = size.shortestSide / 320;

    cv.save();
    cv.translate(size.width / 2, size.height / 2);
    cv.scale(k * (1 + 0.0175 * (1 - math.cos(sec * 2 * math.pi / 6))));

    final ga = 0.55 + 0.30 * d.mS + 0.15 * d.mL;

    if (!lite) {
      final fr = Rect.fromCenter(
          center: const Offset(0, 140), width: 200, height: 34);
      cv.drawOval(
          fr,
          Paint()
            ..shader = RadialGradient(colors: [
              sk.glow.withOpacity(0.55 * ga),
              sk.glow.withOpacity(0),
            ]).createShader(fr)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    final gr = Rect.fromCircle(center: Offset.zero, radius: 150);
    cv.drawCircle(
        Offset.zero,
        150,
        Paint()
          ..shader = RadialGradient(
            colors: [
              sk.glow.withOpacity(0.50 * ga),
              sk.glow.withOpacity(0.16 * ga),
              sk.glow.withOpacity(0),
            ],
            stops: const [0.35, 0.65, 1.0],
          ).createShader(gr));

    if (!lite) {
      _halo(cv, sk);
      cv.drawCircle(
          Offset.zero, 154, _stroke(Colors.white.withOpacity(0.12), 1));
    } else {
      cv.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: 118),
          d.halo,
          math.pi * 1.2,
          false,
          _stroke(sk.acc.withOpacity(0.7), 10, cap: StrokeCap.round));
    }

    if (!lite && d.mL > 0.01) {
      for (var i = 0; i < 3; i++) {
        final p = ((sec - i * 0.87) / 2.6) % 1.0;
        cv.drawCircle(
          Offset.zero,
          85 * (0.7 + 0.75 * p),
          _stroke(sk.acc.withOpacity(0.55 * (1 - p) * d.mL), 1.5),
        );
      }
    }

    _sphere(cv, sk);

    if (!lite) {
      const rads = [128.0, 142.0, 118.0];
      const dots = [3.0, 2.4, 2.0];
      for (var i = 0; i < 3; i++) {
        final a = sec * 2 * math.pi / 20 + i * 2.1;
        final p = Offset(math.cos(a) * rads[i], math.sin(a) * rads[i]);
        final gc = i.isEven ? sk.acc : sk.acc2;
        cv.drawCircle(
          p,
          12,
          Paint()
            ..shader = RadialGradient(colors: [
              gc.withOpacity(0.7),
              gc.withOpacity(0),
            ]).createShader(Rect.fromCircle(center: p, radius: 12)),
        );
        cv.drawCircle(p, dots[i], Paint()..color = Colors.white);
      }
    }

    cv.restore();
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) => true;
}
