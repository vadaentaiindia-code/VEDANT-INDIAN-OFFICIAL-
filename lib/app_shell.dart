import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/chat_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/tools_screen.dart';
import 'state/assistant_state.dart';
import 'state/chat_state.dart';
import 'state/nav_state.dart';
import 'widgets/agent_intro.dart';
import 'widgets/aurora_nav_bar.dart';
import 'widgets/glass.dart';
import 'widgets/listening_overlay.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    navTab.addListener(_onTab);
  }

  void _onTab() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    navTab.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatState>();
    final av = context.watch<AssistantState>();
    final mq = MediaQuery.of(context);
    final kb = mq.viewInsets.bottom > 0;
    final i = navTab.value;
    final a = chat.agent;

    const pages = <Widget>[
      HomeScreen(),
      ChatScreen(),
      ToolsScreen(),
      HistoryScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AuroraBackground(
        c1: a.c1,
        c2: a.c2,
        child: Stack(
          children: [
            MediaQuery(
              data: mq.copyWith(
                padding: mq.padding.copyWith(
                    bottom: mq.padding.bottom + (kb ? 0 : 112)),
              ),
              child: IndexedStack(
                index: i,
                children: List.generate(
                  pages.length,
                  (n) => TickerMode(enabled: n == i, child: pages[n]),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 24 + mq.padding.bottom,
              child: IgnorePointer(
                ignoring: kb,
                child: AnimatedOpacity(
                  opacity: kb ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: AuroraNavBar(
                    index: i,
                    skin: a.skin,
                    micActive: av.orb != OrbState.idle,
                    onTap: (n) => navTab.value = n,
                    onMic: av.toggleMic,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: av.orb != OrbState.idle
                    ? const ListeningOverlay(key: ValueKey('overlay'))
                    : const SizedBox.shrink(key: ValueKey('none')),
              ),
            ),
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: av.intro != null
                    ? AgentIntro(
                        key: ValueKey('intro-${av.intro!.id}'),
                        agent: av.intro!,
                        line: av.introLine,
                        onSkip: av.skipIntro,
                      )
                    : const SizedBox.shrink(key: ValueKey('no-intro')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
