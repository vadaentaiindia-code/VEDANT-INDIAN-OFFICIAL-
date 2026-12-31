import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../state/assistant_state.dart';
import '../state/chat_state.dart';
import '../state/nav_state.dart';
import '../theme.dart';
import 'glass.dart';
import 'orb.dart';

class ListeningOverlay extends StatefulWidget {
  const ListeningOverlay({super.key});
  @override
  State<ListeningOverlay> createState() => _ListeningOverlayState();
}

class _ListeningOverlayState extends State<ListeningOverlay>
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

  Widget _circle(double s, IconData icon, VoidCallback onTap) => Pressable(
        minSize: s,
        onTap: onTap,
        child: Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.08),
            border: Border.all(color: Colors.white.withOpacity(0.18)),
          ),
          child: Icon(icon, size: s * 0.42),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final av = context.watch<AssistantState>();
    final a = context.watch<ChatState>().agent;
    final s = av.orb;

    final pill = s == OrbState.listening
        ? 'SUN RAHA HU'
        : s == OrbState.thinking
            ? 'SOCH RAHA HU'
            : 'BOL RAHA HU';
    final head = s == OrbState.listening
        ? 'AAP BOL RAHE HO'
        : s == OrbState.thinking
            ? 'AAPKA SAWAAL'
            : 'JAWAB';
    final txt = av.transcript.isEmpty ? '...' : av.transcript;

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 1.15,
          colors: [a.skin.deep, a.skin.bg],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  _circle(44, Icons.arrow_back_rounded, av.stop),
                  const Spacer(),
                  GlassPill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ValueListenableBuilder<double>(
                          valueListenable: _t,
                          builder: (_, t, __) => Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFF4A5A)
                                  .withOpacity((t % 1.0) < 0.5 ? 1 : 0.25),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(pill, style: label(size: 10, em: 0.3)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: GlassCard(
                radius: AppRadius.card,
                border: a.c1,
                padding: const EdgeInsets.all(18),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(head, style: label(size: 10, color: a.c1, em: 0.3)),
                      const SizedBox(height: 8),
                      // lambi baat kate nahi: box ke andar upar-neeche khiskao
                      ConstrainedBox(
                        constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.of(context).size.height * 0.28),
                        child: SingleChildScrollView(
                          key: ValueKey(s),
                          // sunte waqt naye shabd dikhte rahen
                          reverse: s == OrbState.listening,
                          child: ValueListenableBuilder<double>(
                        valueListenable: _t,
                        builder: (_, t, __) => Text.rich(
                          TextSpan(
                            text: txt,
                            style: sora(
                                size: 21,
                                weight: FontWeight.w500,
                                height: 1.3),
                            children: [
                              if (s == OrbState.listening)
                                TextSpan(
                                  text: ' |',
                                  style: TextStyle(
                                    color: a.c1.withOpacity(
                                        (t % 1.0) < 0.5 ? 1 : 0),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (_, c) {
                  final size =
                      math.min(300.0, math.min(c.maxHeight, c.maxWidth - 40));
                  return Center(child: Orb(state: s, agent: a, size: size));
                },
              ),
            ),
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _Wave(_t, s, a.c1, a.c2),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _circle(56, Icons.close_rounded, av.stop),
                const SizedBox(width: 28),
                Pressable(
                  minSize: 84,
                  onTap: av.stop,
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [a.c1, a.c2],
                      ),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.25), width: 6),
                      boxShadow: [
                        BoxShadow(
                            color: a.skin.glow.withOpacity(0.55),
                            blurRadius: 32),
                      ],
                    ),
                    child: const Icon(Icons.stop_rounded,
                        color: AppColors.onAcc, size: 38),
                  ),
                ),
                const SizedBox(width: 28),
                _circle(56, Icons.keyboard_alt_outlined, () {
                  av.stop();
                  navTab.value = 1;
                }),
              ],
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}

class _Wave extends CustomPainter {
  final ValueNotifier<double> t;
  final OrbState s;
  final Color c1, c2;
  _Wave(this.t, this.s, this.c1, this.c2) : super(repaint: t);

  @override
  void paint(Canvas cv, Size size) {
    const n = 36;
    final amp = s == OrbState.listening
        ? 1.0
        : s == OrbState.speaking
            ? 0.7
            : 0.12;
    final gap = size.width / n;
    for (var i = 0; i < n; i++) {
      final v = (math.sin(t.value * 6 + i * 0.55) * 0.5 + 0.5) *
          (0.55 + 0.45 * math.sin(t.value * 2.3 + i * 1.1));
      final h = size.height * (0.12 + 0.88 * amp * v.abs());
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(gap * i + gap / 2, size.height / 2),
            width: gap * 0.5,
            height: h),
        Radius.circular(gap * 0.25),
      );
      cv.drawRRect(
          r, Paint()..color = Color.lerp(c1, c2, i / n)!.withOpacity(0.9));
    }
  }

  @override
  bool shouldRepaint(covariant _Wave old) => old.s != s;
}
