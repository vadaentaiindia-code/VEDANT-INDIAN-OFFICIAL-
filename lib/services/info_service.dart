import 'package:flutter/services.dart';
import 'package:torch_light/torch_light.dart';
import 'package:volume_controller/volume_controller.dart';
import 'clock_service.dart';
import 'reminder_service.dart';
import 'weather_service.dart';

/// Phone ki jaankari aur "good morning / good night" routine. Internet nahi chahiye.
class InfoService {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _names = {'vedant', 'jarvis', 'friday', 'वेदांत', 'जार्विस'};

  // Pura vakya inhi shabdon se bana ho tabhi haan, warna AI jawab de.
  static const _battery = {
    'battery', 'बैटरी', 'charge', 'charging', 'चार्ज', 'चार्जिंग', 'kitni',
    'kitna', 'कितनी', 'कितना', 'hai', 'है', 'phone', 'फोन', 'फ़ोन', 'mere',
    'mera', 'meri', 'मेरे', 'मेरा', 'मेरी', 'ki', 'की', 'ka', 'का', 'me',
    'mein', 'में', 'percent', 'परसेंट', 'प्रतिशत', 'level', 'status', 'bachi',
    'बची', 'abhi', 'अभी', 'batao', 'बताओ', 'check', 'karo', 'करो', 'what',
    'is', 'how', 'much', 'the', 'my', 'of', 'ho', 'rahi', 'रही',
  };
  static const _time = {
    'time', 'samay', 'टाइम', 'समय', 'kya', 'क्या', 'hua', 'हुआ', 'hai', 'है',
    'hain', 'हैं', 'kitne', 'कितने', 'baje', 'बजे', 'abhi', 'अभी', 'batao',
    'बताओ', 'what', 'is', 'the', 'now', 'current', 'it', 'ho', 'raha', 'रहा',
    'gaye', 'गए',
  };
  static const _date = {
    'aaj', 'आज', 'today', 'todays', "today's", 'ki', 'की', 'ka', 'का', 'kya',
    'क्या', 'hai', 'है', 'kaun', 'कौन', 'sa', 'सा', 'konsa', 'कौनसा', 'date',
    'tareekh', 'tarikh', 'तारीख', 'तारीख़', 'din', 'दिन', 'day', 'is', 'it',
    'what', 'the', 'batao', 'बताओ', 'abhi', 'अभी',
  };
  static const _storage = {
    'storage', 'स्टोरेज', 'kitni', 'kitna', 'कितनी', 'कितना', 'bachi', 'बची',
    'khali', 'खाली', 'free', 'space', 'hai', 'है', 'phone', 'फोन', 'फ़ोन',
    'me', 'mein', 'में', 'mere', 'मेरे', 'ki', 'की', 'batao', 'बताओ',
  };
  static const _list = {
    'reminder', 'reminders', 'रिमाइंडर', 'mere', 'mera', 'मेरे', 'saare',
    'sare', 'सारे', 'sab', 'सब', 'aaj', 'आज', 'ke', 'के', 'kya', 'क्या',
    'hai', 'hain', 'है', 'हैं', 'koi', 'कोई', 'batao', 'बताओ', 'dikhao',
    'दिखाओ', 'sunao', 'सुनाओ', 'list', 'show', 'my',
  };
  static const _clear = {
    'hatao', 'hata', 'delete', 'cancel', 'clear', 'remove', 'mitao', 'हटाओ',
    'हटा', 'मिटाओ',
  };
  static const _all = {'saare', 'sare', 'sab', 'all', 'सारे', 'सब'};
  static const _morning = {
    'good', 'morning', 'suprabhat', 'गुड', 'मॉर्निंग', 'सुप्रभात',
  };
  static const _night = {
    'good', 'night', 'shubh', 'ratri', 'गुड', 'नाइट', 'शुभ', 'रात्रि',
  };

