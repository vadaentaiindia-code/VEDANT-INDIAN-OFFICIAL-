import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/agents.dart';
import '../theme.dart';
import 'glass.dart';

class AuroraNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onMic;
  final bool micActive;
  final AgentSkin skin;
  const AuroraNavBar({
    super.key,
    required this.index,
    required this.onTap,
    required this.onMic,
    required this.micActive,
    required this.skin,
  });

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.chat_bubble_outline_rounded, 'Chat'),
    (Icons.grid_view_rounded, 'Tools'),
    (Icons.history_rounded, 'History'),
  ];

  Widget _item(int i) {
    final on = index == i;
    final c = on ? skin.acc : Colors.white.withOpacity(0.70);
    return Expanded(
      child: Pressable(
        onTap: () => onTap(i),
        minSize: 44,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: on ? skin.acc.withOpacity(0.14) : Colors.transparent,
            border: Border.all(
                color: on ? skin.acc.withOpacity(0.28) : Colors.transparent),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_items[i].$1, size: 22, color: c),
              const SizedBox(height: 2),
              Text(_items[i].$2,
                  style: inter(size: 10.5, weight: FontWeight.w600, color: c)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(AppRadius.nav);
    return SizedBox(
      height: 76,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: br,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 36,
                    offset: const Offset(0, 16)),
              ],
            ),
            child: ClipRRect(
              borderRadius: br,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: Container(
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: br,
                    gradient: LinearGradient(
                      begin: const Alignment(-0.6, -1),
                      end: const Alignment(0.6, 1),
                      colors: [
                        Colors.white.withOpacity(0.11),
                        Colors.white.withOpacity(0.04),
                      ],
                    ),
                    border: Border.all(color: Colors.white.withOpacity(0.14)),
                  ),
                  child: Row(
                    children: [
                      _item(0),
                      _item(1),
                      const SizedBox(width: 84),
                      _item(2),
                      _item(3),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Pressable(
            onTap: onMic,
            minSize: 68,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [skin.acc, skin.acc2],
                ),
                border: Border.all(
                    color: Colors.white.withOpacity(0.25), width: 6),
                boxShadow: [
                  BoxShadow(
                    color: skin.glow.withOpacity(micActive ? 0.7 : 0.45),
                    blurRadius: micActive ? 34 : 24,
                    spreadRadius: micActive ? 3 : 0,
                  ),
                ],
              ),
              child: Icon(
                micActive ? Icons.stop_rounded : Icons.mic_none_rounded,
                color: AppColors.onAcc,
                size: 30,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
