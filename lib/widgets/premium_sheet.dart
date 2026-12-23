import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/chat_state.dart';
import '../theme.dart';

void showUpgradeSheet(BuildContext context) {
  final chat = context.read<ChatState>();
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF0C1322),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (sheetCtx) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.workspace_premium, color: AppColors.gold, size: 48),
          const SizedBox(height: 10),
          const Text('JARVIS Premium',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold)),
          const SizedBox(height: 14),
          const _Feature('FRIDAY, VISION, ULTRON, KAREN agents'),
          const _Feature('App Builder aur Website Builder'),
          const _Feature('Camera Vision'),
          const _Feature('Unlimited smart memory'),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.gold, Color(0xFFFF9F1C)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextButton(
                onPressed: () {
                  chat.setPremium(true);
                  Navigator.pop(sheetCtx);
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text('Upgrade (Test unlock)',
                      style: TextStyle(
                          color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Feature extends StatelessWidget {
  final String text;
  const _Feature(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          const Icon(Icons.check_circle, color: AppColors.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ]),
      );
}
