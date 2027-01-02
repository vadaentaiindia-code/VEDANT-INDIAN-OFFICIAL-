import 'dart:io';
import 'package:android_intent_plus/android_intent.dart';
import 'reminder_service.dart';

class ClockCmd {
  final String reply;
  final Future<void> Function() run;
  ClockCmd(this.reply, this.run);
}

class ClockService {
  static ClockCmd? parse(String text) {
    if (!Platform.isAndroid) return null;

    final reminder = _reminder(text);
    if (reminder != null) return reminder;

    final t = text.toLowerCase();

    final isTimer = t.contains('timer') || t.contains('टाइमर');
    final isAlarm = t.contains('alarm') ||
        t.contains('अलार्म') ||
        t.contains('alaram');

    if (isTimer || isAlarm) {
      // "alarm snooze karo", "alarm 5 minute snooze"
      if (isAlarm && RegExp(r'snooze|snooz|स्नूज').hasMatch(t)) {
        final m = RegExp(r'(\d{1,2})\s*(?:minutes?|mins?|minat|मिनट)').firstMatch(t);
        return snoozeAlarm(m == null ? null : int.parse(m.group(1)!));
      }
      // "alarm mat lagao", "alarm band mat karo"
      if (RegExp(r'(^|\s)(mat|nahi|nahin|मत|नहीं)\s+(laga|set|लगा|band|bandh|cancel|hata|बंद|बन्द|हटा|कैंसल)')
              .hasMatch(t) ||
          RegExp(r'(^|\s)(band|bandh|cancel|hatao|बंद|बन्द|हटाओ|कैंसल)\s+(mat|मत)(?=[\s,.!?।]|$)')
              .hasMatch(t)) {
        return ClockCmd('Theek hai, jaisa hai waisa hi rehne diya.', () async {});
      }
      if (_isCancel(t)) {
        // "alarm band kyu hua?" jaisa sawaal hukm nahi; AI jawab dega
        if (RegExp(r'(^|\s)(kyu|kyun|kyon|kya|kaise|क्यों|क्या|कैसे)(?=[\s,.!?।]|$)')
            .hasMatch(t)) {
          return null;
        }
        if (isTimer) return stopTimer();
        // dismiss sirf band karta hai, mitata nahi
        if (RegExp(r'delete|remove|डिलीट|मिटा').hasMatch(t)) return alarmList();
        final at = _stopTime(t);
        return dismissAlarm(hour: at?.$1, minute: at?.$2 ?? 0, pm: at?.$3);
      }
    }

    if (isTimer) return _timer(t);
    if (isAlarm) return _alarm(t);
    return null;
  }

  static bool _isCancel(String t) {
    // "gas band karne ka alarm lagao" me alarm lagana hi hai
    if (RegExp(r'(^|\s)(lagao|laga|set|लगाओ|लगा)(?=[\s,.!?।]|$)').hasMatch(t)) {
      return false;
    }
    return RegExp(
            r'(^|\s)(band|bandh|cancel|delete|remove|hatao|hata|stop|off|mita|बंद|बन्द|हटाओ|हटा|कैंसल|ऑफ|रोको|डिलीट|मिटा)(?=[\s,.!?।]|$)')
        .hasMatch(t);
  }

