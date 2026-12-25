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
}
