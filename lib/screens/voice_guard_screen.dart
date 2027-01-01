import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/assistant_state.dart';
import '../state/chat_state.dart';
import '../theme.dart';
import '../widgets/glass.dart';

/// Malik ki awaaz record karna, test karna aur wake word par pehchan chalu karna.
class VoiceGuardScreen extends StatefulWidget {
  const VoiceGuardScreen({super.key});

  @override
  State<VoiceGuardScreen> createState() => _VoiceGuardScreenState();
}

class _VoiceGuardScreenState extends State<VoiceGuardScreen> {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _lines = [
    'वेदांत ... वेदांत ... वेदांत',
    'हे वेदांत, आज मौसम कैसा है',
    'हे वेदांत, यूट्यूब पर पुराने गाने चलाओ',
    'हे मीरा, कल सुबह सात बजे जगा देना',
    'मेरी आवाज़ पहचान लो, ये फ़ोन मेरा है',
  ];

  static const _limits = {'Dheela': 0.70, 'Normal': 0.60, 'Sakht': 0.50};

  int _count = 0;
  bool _on = false;
  double _limit = 0.60;
  bool _busy = false;
  String _msg = '';

  @override
  void initState() {
    super.initState();
    _call('info').then(_take);
  }

  @override
  void dispose() {
    _call('release'); // bada model memory se hatao
    super.dispose();
  }

  Future<Map<String, dynamic>> _call(String action, [double value = 0]) async {
    try {
      final r = await _ch.invokeMapMethod<String, dynamic>(
          'voice', {'action': action, 'value': value});
      return r ?? const {'status': 'fail'};
    } catch (e) {
      return {'status': 'fail', 'error': '$e'};
    }
  }

  void _take(Map<String, dynamic> r) {
    if (!mounted || r['count'] == null) return;
    setState(() {
      _count = (r['count'] as num).toInt();
      _on = r['on'] == true;
      _limit = (r['limit'] as num).toDouble();
    });
  }

  String _say(String action, Map<String, dynamic> r) {
    switch (r['status']) {
      case 'mic':
        return 'Mic ki permission dijiye, phir button dobara dabaiye.';
      case 'short':
        return 'Awaaz kam mili. Phone paas rakhkar poora vakya saaf boliye.';
      case 'busy':
        return 'Ek recording abhi chal rahi hai.';
      case 'ok':
        if (action == 'enroll') return 'Namoona save ho gaya ✅';
        final d = (r['distance'] as num?)?.toDouble() ?? 2;
        final n = d.toStringAsFixed(2);
        return d <= _limit
            ? 'Pehchan liya ✅  (farq $n)'
            : 'Anjaan awaaz ❌  (farq $n)';
    }
    return 'Nahi ho paya. ${r['error'] ?? ''}';
  }

  Future<void> _record(String action) async {
    if (_busy) return;
    final av = context.read<AssistantState>();
    // app ka apna mic thodi der band, warna recording khaali aati hai
    final wake = av.wakeMode;
    av.wakeMode = false;
    setState(() {
      _busy = true;
      _msg = 'Taiyar ho raha hai, abhi mat boliye...';
    });
    try {
      await av.stop();
      var r = await _call('prepare');
      if (r['status'] == 'ok') {
        if (mounted) setState(() => _msg = '🎙 Ab boliye (5 second)');
        r = await _call(action);
      }
      _take(r);
      if (mounted) setState(() => _msg = _say(action, r));
    } finally {
      av.wakeMode = wake;
      if (wake) await av.stop();
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _card(List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
          radius: AppRadius.card,
          padding: const EdgeInsets.all(18),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = context.watch<ChatState>().agent;
    final av = context.watch<AssistantState>();
    final ready = _count >= _lines.length;
    final button = FilledButton.styleFrom(
      backgroundColor: a.c1.withOpacity(0.28),
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(48),
    );
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Meri awaaz')),
      body: AuroraBackground(
        c1: a.c1,
        c2: a.c2,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 28),
            children: [
              _card([
                Text(
                  'Ye sirf "Screen band ho tab bhi suno" wale wake word par '
                  'chalta hai. App khula ho, mic ya bubble dabayein, ya jaagne '
                  'ke baad hukm bolein, tab awaaz check nahi hoti.\n\n'
                  'Ye security lock nahi hai, galti ho sakti hai. '
                  'App awaaz ka data kahin nahi bhejta.',
                  style: inter(size: 13, color: AppColors.textSecondary),
                ),
              ]),
              _card([
                Text('Namoone: $_count / ${_lines.length}',
                    style: sora(size: 15, weight: FontWeight.w600)),
                const SizedBox(height: 10),
                Text(
                    ready
                        ? 'Test: apni awaaz me "हे वेदांत" boliye. '
                            'Fir kisi aur se bulwakar dekhiye.'
                        : 'Record dabayein aur ye saaf boliye:',
                    style: inter(size: 13)),
                if (!ready) ...[
                  const SizedBox(height: 8),
                  Text(_lines[_count],
                      style: inter(size: 19, weight: FontWeight.w600)),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: button,
                  onPressed:
                      _busy ? null : () => _record(ready ? 'test' : 'enroll'),
                  icon: const Icon(Icons.mic_rounded),
                  label: Text(ready ? 'Test karo' : 'Record karo'),
                ),
                if (_msg.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(_msg, style: inter(size: 14, weight: FontWeight.w600)),
                ],
              ]),
              _card([
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: a.c1,
                  title: Text('Sirf meri awaaz se jage',
                      style: sora(size: 14.5, weight: FontWeight.w600)),
                  subtitle: Text(
                      ready
                          ? (av.background
                              ? 'Anjaan awaaz par notification me wajah dikhegi'
                              : 'Settings me "Screen band ho tab bhi suno" bhi on karein')
                          : 'Pehle ${_lines.length} namoone record karein',
                      style: inter(size: 12, color: AppColors.textSecondary)),
                  value: _on && ready,
                  onChanged: ready && !_busy
                      ? (v) async => _take(await _call('on', v ? 1 : 0))
                      : null,
                ),
                const SizedBox(height: 8),
                Text('Kitni sakhti (apni awaaz na pehchane to Dheela)',
                    style: inter(size: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final e in _limits.entries)
                      ChoiceChip(
                        label: Text(e.key),
                        selected: (_limit - e.value).abs() < 0.01,
                        onSelected: _busy
                            ? null
                            : (_) async =>
                                _take(await _call('limit', e.value)),
                      ),
                  ],
                ),
              ]),
              if (_count > 0)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          _take(await _call('clear'));
                          if (mounted) setState(() => _msg = '');
                        },
                  child: const Text('Sab namoone hatao aur dobara record karo'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
