import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/agents.dart';
import '../state/chat_state.dart';
import '../state/theme_state.dart';
import '../theme.dart';

class GlassConfig {
  static double sigma = 26;
}

class _AuroraScope extends InheritedWidget {
  const _AuroraScope({required super.child});
  @override
  bool updateShouldNotify(covariant InheritedWidget oldWidget) => false;
}

class _AuroraDriver extends ChangeNotifier {
  double sec = 0;
  int style = 0;
  AgentSkin skin = kAgents.first.skin;
  void tick() => notifyListeners();
}

class _AuroraPainter extends CustomPainter {
  final _AuroraDriver d;
  _AuroraPainter(this.d) : super(repaint: d);

  @override
  void paint(Canvas cv, Size size) {
    final rect = Offset.zero & size;
    final bgc = d.style == 1 ? Colors.black : d.skin.bg;
    cv.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bgc, Color.lerp(bgc, Colors.black, 0.35)!],
        ).createShader(rect),
    );
    if (d.style == 2) return;

    final op = d.style == 1 ? 0.30 : 0.40;
    void blob(int i, Offset base, double r, double period, double phase) {
      final a = d.sec * 2 * math.pi / period + phase;
      final c = Offset(
          base.dx + math.cos(a) * 60, base.dy + math.sin(a * 0.8) * 50);
      final rr = r * (1 + 0.08 * math.sin(a * 1.3));
      final col = d.skin.blobs[i];
      cv.drawCircle(
        c,
        rr,
        Paint()
          ..shader = RadialGradient(
            colors: [
              col.withOpacity(op),
              col.withOpacity(op * 0.35),
              col.withOpacity(0),
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(Rect.fromCircle(center: c, radius: rr)),
      );
    }

    final w = size.width, h = size.height;
    blob(0, Offset(w * 0.15, h * 0.18), 205, 18, 0);
    blob(1, Offset(w * 0.88, h * 0.50), 190, 22, 2);
    blob(2, Offset(w * 0.30, h * 0.92), 210, 26, 4);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => true;
}

class AuroraBackground extends StatelessWidget {
  final Color c1, c2;
  final Widget child;
  const AuroraBackground(
      {super.key, required this.c1, required this.c2, required this.child});

  @override
  Widget build(BuildContext context) {
    final nested = context.getInheritedWidgetOfExactType<_AuroraScope>() != null;
    if (nested) return child;
    return _AuroraLayer(child: child);
  }
}

class _AuroraLayer extends StatefulWidget {
  final Widget child;
  const _AuroraLayer({required this.child});
  @override
  State<_AuroraLayer> createState() => _AuroraLayerState();
}

class _AuroraLayerState extends State<_AuroraLayer>
    with SingleTickerProviderStateMixin {
  final _d = _AuroraDriver();
  late final Ticker _tk;
  double _last = 0;
  AgentSkin? _target;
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
    _d.sec = s;
    final t = _target;
    if (t != null) {
      _d.skin = AgentSkin.lerp(_d.skin, t, math.min(1.0, dt * 6));
    }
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
    final skin = context.select<ChatState, AgentSkin>((c) => c.agent.skin);
    final style = context.select<ThemeState, int>((t) => t.style);
    final reduce = MediaQuery.of(context).disableAnimations;

    _target = skin;
    _d.style = style;
    if (_first || reduce) {
      _d.skin = skin;
      _first = false;
    }
    _tk.muted = reduce;

    return _AuroraScope(
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _AuroraPainter(_d)),
            ),
          ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}

