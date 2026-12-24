import 'package:flutter/services.dart';

class PhoneApp {
  final String label, package;
  const PhoneApp(this.label, this.package);
}

/// Phone me installed kisi bhi app ko naam se kholna.
class AppLauncher {
  static const _ch = MethodChannel('vedant/accessibility');

  static Future<List<PhoneApp>> list() async {
    try {
      final r = await _ch.invokeListMethod<Map>('listApps');
      return [
        for (final m in r ?? const <Map>[])
          PhoneApp('${m['label']}', '${m['package']}')
      ];
    } catch (_) {
      return [];
    }
  }

  static Future<void> open(String package) async {
    await _ch.invokeMethod('openApp', {'package': package});
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0900-\u097F]'), '');

  /// Pehle poora naam, fir shuru ka hissa, fir beech ka.
  static PhoneApp? match(List<PhoneApp> apps, String query) {
    final q = _norm(query);
    if (q.length < 2) return null;
    final tests = <bool Function(String n)>[
      (n) => n == q,
      (n) => n.startsWith(q),
      (n) => q.length >= 3 && n.contains(q),
      (n) => n.length >= 4 && q.contains(n),
    ];
    for (final test in tests) {
      final found = apps.where((a) => test(_norm(a.label))).toList();
      if (found.isEmpty) continue;
      found.sort((a, b) => a.label.length.compareTo(b.label.length));
      return found.first;
    }
    return null;
  }
}
