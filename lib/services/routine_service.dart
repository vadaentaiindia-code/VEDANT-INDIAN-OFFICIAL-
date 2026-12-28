import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'clock_service.dart';
import 'phone_service.dart';
import 'quick_commands.dart';
import 'screen_service.dart';
import 'social_service.dart';

/// "youtube kholo phir search dabao phir arijit likho" jaise kai step wale kaam.
/// Har step phone par hi samjha jaata hai; ek bhi samajh na aaye to null.
class RoutineService {
  static String? _problem;

  // Stop, mic ya bubble dabane par baaki steps ruk jaate hain
  static int _stops = 0;
  static int get mark => _stops;
  static void cancel() => _stops++;
  static bool cancelled(int mark) => mark != _stops;

  static String? takeProblem() {
    final p = _problem;
    _problem = null;
    return p;
  }

  static final _split = RegExp(
      r'\s+(?:(?:aur|और)\s+)?(?:phir|fir|then|uske baad|फिर|उसके बाद)\s+',
      caseSensitive: false);
  static final _open = RegExp(r'\s(kholo|khol do|open karo|खोलो|खोल दो|ओपन करो)$',
      caseSensitive: false);
  static final _type = RegExp(
      r'^(.+?)\s+(?:likho|likh do|type karo|लिखो|लिख दो|टाइप करो)$',
      caseSensitive: false);
  static final _enter =
      RegExp(r'^(enter|एंटर)\s+(dabao|karo|दबाओ|करो)$', caseSensitive: false);

  static RegExp _re(String pattern) => RegExp(pattern, caseSensitive: false);
  static const _word = r'(?:routine|रूटीन|रुटीन)';
  static final _save = _re('^(.+?)\\s+$_word\\s+(?:banao|बनाओ)[\\s:,]+(.+)\$');
  static final _start =
      _re('^(.+?)\\s+$_word\\s+(?:chalao|chalu karo|start karo|चलाओ|चालू करो)\$');
  static final _remove =
      _re('^(.+?)\\s+$_word\\s+(?:hatao|delete karo|हटाओ|डिलीट करो)\$');
  static final _show =
      _re('^(?:(?:meri|मेरी)\\s+)?$_word\\s+(?:dikhao|batao|दिखाओ|बताओ)\$');

  static ClockCmd _say(String reply) => ClockCmd(reply, () async {});

  /// Saved routine (banao, chalao, hatao, dikhao) ya "phir" wala ek baar ka kaam.
  static Future<ClockCmd?> parse(String text) async {
    final t = text
        .trim()
        .replaceFirst(_re(r'^(vedant|jarvis|वेदांत)[\s,]+'), '')
        .replaceAll(RegExp(r'[\s.!?।]+$'), '');

    final save = _save.firstMatch(t);
    final start = _start.firstMatch(t);
    final remove = _remove.firstMatch(t);
    final show = _show.hasMatch(t);
    if (save == null && start == null && remove == null && !show) {
      return _build(t, 2);
    }

    final prefs = await SharedPreferences.getInstance();
    final all = Map<String, String>.from(
        jsonDecode(prefs.getString('routines') ?? '{}') as Map);
    if (show) {
      return _say(all.isEmpty
          ? 'Abhi koi routine nahi hai.'
          : 'Aapki routines: ${all.keys.join(', ')}.');
    }
    final name = (save ?? start ?? remove)![1]!.toLowerCase().trim();
    if (save != null) {
      final body = save[2]!;
      if (await _build(body, 1) == null) {
        return _say('Ye steps samajh nahi aaye. Kaam ke beech "phir" boliye.');
      }
      all[name] = body;
      await prefs.setString('routines', jsonEncode(all));
      return _say('$name routine save ho gayi.');
    }
    final body = all[name];
    if (body == null) return _say('$name naam ki routine nahi mili.');
    if (remove != null) {
      all.remove(name);
      await prefs.setString('routines', jsonEncode(all));
      return _say('$name routine hata di.');
    }
    return await _build(body, 1) ??
        _say('$name routine ab nahi chal sakti, dobara banaiye.');
  }

  static Future<ClockCmd?> _build(String text, int min) async {
    final parts = text
        .split(_split)
        .map((p) => p.replaceAll(RegExp(r'[\s.,!?।]+$'), '').trim())
        .toList();
    if (parts.length < min || parts.length > 6) return null;

    final labels = <String>[];
    final steps = <Future<String> Function()>[];
    Future<String> Function() screen(String action, [String label = '']) =>
        () async => (await ScreenService.run(action, label: label)).say;

    for (final part in parts) {
      final typed = _type.firstMatch(part);
      final move = ScreenService.match(part);
      final tap = ScreenService.tapLabel(part);
      if (_enter.hasMatch(part)) {
        labels.add('enter dabana');
        steps.add(screen('enter'));
      } else if (typed != null) {
        labels.add('"${typed[1]}" likhna');
        steps.add(screen('type', typed[1]!));
      } else if (const ['up', 'down', 'back', 'home'].contains(move)) {
        labels.add(part);
        steps.add(screen(move!));
      } else if (tap != null) {
        labels.add('"$tap" dabana');
        steps.add(screen('tap', tap));
      } else {
        // app kholna, ya torch, volume, gaana jaise phone wale kaam
        final cmd = (_open.hasMatch(part)
                ? await QuickCommands.openApp(part) ?? SocialService.parse(part)
                : null) ??
            PhoneService.parse(part);
        if (cmd == null) return null;
        labels.add(part);
        steps.add(() async {
          await cmd.run();
          // app ko khulne ka waqt
          await Future.delayed(const Duration(milliseconds: 1500));
          return '';
        });
      }
    }

    return ClockCmd(
        'Ye karunga: ${labels.join(', phir ')}. Haan ya cancel bolo.',
        () async {
      final started = mark;
      for (var i = 0; i < steps.length; i++) {
        if (i > 0) await Future.delayed(const Duration(milliseconds: 1500));
        if (cancelled(started)) return;
        final wrong = await steps[i]();
        if (wrong.isNotEmpty) {
          _problem = 'Step ${i + 1} par ruk gaya. $wrong';
          return;
        }
      }
    });
  }
}
