import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeState extends ChangeNotifier {
  static const names = ['Neon', 'AMOLED', 'Minimal'];

  int style = 0;

  ThemeState() {
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      style = p.getInt('themeStyle') ?? 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setStyle(int v) async {
    style = v;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('themeStyle', v);
    } catch (_) {}
  }
}
