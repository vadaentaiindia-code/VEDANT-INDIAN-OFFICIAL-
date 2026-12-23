import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/chat_state.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/premium_sheet.dart';
import 'builder_screen.dart';
import 'history_screen.dart';
import 'media_control_screen.dart';
import 'messages_screen.dart';
import 'open_apps_screen.dart';
import 'phone_control_screen.dart';
import 'vision_screen.dart';

class _T {
  final String id, title, sub;
  final IconData icon;
  final Color c1, c2;
  final bool pro, soon;
  const _T(this.id, this.title, this.sub, this.icon, this.c1, this.c2,
      {this.pro = false, this.soon = false});
}

const _app = _T('app', 'App Builder', 'Idea se poora Flutter app code',
    Icons.code_rounded, Color(0xFFFFC24A), Color(0xFFFF8A3D),
    pro: true);
const _web = _T('web', 'Website Builder', 'Website banao, live preview dekho',
    Icons.language_rounded, Color(0xFF8B7CFF), Color(0xFF3D6BFF),
    pro: true);
const _vision = _T('vision', 'Camera Vision', 'Photo dikha ke pucho',
    Icons.center_focus_strong_rounded, Color(0xFF45E6A8), Color(0xFFE8C65A),
    pro: true);
const _phone = _T('phone', 'Phone Control', 'Torch, volume, brightness',
    Icons.smartphone_rounded, Color(0xFF6FE7FF), Color(0xFF2B8CFF));
const _media = _T('media', 'Media Control', 'Play, pause, next',
    Icons.graphic_eq_rounded, Color(0xFFFF6FB5), Color(0xFFFF3D9A));
const _msgs = _T('messages', 'Messages', 'SMS, WhatsApp, Instagram',
    Icons.chat_bubble_outline_rounded, Color(0xFF25D366), Color(0xFF128C7E));
const _memory = _T('memory', 'Smart Memory', 'Yaadein dekho aur mitao',
    Icons.psychology_alt_outlined, Color(0xFFFFC24A), Color(0xFFE8B4A0));
const _apps = _T('apps', 'Open Apps', 'App turant kholo',
    Icons.apps_rounded, Color(0xFF9DB7FF), Color(0xFF6B7BFF));

class ToolPainter extends CustomPainter {
  final String kind;
  final double t;
  final Color color;
  ToolPainter(this.kind, this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      size.width * 0.3 + 2 * math.sin(t * 2 * math.pi),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color,
    );
    canvas.drawCircle(c, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(ToolPainter old) => true;
}

class _CodeLines extends StatelessWidget {
  final Color color;
  const _CodeLines(this.color);

  @override
  Widget build(BuildContext context) {
    const w = [96.0, 62.0, 118.0, 74.0, 52.0];
    const ind = [0.0, 14.0, 14.0, 28.0, 0.0];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(5, (i) {
        return Padding(
          padding: EdgeInsets.only(left: ind[i], bottom: 7),
          child: Container(
            width: w[i],
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: (i.isEven ? color : Colors.white)
                  .withOpacity(i.isEven ? 0.75 : 0.35),
            ),
          ),
        );
      }),
    );
  }
}

class _Tile extends StatelessWidget {
  final _T t;
  final bool big, featured;
  final VoidCallback onTap;
  const _Tile(
      {required this.t,
      required this.onTap,
      this.big = false,
      this.featured = false});

  Widget _icon(double s) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: t.c1.withOpacity(0.18),
          border: Border.all(color: t.c1.withOpacity(0.35)),
        ),
        child: Icon(t.icon, color: t.c1, size: s * 0.5),
      );

  Widget _badge() {
    if (t.pro) return const ProBadge();
    if (t.soon) return const SoonBadge();
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: AppRadius.card,
      padding: EdgeInsets.all(big ? 18 : 12),
      border: t.c1,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          t.c1.withOpacity(featured ? 0.42 : 0.20),
          t.c2.withOpacity(featured ? 0.16 : 0.05),
        ],
      ),
      onTap: onTap,
      child: big
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [_icon(46), const Spacer(), _badge()]),
                if (featured)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _CodeLines(t.c1),
                    ),
                  )
                else
                  const Spacer(),
                Text(t.title,
                    style: sora(size: 19, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(t.sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: inter(size: 12.5, color: AppColors.textSecondary)),
              ],
            )
          : Row(
              children: [
                _icon(38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: sora(size: 13.5, weight: FontWeight.w600)),
                      if (t.pro || t.soon) ...[
                        const SizedBox(height: 4),
                        _badge(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  void _open(BuildContext context, _T t, bool premium) {
    if (t.pro && !premium) {
      showUpgradeSheet(context);
      return;
    }
    if (t.soon) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Jaldi aa raha hai')));
      return;
    }
    Widget page;
    switch (t.id) {
      case 'vision':
        page = const VisionScreen();
        break;
      case 'app':
        page = const BuilderScreen(isWeb: false);
        break;
      case 'web':
        page = const BuilderScreen(isWeb: true);
        break;
      case 'phone':
        page = const PhoneControlScreen();
        break;
      case 'media':
        page = const MediaControlScreen();
        break;
      case 'messages':
        page = const MessagesScreen();
        break;
      case 'memory':
        page = const MemoryScreen();
        break;
      default:
        page = const OpenAppsScreen();
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<ChatState>().premium;
    const u = 84.0, g = 12.0;

    Widget tile(_T t, {bool big = false, bool featured = false}) => _Tile(
          t: t,
          big: big,
          featured: featured,
          onTap: () => _open(context, t, premium),
        );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text('Tools', style: sora(size: 32, weight: FontWeight.w700)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 18),
            child: Text('Tumhare AI ke superpowers',
                style: inter(size: 13, color: AppColors.textSecondary)),
          ),
          SizedBox(
              height: u * 2 + g, child: tile(_app, big: true, featured: true)),
          const SizedBox(height: g),
          SizedBox(
            height: u * 2 + g,
            child: Row(
              children: [
                Expanded(child: tile(_web, big: true)),
                const SizedBox(width: g),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(child: tile(_vision)),
                      const SizedBox(height: g),
                      Expanded(child: tile(_phone)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: g),
          SizedBox(
            height: u,
            child: Row(children: [
              Expanded(child: tile(_media)),
              const SizedBox(width: g),
              Expanded(child: tile(_msgs)),
            ]),
          ),
          const SizedBox(height: g),
          SizedBox(
            height: u,
            child: Row(children: [
              Expanded(child: tile(_memory)),
              const SizedBox(width: g),
              Expanded(child: tile(_apps)),
            ]),
          ),
        ],
      ),
    );
  }
}