class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double minSize;
  const Pressable(
      {super.key, required this.child, this.onTap, this.minSize = 0});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minWidth: widget.minSize, minHeight: widget.minSize),
          child: widget.child,
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? border;
  final Gradient? gradient;
  final VoidCallback? onTap;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = AppRadius.cardSm,
    this.border,
    this.gradient,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    final bc = border != null
        ? border!.withOpacity(0.38)
        : Colors.white.withOpacity(0.14);

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 36,
              offset: const Offset(0, 16)),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
              sigmaX: GlassConfig.sigma, sigmaY: GlassConfig.sigma),
          child: Stack(
            children: [
              Container(
                padding: padding,
                decoration: BoxDecoration(
                  gradient: gradient ??
                      LinearGradient(
                        begin: const Alignment(-0.6, -1),
                        end: const Alignment(0.6, 1),
                        colors: [
                          Colors.white.withOpacity(0.11),
                          Colors.white.withOpacity(0.04),
                        ],
                      ),
                  borderRadius: br,
                  border: Border.all(color: bc, width: 1),
                ),
                child: child,
              ),
              Positioned(
                top: 0,
                left: radius * 0.6,
                right: radius * 0.6,
                height: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.white.withOpacity(0),
                      Colors.white.withOpacity(0.22),
                      Colors.white.withOpacity(0),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return onTap == null ? card : Pressable(onTap: onTap, child: card);
  }
}

class GlassPill extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? border;
  const GlassPill({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(AppRadius.pill);
    final pill = ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: padding,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: br,
            color: Colors.white.withOpacity(0.08),
            border: Border.all(
                color: (border ?? Colors.white).withOpacity(0.18)),
          ),
          child: child,
        ),
      ),
    );
    return onTap == null
        ? pill
        : Pressable(onTap: onTap, minSize: 44, child: pill);
  }
}

class AgentChip extends StatelessWidget {
  final String text;
  final bool active;
  final AgentSkin skin;
  final VoidCallback? onTap;
  final bool locked;
  const AgentChip({
    super.key,
    required this.text,
    required this.active,
    required this.skin,
    this.onTap,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(AppRadius.pill);
    final txt = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (locked) ...[
          Icon(Icons.lock_outline_rounded,
              size: 14,
              color: active ? AppColors.onAcc : AppColors.textSecondary),
          const SizedBox(width: 5),
        ],
        Text(
          text,
          style: inter(
              size: 13,
              weight: FontWeight.w600,
              color: active ? AppColors.onAcc : AppColors.textSecondary),
        ),
      ],
    );

    final chip = active
        ? Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: br,
              gradient: LinearGradient(colors: [skin.acc, skin.acc2]),
              boxShadow: [
                BoxShadow(
                    color: skin.glow.withOpacity(0.45),
                    blurRadius: 20,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: txt,
          )
        : GlassPill(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: txt,
          );

    return onTap == null
        ? chip
        : Pressable(onTap: onTap, minSize: 44, child: chip);
  }
}

class GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final List<Color> colors;
  const GradientText(this.text,
      {super.key, required this.style, required this.colors});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => LinearGradient(colors: colors).createShader(r),
      child: Text(text, style: style.copyWith(color: Colors.white)),
    );
  }
}

class GoldText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const GoldText(this.text, {super.key, required this.style});

  @override
  Widget build(BuildContext context) => GradientText(text,
      style: style,
      colors: const [Color(0xFFFFE3A3), Color(0xFFFFC24A), Color(0xFFFF8A3D)]);
}

class ProBadge extends StatefulWidget {
  const ProBadge({super.key});
  @override
  State<ProBadge> createState() => _ProBadgeState();
}

class _ProBadgeState extends State<ProBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 4))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = reduce ? -1.0 : (_c.value * 1.6 - 0.3);
        final a = (t - 0.18).clamp(0.0, 1.0);
        final b = t.clamp(0.0, 1.0);
        final c = (t + 0.18).clamp(0.0, 1.0);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: const [
                Color(0xFFFFC24A),
                Color(0xFFFFF1C4),
                Color(0xFFFF8A3D),
              ],
              stops: [a, b, c],
            ),
          ),
          child: Text('PRO',
              style: sora(
                  size: 9,
                  weight: FontWeight.w800,
                  color: AppColors.onAcc,
                  spacing: 1)),
        );
      },
    );
  }
}

class SoonBadge extends StatelessWidget {
  const SoonBadge({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
      ),
      child: Text('SOON', style: label(size: 8.5, em: 0.2)),
    );
  }
}