  static const _brief = {
    'aaj', 'आज', 'ka', 'का', 'ki', 'की', 'mera', 'मेरा', 'meri', 'मेरी',
    'update', 'updates', 'अपडेट', 'briefing', 'ब्रीफिंग', 'daily', 'do', 'दो',
    'dijiye', 'दीजिए', 'de', 'दे', 'batao', 'बताओ', 'sunao', 'सुनाओ', 'today',
    'todays', "today's", 'my', 'give', 'me', 'the', 'din', 'दिन',
  };

  static List<String> _words(String text) => text
      .toLowerCase()
      .split(RegExp(r'[\s,.!?।]+'))
      .where((w) => w.isNotEmpty && !_names.contains(w))
      .toList();

  static bool _only(List<String> w, Set<String> allowed) =>
      w.isNotEmpty && w.every(allowed.contains);

  static bool _any(List<String> w, List<String> keys) => w.any(keys.contains);

  /// 'battery', 'time', 'date', 'storage', 'reminders', 'morning', 'night',
  /// 'briefing', 'clear' ya null.
  static String? match(String text) {
    final w = _words(text);
    if (w.isEmpty) return null;

    if (_only(w, _battery) &&
        _any(w, ['battery', 'बैटरी', 'charge', 'charging', 'चार्ज', 'चार्जिंग'])) {
      // "phone charge karo" sawaal nahi hai
      if (_any(w, [
        'kitni', 'kitna', 'कितनी', 'कितना', 'percent', 'परसेंट', 'प्रतिशत',
        'level', 'status', 'bachi', 'बची', 'batao', 'बताओ', 'check', 'what',
        'how',
      ])) {
        return 'battery';
      }
    }
    if (_only(w, _time)) {
      final asks = _any(w, [
        'kya', 'क्या', 'kitne', 'कितने', 'what', 'batao', 'बताओ',
      ]);
      final about = _any(w, ['time', 'samay', 'टाइम', 'समय']) ||
          (_any(w, ['baje', 'बजे']) && _any(w, ['kitne', 'कितने']));
      if (asks && about) return 'time';
    }
    if (_only(w, _date) &&
        _any(w, [
          'date', 'tareekh', 'tarikh', 'तारीख', 'तारीख़', 'din', 'दिन', 'day'
        ]) &&
        _any(w, [
          'aaj', 'आज', 'today', 'todays', "today's", 'kya', 'क्या', 'what'
        ])) {
      return 'date';
    }
    if (_only(w, _storage) &&
        _any(w, ['storage', 'स्टोरेज']) &&
        _any(w, ['kitni', 'kitna', 'कितनी', 'कितना'])) {
      return 'storage';
    }
    final aboutReminder = _any(w, ['reminder', 'reminders', 'रिमाइंडर']);
    if (aboutReminder) {
      if (w.any(_clear.contains) &&
          w.any(_all.contains) &&
          w.every((x) =>
              _list.contains(x) || _clear.contains(x) || x == 'karo' || x == 'do')) {
        return 'clear';
      }
      if (_only(w, _list)) return 'reminders';
    }
    if (_only(w, _brief) &&
        _any(w, ['update', 'updates', 'अपडेट', 'briefing', 'ब्रीफिंग']) &&
        _any(w, [
          'aaj', 'आज', 'today', 'todays', "today's", 'daily', 'briefing',
          'ब्रीफिंग',
        ])) {
      return 'briefing';
    }
    if (w.length >= 2 || w.first == 'suprabhat' || w.first == 'सुप्रभात') {
      if (_only(w, _morning) &&
          _any(w, ['morning', 'मॉर्निंग', 'suprabhat', 'सुप्रभात'])) {
        return 'morning';
      }
      if (_only(w, _night) &&
          _any(w, ['night', 'नाइट', 'ratri', 'रात्रि'])) {
        return 'night';
      }
    }
    return null;
  }

