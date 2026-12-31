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
    final size =
        math.min(240.0, math.min(screen.width * 0.6, screen.height * 0.3));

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
              CustomPaint(painter: _ScenePainter(_t, a, still)),
              SafeArea(
                child: ValueListenableBuilder<double>(
                  valueListenable: _t,
                  builder: (_, value, __) {
                    final t = still ? 9.0 : value;
                    final pop = _in(t, 0.1, 0.9);
                    final name = _in(t, 0.5, 1.3);
                    final shown = (math.max(0.0, t - 0.8) * 32).floor();
                    final chars = widget.line.characters;
                    return Column(
                      children: [
                        const Spacer(flex: 2),
                        SizedBox(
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
                        const SizedBox(height: 18),
                        Opacity(
                          opacity: name,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Text(
                                a.name.toUpperCase(),
                                style: sora(
                                  size: 40,
                                  weight: FontWeight.w800,
                                  color: a.c1,
                                  spacing: 2 + 12 * (1 - name),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: _in(t, 0.9, 1.6),
                          child: Text(a.tagline,
                              textAlign: TextAlign.center,
                              style: inter(
                                  size: 13.5, color: AppColors.textSecondary)),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: SizedBox(
                            height: 120,
                            child: Text(
                              chars.take(shown).toString(),
                              textAlign: TextAlign.center,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: sora(
                                  size: 18,
                                  weight: FontWeight.w500,
                                  height: 1.45),
                            ),
                          ),
                        ),
                        Text('Aage badhne ke liye chhuein',
                            style: inter(
                                size: 11.5, color: AppColors.textSecondary)),
                        const SizedBox(height: 24),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Har agent ke peeche uska apna chalta hua scene.
// Sirf halke dots: orb ke upar koi badi shape nahi
class _ScenePainter extends CustomPainter {
  final ValueNotifier<double> time;
  final Agent a;
  final bool still;

  _ScenePainter(this.time, this.a, this.still) : super(repaint: time);

  @override
  void paint(Canvas cv, Size s) {
    final t = still ? 0.0 : time.value;
    final dot = Paint();
    for (var y = 20.0; y < s.height; y += 34) {
      for (var x = 17.0; x < s.width; x += 34) {
        final wave = 0.5 + 0.5 * math.sin(t * 1.6 + (x + y) / 90);
        dot.color = a.c1.withOpacity(0.07 + 0.12 * wave);
        cv.drawCircle(Offset(x, y), 1.5 + 2 * wave, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) =>
      old.a.id != a.id || old.still != still;
}
