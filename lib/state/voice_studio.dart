import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agents.dart';

class SlotCfg {
  String? voice;
  double rate;
  double pitch;
  SlotCfg(this.voice, this.rate, this.pitch);
}

class VoiceStudio extends ChangeNotifier {
  VoiceStudio._() {
    _load();
  }
  static final VoiceStudio instance = VoiceStudio._();

  final Map<String, SlotCfg> _c = {
    'jarvis': SlotCfg(null, 0.45, 0.75),
    'friday': SlotCfg(null, 0.52, 1.3),
  };

  SlotCfg cfg(String slot) => _c[slot]!;

  static String? slotForAgent(Agent a) {
    final k = '${a.id} ${a.name}'.toLowerCase();
    if (k.contains('jarvis') || k.contains('stark')) return 'jarvis';
    if (k.contains('friday')) return 'friday';
    return null;
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      for (final e in _c.entries) {
        e.value.voice = p.getString('vs_${e.key}_voice');
        e.value.rate = p.getDouble('vs_${e.key}_rate') ?? e.value.rate;
        e.value.pitch = p.getDouble('vs_${e.key}_pitch') ?? e.value.pitch;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> update(
    String slot, {
    String? voice,
    bool clearVoice = false,
    double? rate,
    double? pitch,
  }) async {
    final c = _c[slot]!;
    if (clearVoice) c.voice = null;
    if (voice != null) c.voice = voice;
    if (rate != null) c.rate = rate;
    if (pitch != null) c.pitch = pitch;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      if (c.voice == null) {
        await p.remove('vs_${slot}_voice');
      } else {
        await p.setString('vs_${slot}_voice', c.voice!);
      }
      await p.setDouble('vs_${slot}_rate', c.rate);
      await p.setDouble('vs_${slot}_pitch', c.pitch);
    } catch (_) {}
  }
}
