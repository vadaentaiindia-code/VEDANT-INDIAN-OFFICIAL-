import 'clock_service.dart';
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

  static Future<ClockCmd?> parse(String text) async {
    final parts = text
        .trim()
        .replaceFirst(
            RegExp(r'^(vedant|jarvis|वेदांत)[\s,]+', caseSensitive: false), '')
        .split(_split)
        .map((p) => p.replaceAll(RegExp(r'[\s.,!?।]+$'), '').trim())
        .toList();
    if (parts.length < 2 || parts.length > 6) return null;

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
      } else if (_open.hasMatch(part)) {
        final cmd =
            await QuickCommands.openApp(part) ?? SocialService.parse(part);
        if (cmd == null) return null;
        labels.add(part);
        steps.add(() async {
          await cmd.run();
          // app ko khulne ka waqt
          await Future.delayed(const Duration(milliseconds: 1500));
          return '';
        });
      } else {
        return null;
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
