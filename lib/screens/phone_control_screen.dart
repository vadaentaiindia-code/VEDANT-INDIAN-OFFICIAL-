import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/phone_service.dart';
import '../state/chat_state.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class _Item {
  final String label, phrase;
  final IconData icon;
  const _Item(this.label, this.icon, this.phrase);
}

const _items = <_Item>[
  _Item('Torch ON', Icons.flashlight_on_rounded, 'torch on'),
  _Item('Torch OFF', Icons.flashlight_off_rounded, 'torch off'),
  _Item('Volume badhao', Icons.volume_up_rounded, 'volume badhao'),
  _Item('Volume kam', Icons.volume_down_rounded, 'volume kam'),
  _Item('Volume full', Icons.volume_up_outlined, 'volume full'),
  _Item('Mute', Icons.volume_off_rounded, 'volume mute'),
  _Item('WiFi', Icons.wifi_rounded, 'wifi'),
  _Item('Bluetooth', Icons.bluetooth_rounded, 'bluetooth'),
  _Item('Brightness', Icons.brightness_6_rounded, 'brightness'),
  _Item('Location', Icons.location_on_rounded, 'location'),
  _Item('Camera', Icons.photo_camera_rounded, 'camera kholo'),
  _Item('Sound / DND', Icons.do_not_disturb_on_rounded, 'sound settings'),
];

class PhoneControlScreen extends StatelessWidget {
  const PhoneControlScreen({super.key});

  Future<void> _run(BuildContext context, _Item it) async {
    final dynamic cmd = PhoneService.parse(it.phrase);
    final msg = ScaffoldMessenger.of(context);
    if (cmd == null) {
      msg.showSnackBar(const SnackBar(content: Text('Ye command nahi chali')));
      return;
    }
    msg.showSnackBar(SnackBar(
        content: Text(cmd.reply as String),
        duration: const Duration(seconds: 1)));
    try {
      await cmd.run();
    } catch (_) {
      msg.showSnackBar(const SnackBar(content: Text('Ye command nahi chali')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<ChatState>().agent;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('PHONE CONTROL')),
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
                  'Dabao, ya mic se bolo: "torch on", "volume full", "wifi".',
                  style: inter(size: 13, color: AppColors.textSecondary),
                ),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _items.map((it) {
                  final w = (MediaQuery.of(context).size.width - 32 - 12) / 2;
                  return SizedBox(
                    width: w,
                    height: 70,
                    child: GlassCard(
                      radius: 20,
                      border: a.c1,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      onTap: () => _run(context, it),
                      child: Row(
                        children: [
                          Icon(it.icon, color: a.c1, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(it.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    sora(size: 13, weight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