  static Future<String> read(String what) async {
    final now = DateTime.now();
    try {
      switch (what) {
        case 'time':
          return 'Abhi ${ReminderService.clock(now)} baje hain.';
        case 'date':
          return 'Aaj ${ReminderService.day(now)} ${now.year} hai.';
        case 'battery':
          final m = await _ch.invokeMapMethod<String, dynamic>('battery');
          final level = m?['level'];
          if (level == null) return 'Battery ki jaankari nahi mil payi.';
          final plug = m?['charging'] == true ? ' Charging ho rahi hai.' : '';
          return 'Battery $level percent hai.$plug';
        case 'storage':
          final m = await _ch.invokeMapMethod<String, dynamic>('storage');
          final free = (m?['free'] as num?)?.toDouble();
          final total = (m?['total'] as num?)?.toDouble();
          if (free == null || total == null) {
            return 'Storage ki jaankari nahi mil payi.';
          }
          String gb(double b) => (b / 1e9).toStringAsFixed(1);
          return 'Storage me ${gb(free)} GB khaali hai, kul ${gb(total)} GB me se.';
        case 'reminders':
          return await ReminderService.summary();
        case 'location':
          return await WeatherService.where();
      }
    } catch (_) {}
    return 'Ye jaankari abhi nahi mil payi.';
  }

  static Future<DateTime?> _nextAlarm() async {
    try {
      final ms = await _ch.invokeMethod<int>('nextAlarm');
      if (ms != null) return DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {}
    return null;
  }

  /// Din ka haal: time, date, battery, reminder, alarm, yaadein aur sujhav.
  static Future<String> briefing(bool morning,
      [List<String> memories = const []]) async {
    final parts = [
      morning ? 'Good morning!' : 'Aaj ka update.',
      await read('time'),
      await read('date'),
      await read('battery'),
      await read('reminders'),
    ];
    final sky = await WeatherService.brief();
    if (sky.isNotEmpty) parts.add(sky);
    final alarm = await _nextAlarm();
    if (alarm != null) {
      parts.add('Agla alarm ${ReminderService.when(alarm)} par hai.');
    }
    if (memories.isNotEmpty) {
      parts.add('Aapne yaad rakhne ko kaha tha: ${memories.take(3).join('; ')}.');
    }
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('battery');
      final level = m?['level'];
      if (level is int && level < 30 && m?['charging'] != true) {
        parts.add('Battery kam hai, charge par laga dijiye.');
      }
      if ((await ReminderService.list()).isEmpty) {
        parts.add('Koi kaam yaad dilana ho to boliye.');
      }
    } catch (_) {}
    return parts.join(' ');
  }

  /// Seedha jawab wale vakya; baaki ke liye null.
  static Future<ClockCmd?> command(String text,
      {List<String> memories = const []}) async {
    Future<void> nothing() async {}
    final sky = WeatherService.match(text);
    if (sky != null) {
      return ClockCmd(
          sky == 'where'
              ? await WeatherService.where()
              : await WeatherService.report(tomorrow: sky == 'tomorrow'),
          nothing);
    }
    final what = match(text);
    if (what == null) return null;

    if (what == 'morning' || what == 'briefing') {
      return ClockCmd(await briefing(what == 'morning', memories), nothing);
    }
    if (what == 'night') {
      return ClockCmd(
          'Good night! Torch band aur volume kam kar raha hoon. Subah ka alarm chahiye to time boliye.',
          () async {
        try {
          await TorchLight.disableTorch();
        } catch (_) {}
        try {
          await VolumeController.instance.setVolume(0.2);
        } catch (_) {}
      });
    }
    if (what == 'clear') {
      final all = await ReminderService.list();
      if (all.isEmpty) return ClockCmd('Koi reminder nahi hai.', nothing);
      return ClockCmd(
          'Saare ${all.length} reminder hata dunga. Haan ya cancel bolo.',
          () async {
        for (final r in all) {
          await ReminderService.remove(r.id);
        }
      });
    }
    return ClockCmd(await read(what), nothing);
  }
}
