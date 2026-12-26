import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/quick_commands.dart';
import '../state/chat_state.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class _Item {
  final String label;
  final IconData icon;
  final Future<void> Function() run;
  const _Item(this.label, this.icon, this.run);
}

final _items = <_Item>[
  _Item('Play', Icons.play_arrow_rounded,
      () => QuickCommands.resume().run()),
  _Item('Pause', Icons.pause_rounded, () => QuickCommands.media('pause')),
  _Item('Agla gaana', Icons.skip_next_rounded,
      () => QuickCommands.media('next')),
  _Item('Pichla gaana', Icons.skip_previous_rounded,
      () => QuickCommands.media('previous')),
];

class MediaControlScreen extends StatelessWidget {
  const MediaControlScreen({super.key});

  Future<void> _go(BuildContext context, _Item it) async {
    final msg = ScaffoldMessenger.of(context);
    try {
      await it.run();
    } catch (_) {
      msg.showSnackBar(const SnackBar(content: Text('Ye command nahi chali')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<ChatState>().agent;
    final w = (MediaQuery.of(context).size.width - 32 - 12) / 2;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('MEDIA CONTROL')),
      body: AuroraBackground(
        c1: a.c1,
        c2: a.c2,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 64, 16, 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 14),
                child: Text(
                  'Dabao, ya bolo: "gaana chalao", "kesariya gaana chalao", '
                  '"gaana roko", "agla gaana".',
                  style: inter(size: 13, color: AppColors.textSecondary),
                ),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _items
                    .map((it) => SizedBox(
                          width: w,
                          height: 70,
                          child: GlassCard(
                            radius: 20,
                            border: a.c1,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            onTap: () => _go(context, it),
                            child: Row(
                              children: [
                                Icon(it.icon, color: a.c1, size: 24),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(it.label,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: sora(
                                          size: 13,
                                          weight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
