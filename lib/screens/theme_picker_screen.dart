import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/chat_state.dart';
import '../state/theme_state.dart';
import '../widgets/glass.dart';

class ThemePickerScreen extends StatelessWidget {
  const ThemePickerScreen({super.key});

  static const _desc = [
    'Glow aur rang wala futuristic look',
    'Poora kaala background, kam glow, battery bachat (AMOLED screen)',
    'Saaf, simple, bina glow ke',
  ];

  Widget _preview(int i, Color c1) {
    final List<Color> colors = i == 0
        ? [const Color(0xFF0A1226), c1.withOpacity(0.45)]
        : i == 1
            ? [Colors.black, Colors.black]
            : [const Color(0xFF0B1020), const Color(0xFF0B1020)];
    return Container(
      width: 56,
      height: 80,
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<ChatState>().agent;
    final th = context.watch<ThemeState>();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('THEME')),
      body: AuroraBackground(
        c1: a.c1,
        c2: a.c2,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 28),
            children: List.generate(ThemeState.names.length, (i) {
              final sel = th.style == i;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  radius: 22,
                  border: sel ? a.c1 : null,
                  padding: const EdgeInsets.all(14),
                  gradient: sel
                      ? LinearGradient(
                          colors: [a.c1.withOpacity(0.16), Colors.transparent])
                      : null,
                  onTap: () => th.setStyle(i),
                  child: Row(
                    children: [
                      _preview(i, a.c1),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ThemeState.names[i],
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: sel ? a.c1 : Colors.white)),
                            const SizedBox(height: 4),
                            Text(_desc[i],
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.white54)),
                          ],
                        ),
                      ),
                      if (sel) Icon(Icons.check_circle, color: a.c1),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
