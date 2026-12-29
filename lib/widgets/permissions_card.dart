import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import 'glass.dart';

class _Perm {
  final String key, title, use;
  final IconData icon;
  const _Perm(this.key, this.icon, this.title, this.use);
}

/// Settings ka card: kaunsi permission mili hai aur kaunsi nahi.
class PermissionsCard extends StatefulWidget {
  final Color color;
  const PermissionsCard({super.key, required this.color});

  @override
  State<PermissionsCard> createState() => _PermissionsCardState();
}

class _PermissionsCardState extends State<PermissionsCard>
    with WidgetsBindingObserver {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _items = [
    _Perm('mic', Icons.mic_rounded, 'Microphone', 'Aapki baat sunne ke liye'),
    _Perm('notify', Icons.notifications_rounded, 'Notifications',
        'Reminder aur background sunne ke liye'),
    _Perm('notifyRead', Icons.mark_chat_unread_rounded, 'Notification padhna',
        'Aapke kehne par notification sunane ke liye'),
    _Perm('location', Icons.location_on_rounded, 'Location',
        'Mausam aur aap kahan hain, ye batane ke liye'),
    _Perm('contacts', Icons.contacts_rounded, 'Contacts',
        'Naam se call aur message ke liye'),
    _Perm('call', Icons.call_rounded, 'Phone call', 'Seedha call lagane ke liye'),
    _Perm('overlay', Icons.layers_rounded, 'Doosre apps ke upar dikhna',
        '"Vedant" sunkar app kholne ke liye'),
    _Perm('accessibility', Icons.accessibility_new_rounded, 'Accessibility',
        'Screen, scroll, button, gaana chalana, WhatsApp'),
    _Perm('assistant', Icons.assistant_rounded, 'Default assistant',
        'Power button dabakar bulane ke liye'),
    _Perm('alarm', Icons.alarm_rounded, 'Exact alarm',
        'Reminder sahi time par bajne ke liye'),
    _Perm('battery', Icons.battery_saver_rounded, 'Battery ki rok hatana',
        'Phone background me app band na kare'),
  ];

  Map<String, bool> _on = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // phone ki settings se wapas aate hi dobara jaanch
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final m = await _ch.invokeMapMethod<String, bool>('permissions');
      if (mounted && m != null) setState(() => _on = m);
    } catch (_) {}
  }

  Future<void> _fix(String key) async {
    try {
      await _ch.invokeMethod('fix', {'key': key});
    } catch (_) {}
  }

  /// Settings ke andar kya karna hai, pehle hi bata do.
  Future<void> _accessibility() async {
    if (_on['accessibility'] == true) return _fix('accessibility');
    final stuck = _on['accessibilitySet'] == true;
    final go = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Accessibility chalu karein'),
        content: Text(stuck
            ? 'Settings me ON dikh rahi hai par chal nahi rahi. VEDANT AI ko ek baar OFF karke dobara ON karein.'
            : 'Installed apps me VEDANT AI chuniye aur ON karein.\n\n"Restricted setting" likha aaye to pehle App info kholiye, upar ⋮ dabakar "Allow restricted settings" chuniye, phir wapas yahan aaiye.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, 'appinfo'),
              child: const Text('App info')),
          TextButton(
              onPressed: () => Navigator.pop(d, 'accessibility'),
              child: const Text('Accessibility kholo')),
        ],
      ),
    );
    if (go != null) await _fix(go);
  }

  Widget _row(_Perm p, bool on) => ListTile(
        onTap: () =>
            p.key == 'accessibility' ? _accessibility() : _fix(p.key),
        leading: Icon(p.icon, color: widget.color),
        title: Text(p.title, style: inter(size: 13.5, weight: FontWeight.w600)),
        subtitle:
            Text(p.use, style: inter(size: 11.5, color: AppColors.textSecondary)),
        trailing: on
            ? const Icon(Icons.check_circle_rounded, color: Color(0xFF4ADE80))
            : Text('Chalu karein',
                style: inter(
                    size: 12, weight: FontWeight.w700, color: AppColors.gold)),
      );

  @override
  Widget build(BuildContext context) {
    final shown = _items.where((p) => _on.containsKey(p.key)).toList();
    final missing = shown.where((p) => _on[p.key] != true).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassCard(
        radius: AppRadius.cardSm,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          leading: Icon(Icons.verified_user_outlined, color: widget.color),
          title: Text('Permissions aur background',
              style: sora(size: 14.5, weight: FontWeight.w600)),
          subtitle: Text(
              shown.isEmpty
                  ? 'Jaankari nahi mili'
                  : missing == 0
                      ? 'Sab chalu hain'
                      : '$missing band hain',
              style: inter(size: 12, color: AppColors.textSecondary)),
          children: [
            for (final p in shown) _row(p, _on[p.key] == true),
            ListTile(
              onTap: () => _fix('appinfo'),
              leading: Icon(Icons.info_outline_rounded, color: widget.color),
              title: Text('App info kholo',
                  style: inter(size: 13.5, weight: FontWeight.w600)),
              subtitle: Text(
                  'Popup na aaye ya "Restricted setting" dikhe to yahan se',
                  style: inter(size: 11.5, color: AppColors.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }
}
