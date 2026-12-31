import 'package:flutter/services.dart';

/// Screen band hone par bhi "Vedant" sunne wali Android service.
class WakeService {
  static const _ch = MethodChannel('vedant/accessibility');

  /// 'ok', 'mic' (permission chahiye), 'overlay' (permission chahiye) ya 'error'.
  static Future<String> start({required bool ask}) async {
    try {
      return await _ch.invokeMethod<String>('startWake', {'ask': ask}) ??
          'error';
    } catch (_) {
      return 'error';
    }
  }

  static Future<void> stop() async {
    try {
      await _ch.invokeMethod('stopWake');
    } catch (_) {}
  }

  /// true jab notification se "Band karo" dabaya gaya ho.
  static Future<bool> stoppedByUser() async {
    try {
      return await _ch.invokeMethod<bool>('wakeStopped') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// true jab app "Vedant" sunkar khula ho.
  static Future<bool> consumeWake() async {
    try {
      return await _ch.invokeMethod<bool>('consumeWake') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// App band ho tab bhi kin naamon se jagega ("hukm|agent" lines).
  static Future<List<String>> names() async {
    try {
      return await _ch.invokeListMethod<String>('wakeNames') ?? const [];
    } catch (_) {
      return const [];
    }
  }

  /// App ke bahar bole gaye hukm aur patti dabane ki khabar yahan aati hai.
  static void listenCommands(
      {required Future<void> Function(String) onCommand,
      required Future<void> Function() onCancel}) {
    try {
      _ch.setMethodCallHandler((call) async {
        if (call.method == 'command') {
          // turant "mil gaya" lautao, warna service app kholne lagegi
          onCommand('${call.arguments}');
        } else if (call.method == 'cancel') {
          await onCancel();
        }
      });
    } catch (_) {}
  }

  /// App band thi tab "Vedant ..." ke saath bola gaya hukm.
  static Future<String?> takeCommand() async {
    try {
      return await _ch.invokeMethod<String>('takeCommand');
    } catch (_) {
      return null;
    }
  }

  /// App ko saamne laaye bina ek vakya suno. Kuch na suna to null.
  static Future<String?> hear(String locale) async {
    try {
      return await _ch.invokeMethod<String>(
          'hear', {'lang': locale.replaceAll('_', '-')});
    } catch (_) {
      return null;
    }
  }

  /// Doosre app ke upar wali patti me likho.
  static Future<void> show(String text) async {
    try {
      await _ch.invokeMethod('show', {'text': text});
    } catch (_) {}
  }

  /// Baat chal rahi hai: wake word abhi mat suno. Service na ho to false.
  static Future<bool> hold() async {
    try {
      return await _ch.invokeMethod<bool>('hold') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Baat khatam: patti hatao aur dobara "Vedant" suno.
  static Future<void> done() async {
    try {
      await _ch.invokeMethod('done');
    } catch (_) {}
  }
}
