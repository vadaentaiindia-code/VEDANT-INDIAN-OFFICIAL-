import 'package:flutter/services.dart';

class Reminder {
  final int id;
  final DateTime at;
  final String title;
  const Reminder(this.id, this.at, this.title);
}

/// Phone ke apne alarm manager se reminder: kisi bhi din, app band ho tab bhi.
class ReminderService {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _days = [
    'Somvar', 'Mangalvar', 'Budhvar', 'Guruvar', 'Shukravar', 'Shanivar',
    'Ravivar',
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December',
  ];

  static String day(DateTime d) =>
      '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

  static String clock(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// "aaj 17:00", "kal 09:00" ya "Shukravar 1 January 17:00".
  static String when(DateTime at) {
    final n = DateTime.now();
    final gap = DateTime.utc(at.year, at.month, at.day)
        .difference(DateTime.utc(n.year, n.month, n.day))
        .inDays;
    final d = gap == 0
        ? 'aaj'
        : gap == 1
            ? 'kal'
            : day(at);
    return '$d ${clock(at)}';
  }

  static Future<void> add(DateTime at, String title) async {
    final ok = await _ch.invokeMethod<bool>(
        'addReminder', {'at': at.millisecondsSinceEpoch, 'title': title});
    if (ok != true) throw StateError('reminder');
  }

  static Future<List<Reminder>> list() async {
    try {
      final r = await _ch.invokeListMethod<Map>('listReminders');
      final out = [
        for (final m in r ?? const <Map>[])
          Reminder(
              (m['id'] as num).toInt(),
              DateTime.fromMillisecondsSinceEpoch((m['at'] as num).toInt()),
              '${m['title']}')
      ];
      out.sort((a, b) => a.at.compareTo(b.at));
      return out;
    } catch (_) {
      return [];
    }
  }

  static Future<void> remove(int id) async {
    await _ch.invokeMethod('removeReminder', {'id': id});
  }

  static Future<String> summary() async {
    final all = await list();
    if (all.isEmpty) return 'Koi reminder nahi hai.';
    final first = all.take(5).map((r) => '${when(r.at)} ${r.title}').join(', ');
    final more = all.length > 5 ? ' Aur ${all.length - 5} baaki hain.' : '';
    return 'Aapke ${all.length} reminder hain: $first.$more';
  }
}
