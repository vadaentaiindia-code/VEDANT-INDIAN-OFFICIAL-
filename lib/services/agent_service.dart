import 'package:url_launcher/url_launcher.dart';
import 'app_launcher.dart';
import 'clock_service.dart';
import 'command_service.dart';
import 'info_service.dart';
import 'phone_service.dart';
import 'quick_commands.dart';
import 'reminder_service.dart';
import 'social_service.dart';

/// AI agent: Gemini tay karta hai kaunse kaam karne hain, ye class unhe chalati hai.
class AgentService {
  static final _joiner = RegExp(
      r'(^|\s)(aur|phir|fir|uske baad|and then|and|then|और|फिर|उसके बाद)(?=\s)');
  static final _body = RegExp(r'message|msg|मैसेज|likho|लिखो');

  /// "torch on karo aur timer lagao" jaise ek se zyada kaam.
  static bool isCompound(String text) {
    final t = text.toLowerCase();
    if (t.contains('yaad') || t.contains('याद')) return false;
    final m = _body.firstMatch(t);
    // message ke baad wala "aur" message ka hissa hai
    return _joiner.hasMatch(m == null ? t : t.substring(0, m.start));
  }

  static String rules() {
    final n = DateTime.now();
    final hh = n.hour.toString().padLeft(2, '0');
    final mm = n.minute.toString().padLeft(2, '0');
    const week = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
      'Sunday',
    ];
    return 'You can control this Android phone with the provided tools. '
        'Current local time is $hh:$mm (24-hour), date ${n.year}-${n.month}-${n.day}, ${week[n.weekday - 1]}. '
        'For "remind me" requests use set_reminder; if the date or time is missing, ask for it. '
        'For battery, time, date, storage or saved reminders use phone_info. '
        'When the user asks you to remember a fact about them use save_memory, to forget one use delete_memory. '
        'When the user asks for a phone action, call the tools, one call per action, in the order asked. '
        'Never say that you did something unless you call the tool for it. '
        'Call or message only when the user clearly asks. If a name or message is missing, ask for it. '
        'For questions and chat, just answer without tools.';
  }

  static Map<String, dynamic> _tool(String name, String description,
          Map<String, dynamic> props, [List<String>? required]) =>
      {
        'name': name,
        'description': description,
        'parameters': {
          'type': 'object',
          'properties': props,
          'required': required ?? props.keys.toList(),
        },
      };

  static Map<String, dynamic> _str(String d) =>
      {'type': 'string', 'description': d};
  static Map<String, dynamic> _int(String d) =>
      {'type': 'integer', 'description': d};
  static Map<String, dynamic> _enum(List<String> v) =>
      {'type': 'string', 'enum': v};

  static const _settingsPages = {
    'bluetooth': 'bluetooth',
    'wifi': 'wifi',
    'airplane': 'airplane',
    'location': 'location',
    'display': 'brightness',
    'battery': 'battery saver',
    'sound': 'sound settings',
    'storage': 'storage',
    'nfc': 'nfc',
    'apps': 'app settings',
  };

  static const _mediaActions = {
    'play': 'gaana chalao',
    'pause': 'gaana pause karo',
    'next': 'agla gaana',
    'previous': 'pichla gaana',
  };

  static List<Map<String, dynamic>> get tools => [
        _tool('call_contact', 'Phone call to a saved contact.',
            {'name': _str('Contact name as the user said it')}),
        _tool('whatsapp_message', 'Send a WhatsApp message to a saved contact.', {
          'name': _str('Contact name as the user said it'),
          'message': _str('Only the text to send'),
        }),
        _tool(
            'set_alarm',
            'Set an alarm within the next 24 hours.',
            {'hour': _int('0-23'), 'minute': _int('0-59')}),
        _tool('set_reminder', 'Remind the user of something on any future date.', {
          'title': _str('What to remind, short'),
          'date': _str('YYYY-MM-DD'),
          'time': _str('HH:MM, 24-hour'),
        }),
        _tool('cancel_reminder', 'Delete saved reminders.', {
          'title': _str('Words from the reminder title, or "all"'),
        }),
        _tool('phone_info', 'Read information from this phone.', {
          'what': _enum(['battery', 'time', 'date', 'storage', 'reminders'])
        }),
        _tool('set_timer', 'Start a countdown timer.',
            {'seconds': _int('Total seconds')}),
        _tool('torch', 'Turn the flashlight on or off.', {
          'on': {'type': 'boolean'}
        }),
        _tool('media_control', 'Control the music that is playing.',
            {'action': _enum(_mediaActions.keys.toList())}),
        _tool('set_volume', 'Set media volume.',
            {'percent': _int('0-100')}),
        _tool('open_settings', 'Open a phone settings page.',
            {'page': _enum(_settingsPages.keys.toList())}),
        _tool('open_app', 'Open any app installed on the phone.', {
          'app': _str(
              'App name in English as shown on the phone, e.g. calculator, youtube, camera')
        }),
        _tool(
            'play_music',
            'Play a song, artist or music. Use this whenever the user wants to hear something.',
            {'query': _str('Song or artist words, empty to resume music')},
            const []),
        _tool(
            'youtube_search',
            'Only show YouTube search results, when the user asks to search or find a video.',
            {'query': _str('Search words')}),
        _tool(
            'maps_search',
            'Show nearby places or a destination on Google Maps.',
            {'query': _str('Place to search')}),
        _tool(
            'save_memory',
            'Remember a lasting fact about the user. Only when the user asks to remember it. '
                'Not for reminders with a date or time. Never save passwords, PINs, OTPs or card numbers.',
            {'text': _str('The fact, short, in the words of the user')}),
        _tool('delete_memory', 'Forget a saved fact about the user.',
            {'text': _str('Words copied from the saved fact, or "all"')}),
      ];

  static final _memoryWords = RegExp(
      r'yaad\s+(rakh|kar)|याद\s+(रख|कर)|\bremember\b|bhool\s+ja|bhul\s+ja|भूल\s+जा|\bforget\b',
      caseSensitive: false);

  /// "yaad rakhna" / "bhool jao" wale vakya seedhe AI ke paas jaate hain.
  static bool isMemory(String text) => _memoryWords.hasMatch(text);

  static List<String> findMemories(List<String> all, String query) {
    final q = query.trim().toLowerCase();
    if (q == 'all') return List.of(all);
    final words = q
        .split(RegExp(r'[\s,.!?।]+'))
        .where((w) => w.length > 1)
        .toList();
    if (words.isEmpty) return [];
    return [
      for (final m in all)
        if (words.every(m.toLowerCase().contains)) m
    ];
  }

  static const _builtIn = [
    'youtube', 'whatsapp', 'instagram', 'facebook', 'maps', 'camera', 'gmail',
    'dialer',
  ];

  /// Galti se "haan" na samjha jaaye: sirf chhota, saaf jawab.
  static bool? yesNo(String text) {
    const yes = {
      'haan', 'han', 'ha', 'yes', 'ok', 'okay', 'bhejo', 'kardo', 'theek',
      'हाँ', 'हां', 'हा', 'ठीक', 'भेजो', 'करदो', 'bilkul', 'sure', 'बिल्कुल',
    };
    const filler = {
      'ji', 'kar', 'karo', 'do', 'de', 'bhej', 'hai', 'जी', 'कर', 'करो', 'दो',
      'दे', 'भेज', 'है', 'call', 'lagao', 'laga', 'please', 'कॉल', 'लगाओ', 'लगा',
    };
    const no = {
      'cancel', 'nahi', 'nahin', 'no', 'mat', 'रद्द', 'नहीं', 'कैंसल', 'मत',
    };
    final words = text
        .toLowerCase()
        .split(RegExp(r'[\s,.!?।]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty || words.length > 5) return null;
    if (words.any(no.contains)) return false;
    if (words.any(yes.contains) &&
        words.every((w) => yes.contains(w) || filler.contains(w))) {
      return true;
    }
    return null;
  }

  static Future<ClockCmd> build(List<Map<String, dynamic>> calls,
      {List<String> memories = const [],
      void Function(String)? remember,
      void Function(String)? forget}) async {
    // pehle chupchaap wale kaam, fir alarm/timer, aakhir me ek screen badalne wala
    final quiet = <_Step>[];
    final clock = <_Step>[];
    final screen = <_Step>[];
    final problems = <String>[];
    final answers = <String>[];
    var confirm = false;

    void add(List<_Step> list, String label, ClockCmd? cmd) {
      if (cmd == null) {
        problems.add('$label abhi nahi ho sakta.');
      } else {
        list.add(_Step(label, cmd));
      }
    }

    for (final c in calls.take(5)) {
      final a = c['args'] is Map ? c['args'] as Map : const {};
      String s(String k) => (a[k] ?? '').toString().trim();
      int? i(String k) => a[k] is num ? (a[k] as num).toInt() : int.tryParse(s(k));

      switch (c['name']) {
        case 'call_contact':
          if (s('name').isEmpty) break;
          confirm = true;
          add(screen, '${s('name')} ko call',
              SocialService.callContact(s('name')));
          break;
        case 'whatsapp_message':
          if (s('name').isEmpty || s('message').isEmpty) break;
          confirm = true;
          add(screen, '${s('name')} ko WhatsApp message "${s('message')}"',
              SocialService.whatsappTo(s('name'), s('message')));
          break;
        case 'set_alarm':
          final h = i('hour'), m = i('minute') ?? 0;
          if (h == null || h < 0 || h > 23 || m < 0 || m > 59) break;
          add(clock, '$h:${m.toString().padLeft(2, '0')} ka alarm',
              ClockService.alarmAt(h, m));
          break;
        case 'set_reminder':
          final title = s('title');
          final at = DateTime.tryParse('${s('date')} ${s('time')}');
          if (title.isEmpty || at == null) break;
          if (!at.isAfter(DateTime.now())) {
            problems.add('"$title" ka time nikal gaya hai.');
            break;
          }
          add(quiet, '${ReminderService.when(at)} "$title" yaad dilana',
              ClockCmd('', () => ReminderService.add(at, title)));
          break;
        case 'cancel_reminder':
          final q = s('title').toLowerCase();
          if (q.isEmpty) break;
          final found = [
            for (final r in await ReminderService.list())
              if (q == 'all' || r.title.toLowerCase().contains(q)) r
          ];
          if (found.isEmpty) {
            problems.add('Aisa koi reminder nahi mila.');
            break;
          }
          confirm = true;
          add(
              quiet,
              '${found.length} reminder hatana (${found.map((r) => r.title).take(3).join(', ')})',
              ClockCmd('', () async {
                for (final r in found) {
                  await ReminderService.remove(r.id);
                }
              }));
          break;
        case 'phone_info':
          answers.add(await InfoService.read(s('what')));
          break;
        case 'set_timer':
          final sec = i('seconds');
          if (sec == null || sec <= 0 || sec > 86400) break;
          final label = sec % 60 == 0 ? '${sec ~/ 60} minute' : '$sec second';
          add(clock, '$label ka timer', ClockService.timerFor(sec));
          break;
        case 'torch':
          final on = a['on'] != false;
          add(quiet, on ? 'torch on' : 'torch band',
              PhoneService.parse(on ? 'torch on' : 'torch off'));
          break;
        case 'media_control':
          final phrase = _mediaActions[s('action')];
          if (phrase == null) break;
          add(quiet, 'gaana ${s('action')}', PhoneService.parse(phrase));
          break;
        case 'set_volume':
          final p = i('percent');
          if (p == null) break;
          final v = p.clamp(0, 100);
          add(quiet, 'volume $v percent', PhoneService.parse('volume $v'));
          break;
        case 'open_settings':
          final phrase = _settingsPages[s('page')];
          if (phrase == null) break;
          add(screen, '${s('page')} settings', PhoneService.parse(phrase));
          break;
        case 'open_app':
          final asked = s('app');
          final app = asked.toLowerCase();
          if (app.isEmpty) break;
          if (_builtIn.contains(app)) {
            final ClockCmd? cmd;
            if (app == 'camera') {
              cmd = PhoneService.parse('camera kholo');
            } else if (const ['maps', 'gmail', 'dialer'].contains(app)) {
              final v = CommandService.parse('$app kholo', hindi: false);
              cmd = v == null ? null : ClockCmd(v.reply, v.run);
            } else {
              cmd = SocialService.parse('$app kholo');
            }
            add(screen, '$app kholna', cmd);
          } else {
            final found = AppLauncher.match(await AppLauncher.list(), asked);
            if (found == null) {
              problems.add('$asked app phone me nahi mila.');
            } else {
              add(screen, '${found.label} kholna',
                  ClockCmd('', () => AppLauncher.open(found.package)));
            }
          }
          break;
        case 'play_music':
          final q = s('query');
          add(screen, q.isEmpty ? 'gaana chalana' : '"$q" chalana',
              q.isEmpty ? QuickCommands.resume() : QuickCommands.playSong(q));
          break;
        case 'youtube_search':
          if (s('query').isEmpty) break;
          add(screen, 'YouTube par "${s('query')}"',
              SocialService.youtubeSearch(s('query')));
          break;
        case 'save_memory':
          final fact = s('text');
          if (fact.isEmpty || remember == null) break;
          remember(fact);
          answers.add('Theek hai, yaad rakh liya: $fact.');
          break;
        case 'delete_memory':
          final q = s('text');
          if (q.isEmpty) break;
          final found = findMemories(memories, q);
          if (found.isEmpty || forget == null) {
            problems.add('Aisi koi yaad nahi mili.');
            break;
          }
          confirm = true;
          add(
              quiet,
              '${found.length} yaad mitana (${found.take(3).join(', ')})',
              ClockCmd('', () async {
                for (final m in found) {
                  forget(m);
                }
              }));
          break;
        case 'maps_search':
          final q = s('query');
          if (q.isEmpty) break;
          add(screen, 'Maps par "$q"', ClockCmd('', () async {
            try {
              await launchUrl(
                  Uri.parse('geo:0,0?q=${Uri.encodeComponent(q)}'),
                  mode: LaunchMode.externalApplication);
            } catch (_) {}
          }));
          break;
      }
    }

    final steps = [...quiet, ...clock, ...screen.take(1)];
    if (screen.length > 1) {
      problems.add('Ek baar me ek hi app khol sakta hoon, baaki baad me boliye.');
    }
    if (steps.isEmpty) {
      final said = [...answers, ...problems];
      return ClockCmd(
          said.isEmpty
              ? 'Ye kaam samajh nahi aaya, dobara boliye.'
              : said.join(' '),
          () async {});
    }

    final list = steps.map((s) => s.label).join(', ');
    final reply = [
      ...answers,
      confirm ? 'Ye karunga: $list.' : 'Theek hai: $list.',
      ...problems,
      if (confirm) 'Haan ya cancel bolo.',
    ].join(' ');

    return ClockCmd(reply, () async {
      for (var n = 0; n < steps.length; n++) {
        if (n > 0) await Future.delayed(const Duration(milliseconds: 1200));
        try {
          await steps[n].cmd.run();
        } catch (_) {}
      }
    });
  }
}

class _Step {
  final String label;
  final ClockCmd cmd;
  _Step(this.label, this.cmd);
}
