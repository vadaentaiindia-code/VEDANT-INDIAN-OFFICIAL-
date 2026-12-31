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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 48,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: on ? skin.acc.withOpacity(0.18) : Colors.transparent,
              ),
              child: Icon(_items[i].$1, size: 22, color: c),
            ),
            const SizedBox(height: 4),
            Text(_items[i].$2,
                style: inter(size: 11, weight: FontWeight.w600, color: c)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const br = BorderRadius.vertical(top: Radius.circular(28));
    final inset = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 76 + inset,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 76 + inset,
            padding: EdgeInsets.only(bottom: inset),
            decoration: BoxDecoration(
              color: const Color(0xF510142C),
              borderRadius: br,
              border: Border.all(color: Colors.white.withOpacity(0.12)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.4), blurRadius: 24),
              ],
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
          Positioned(
            top: -14,
            child: Pressable(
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
                  border:
                      Border.all(color: const Color(0xFF070A1F), width: 6),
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
          ),
        ],
      ),
    );
  }
}
