import 'package:flutter/services.dart';

class AccessibilityBridge {
  static const _ch = MethodChannel('vedant/accessibility');

  static Future<bool> isEnabled() async {
    try {
      return await _ch.invokeMethod<bool>('isEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> autoSend() async {
    if (!await isEnabled()) return;
    await Future.delayed(const Duration(milliseconds: 2500));
    for (var i = 0; i < 8; i++) {
      try {
        final ok = await _ch.invokeMethod<bool>('clickSend') ?? false;
        if (ok) return;
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 700));
    }
  }
}