  /// "7 baje wala", "subah 6:30" se (ghanta, minute, pm). pm pata na ho to null.
  static (int, int, bool?)? _stopTime(String t) {
    final m = RegExp(
                r'(\d{1,2})(?:\s*[:.]\s*(\d{2}))?\s*(?:baje|बजे|am|pm|a\.m|p\.m|wala|wale|वाला|वाले)')
            .firstMatch(t) ??
        RegExp(r'(\d{1,2}):(\d{2})').firstMatch(t);
    if (m == null) return null;
    var h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2) ?? '0');
    if (h > 23 || min > 59) return null;

    bool has(String p) => RegExp(p).hasMatch(t);
    bool? pm;
    if (h > 12 || h == 0) {
      pm = h > 12;
    } else if (has(r'\bp\.?m\b|shaam|sham|शाम|evening|dopahar|दोपहर|afternoon')) {
      pm = true;
    } else if (has(r'\ba\.?m\b|subah|सुबह|morning')) {
      pm = false;
    } else if (has(r'raat|रात|night')) {
      pm = h >= 6 && h != 12;
    }
    return (h, min, pm);
  }

  static Future<void> _clock(String action,
      [Map<String, dynamic> args = const {}]) async {
    await AndroidIntent(
      action: 'android.intent.action.$action',
      arguments: args,
    ).launch();
  }

  /// Time na ho to Clock app khud chunwata hai (ek hi alarm ho to use band karta hai).
  static ClockCmd dismissAlarm({int? hour, int minute = 0, bool? pm}) {
    final args = <String, dynamic>{};
    var which = 'alarm';
    if (hour != null) {
      args['android.intent.extra.alarm.SEARCH_MODE'] = 'android.time';
      args['android.intent.extra.alarm.MINUTES'] = minute;
      if (pm == null) {
        args['android.intent.extra.alarm.HOUR'] = hour;
        which = '$hour:${_two(minute)} wala alarm';
      } else {
        // IS_PM ke saath ghanta 12 wali ghadi ka hona chahiye
        args['android.intent.extra.alarm.HOUR'] =
            hour % 12 == 0 ? 12 : hour % 12;
        args['android.intent.extra.alarm.IS_PM'] = pm;
        final h24 = hour % 12 + (pm ? 12 : 0);
        which = '${_two(h24)}:${_two(minute)} wala alarm';
      }
    }
    return ClockCmd(
        'Theek hai, Clock app se $which band karwa raha hoon. Wahan list aaye to chun lijiye.',
        () async {
      try {
        await _clock('DISMISS_ALARM', args);
      } catch (_) {
        // phone ki Clock app ye hukm nahi samajhti to list khol do
        await _clock('SHOW_ALARMS');
      }
    });
  }

  static ClockCmd snoozeAlarm(int? minutes) => ClockCmd(
          'Theek hai, baj rahe alarm ko snooze karwa raha hoon.', () async {
        try {
          await _clock('SNOOZE_ALARM', {
            if (minutes != null && minutes > 0)
              'android.intent.extra.alarm.SNOOZE_DURATION': minutes,
          });
        } catch (_) {
          await _clock('SHOW_ALARMS');
        }
      });

  static ClockCmd alarmList() => ClockCmd(
      'Alarm mitana mere bas me nahi hai. List khol raha hoon, wahan se hata dijiye.',
      () => _clock('SHOW_ALARMS'));

  /// Baj chuka timer band hota hai; chalta hua timer Android bahar se band nahi karne deta.
  static ClockCmd stopTimer() => ClockCmd(
          'Timer screen khol raha hoon. Baj raha timer band karwa raha hoon, '
          'chalta hua ho to wahan stop dabaiye.', () async {
        try {
          await _clock('DISMISS_TIMER');
          await Future.delayed(const Duration(milliseconds: 700));
        } catch (_) {}
        await _clock('SHOW_TIMERS');
      });

  /// "yaad dilana" wale vakya ko call/app wale parser na pakdein.
  static bool isReminder(String t) =>
      RegExp(r'yaad\s+dil|याद\s+दिल|remind|रिमाइंडर', caseSensitive: false)
          .hasMatch(t);

  static String _two(int n) => n.toString().padLeft(2, '0');

  static ClockCmd? _reminder(String input) {
    const hindiDigits = '०१२३४५६७८९';
    final text = input.trim().replaceAllMapped(
          RegExp(r'[०-९]'),
          (m) => hindiDigits.indexOf(m.group(0)!).toString(),
        );

    final command = RegExp(
      r'[\s,]+(?:yaad\s+dil\w*(?:\s+do)?|याद\s+दिल\S*(?:\s+दो)?)\s*[.!।]?$',
      caseSensitive: false,
    ).firstMatch(text);
    if (command == null) return null;

    final body = text.substring(0, command.start).trim();
    ClockCmd help(String reply) => ClockCmd(reply, () async {});
    ClockCmd remind(DateTime at, String title) => ClockCmd(
        'Theek hai, ${ReminderService.when(at)} "$title" yaad dilaunga.',
        () => ReminderService.add(at, title));

    // "10 minute baad paani peena yaad dilana"
    final soon = RegExp(
      r'^(\d{1,3})\s*(minutes?|mins?|minat|मिनट|hours?|hr|ghante|ghanta|घंटे|घंटा)\s*(?:baad|bad|later|बाद|me|mein|में)[\s,]+(.+)$',
      caseSensitive: false,
    ).firstMatch(body);
    if (soon != null) {
      final n = int.parse(soon.group(1)!);
      final isHour =
          RegExp(r'^(h|g|घ)', caseSensitive: false).hasMatch(soon.group(2)!);
      if (n < 1) return null;
      return remind(
          DateTime.now().add(isHour ? Duration(hours: n) : Duration(minutes: n)),
          soon.group(3)!.trim());
    }

    final match = RegExp(
      r'^(aaj|आज|kal|कल|parson|parso|परसों|परसो)\s+'
      r'(?:(subah|सुबह|dopahar|दोपहर|shaam|sham|शाम|raat|रात)\s+)?'
      r'(\d{1,2})(?::(\d{2}))?'
      r'(?:\s*(am|pm))?(?:\s+(?:baje|बजे))?[\s,]+(.+)$',
      caseSensitive: false,
    ).firstMatch(body);

    // "shukravar ko..." jaise baaki vakya AI agent samjhega
    if (match == null) return null;

    final day = match.group(1)!.toLowerCase();
    final part = match.group(2)?.toLowerCase();
    var hour = int.parse(match.group(3)!);
    final minute = int.parse(match.group(4) ?? '0');
    final marker = match.group(5)?.toLowerCase();
    final title = match.group(6)!.trim();

    if (hour > 23 ||
        minute > 59 ||
        title.isEmpty ||
        ((marker != null || part != null) && (hour < 1 || hour > 12))) {
      return help('Time clear nahi hai. Jaise: Kal 17:00 dawai yaad dilana.');
    }

    var offset = const ['aaj', 'आज'].contains(day)
        ? 0
        : const ['kal', 'कल'].contains(day)
            ? 1
            : 2;

    if (marker == 'am') {
      hour %= 12;
    } else if (marker == 'pm') {
      hour = hour % 12 + 12;
    } else if (part == 'subah' || part == 'सुबह') {
      hour %= 12;
    } else if (const ['dopahar', 'दोपहर', 'shaam', 'sham', 'शाम']
        .contains(part)) {
      hour = hour % 12 + 12;
    } else if (part == 'raat' || part == 'रात') {
      if (hour == 12) {
        hour = 0;
        offset += 1;
      } else if (hour >= 6) {
        hour += 12;
      } else {
        offset += 1;
      }
    } else if (hour >= 1 && hour <= 12) {
      return help(
          'Subah ya shaam batao. Jaise: Kal shaam 5 baje dawai yaad dilana.');
    }

    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day + offset, hour, minute);
    if (!start.isAfter(now)) {
      return help('Ye time nikal gaya hai. Aage ka time bolo.');
    }

    return remind(start, title);
  }

  static ClockCmd? _timer(String t) {
    int total = 0;
    int grab(String pattern) {
      final m = RegExp(pattern).firstMatch(t);
      return m == null ? 0 : int.parse(m.group(1)!);
    }

    total += grab(r'(\d+)\s*(?:hour|hours|hr|ghante|ghanta|घंटे|घंटा)') * 3600;
    total += grab(r'(\d+)\s*(?:minute|minutes|mins|min|minat|मिनट)') * 60;
    total += grab(r'(\d+)\s*(?:second|seconds|sec|सेकंड|सेकण्ड)');

    if (total <= 0) return null;
    return timerFor(total);
  }

  // AI agent ke liye.
  static ClockCmd alarmAt(int hour, int minute) => _setAlarm(hour, minute);

  static ClockCmd timerFor(int total) {
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final label = [
      if (h > 0) '$h ghanta',
      if (m > 0) '$m minute',
      if (s > 0) '$s second',
    ].join(' ');

    return ClockCmd('Theek hai, $label ka timer laga raha hoon.', () async {
      await AndroidIntent(
        action: 'android.intent.action.SET_TIMER',
        arguments: <String, dynamic>{
          'android.intent.extra.alarm.LENGTH': total,
          'android.intent.extra.alarm.MESSAGE': 'VEDANT AI timer',
          'android.intent.extra.alarm.SKIP_UI': true,
        },
      ).launch();
    });
  }

  static ClockCmd? _alarm(String t) {
    // "10 minute baad alarm" = abhi se 10 minute
    final rel = RegExp(
            r'(\d+)\s*(hours?|hr|ghante|ghanta|घंटे|घंटा|minutes?|mins?|minat|मिनट)\s*(?:baad|bad|later|बाद)')
        .firstMatch(t);
    final relIn = RegExp(r'\bin\s+(\d+)\s*(hours?|hr|minutes?|mins?)').firstMatch(t);
    final r = rel ?? relIn;
    if (r != null) {
      final n = int.parse(r.group(1)!);
      final isHour = RegExp(r'^(h|g|घ)').hasMatch(r.group(2)!);
      final gap = isHour ? Duration(hours: n) : Duration(minutes: n);
      if (gap >= const Duration(hours: 24)) {
        return ClockCmd(
            'Alarm sirf 24 ghante ke andar lag sakta hai.', () async {});
      }
      final at = DateTime.now().add(gap);
      return _setAlarm(at.hour, at.minute);
    }

    final m = RegExp(
            r'(\d{1,2})(?:\s*[:.]\s*(\d{2}))?\s*(?:baje|बजे|am|pm|a\.m|p\.m)?')
        .firstMatch(t);
    if (m == null) return null;

    int h = int.parse(m.group(1)!);
    final min = m.group(2) != null ? int.parse(m.group(2)!) : 0;
    if (h > 23 || min > 59) return null;

    final pm = RegExp(r'\bp\.?m\b').hasMatch(t);
    final am = RegExp(r'\ba\.?m\b').hasMatch(t);
    final subah =
        t.contains('subah') || t.contains('सुबह') || t.contains('morning');
    final dopahar =
        t.contains('dopahar') || t.contains('दोपहर') || t.contains('afternoon');
    final shaam =
        t.contains('shaam') || t.contains('शाम') || t.contains('evening');
    final raat = t.contains('raat') || t.contains('रात') || t.contains('night');

    if (h <= 12) {
      if (pm || shaam || dopahar) {
        if (h < 12) h += 12;
      } else if (raat) {
        if (h == 12) {
          h = 0;
        } else if (h >= 6) {
          h += 12;
        }
      } else if ((am || subah) && h == 12) {
        h = 0;
      }
    }

    return _setAlarm(h, min);
  }

  static ClockCmd _setAlarm(int h, int min) {
    final hh = _two(h);
    final mm = _two(min);

    return ClockCmd('Theek hai, $hh:$mm baje ka alarm laga raha hoon.',
        () async {
      await AndroidIntent(
        action: 'android.intent.action.SET_ALARM',
        arguments: <String, dynamic>{
          'android.intent.extra.alarm.HOUR': h,
          'android.intent.extra.alarm.MINUTES': min,
          'android.intent.extra.alarm.MESSAGE': 'VEDANT AI alarm',
          'android.intent.extra.alarm.SKIP_UI': true,
        },
      ).launch();
    });
  }
}
