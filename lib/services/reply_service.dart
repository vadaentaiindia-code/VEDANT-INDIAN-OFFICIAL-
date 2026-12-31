import 'package:flutter/services.dart';

import 'clock_service.dart';
import 'social_service.dart';

class ReplyRequest {
  final String name, message, app;
  const ReplyRequest(this.name, this.message, {this.app = ''});
}

/// Aaye hue message (WhatsApp, SMS, Telegram...) ka bolkar jawab.
/// Jawab notification ke "Reply" button se jaata hai, app kholna nahi padta.
class ReplyService {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _reply = r'(?:reply|रिप्लाई|रिप्लाय|jawab|jawaab|जवाब|जबाब)';
  static const _do =
      r'(?:(?:me|mein|में)\s+)?(?:de\s?do|dedo|dijiye|dena|do|de|kar\s?do|kar\s?dena|kardo|karo|kijiye|bhej\s?do|bhejo|likho|bolo|boliye|दे\s?दो|दीजिए|दीजिये|देना|दो|दे|कर\s?दो|कर\s?देना|करो|कीजिए|कीजिये|भेज\s?दो|भेजो|लिखो|बोलो|बोलिए)';

  static RegExp _re(String p) =>
      RegExp(p, caseSensitive: false, dotAll: true);

  static final _named = <RegExp>[
    _re('^(.*?)\\s*(?:ke|के)\\s+(?:message|msg|मैसेज)\\s+(?:ka|का)\\s+$_reply\\s+$_do(?=[\\s,.!?।]|\$)(.*)\$'),
    _re('^(.*?)\\s*(?:(?<=\\s)ko|(?<=\\s)को)\\s+$_reply\\s+$_do(?=[\\s,.!?।]|\$)(.*)\$'),
    _re(r'^\s*reply\s+to\s+(\S+?)[\s,:]+(?:saying\s+|that\s+)?(.+)$'),
  ];
  static final _unnamed = _re(
      '^\\s*(?:(?:isko|ise|usko|use|इसको|इसे|उसको|उसे)\\s+$_reply|(?:reply|रिप्लाई|रिप्लाय))\\s+$_do(?=[\\s,.!?।]|\$)(.*)\$');

  static const _drop = {
    'vedant', 'jarvis', 'friday', 'meera', 'वेदांत', 'जार्विस', 'मीरा', 'please',
    'ab', 'अब', 'ji', 'जी', 'par', 'pe', 'पर', 'पे', 'message', 'msg', 'मैसेज',
  };
  static const _whatsapp = {'whatsapp', 'व्हाट्सएप', 'वॉट्सऐप', 'व्हाट्सऐप', 'वाट्सएप'};
  // "mujhe jawab do" message ka reply nahi hai
  static const _notName = {
    'mujhe', 'मुझे', 'mere', 'मेरे', 'hame', 'humein', 'हमें', 'tum', 'aap', 'तुम', 'आप',
    // "torch jalao phir ... ko reply karo" kai step wala hukm hai
    'phir', 'fir', 'फिर', 'then',
  };
  static const _same = {'is', 'us', 'isko', 'usko', 'ise', 'use', 'इस', 'उस', 'इसको', 'उसको', 'इसे', 'उसे'};

  // "reply mat karo" ya "reply kaise karu" hukm nahi hai
  static final _notMessage = _re(
      r'^(?:(?:mat|nahi|मत|नहीं)\s+(?:karo|karna|do|dena|करो|करना|दो|देना)|(?:kaise|कैसे)\s+(?:kar|कर))');

  /// Jawab dene ka hukm ho to naam aur message, warna null.
  static ReplyRequest? match(String text) {
    final t = text.trim();
    String? rawName, rawMessage;
    for (final re in _named) {
      final m = re.firstMatch(t);
      if (m != null) {
        rawName = m.group(1);
        rawMessage = m.group(2);
        break;
      }
    }
    if (rawName == null) {
      final m = _unnamed.firstMatch(t);
      if (m == null) return null;
      rawName = '';
      rawMessage = m.group(1);
    }

    var app = '';
    final words = <String>[];
    for (final w in rawName.toLowerCase().split(RegExp(r'[\s,.!?।]+'))) {
      if (w.isEmpty || _drop.contains(w) || _same.contains(w)) continue;
      if (_whatsapp.contains(w)) {
        app = 'whatsapp';
        continue;
      }
      if (_notName.contains(w)) return null;
      words.add(w);
    }
    if (words.length > 4) return null;

    var message = (rawMessage ?? '').replaceFirst(RegExp(r'^[\s,.:\-]+'), '');
    message = SocialService.cleanMessage(message);
    if (_notMessage.hasMatch(message)) return null;
    return ReplyRequest(words.join(' '), message, app: app);
  }

  static ContactCmd? parse(String text) {
    final r = match(text);
    return r == null ? null : command(r.name, r.message, app: r.app);
  }

  static ClockCmd _say(String why) => ClockCmd(why, () async {});

  /// Sawaal ("... bhejun?") banata hai; bhejna "haan" ke baad hi hota hai.
  static ContactCmd command(String name, String message, {String app = ''}) =>
      ContactCmd(() async {
        if (message.isEmpty) {
          return _say(
              'Kya reply bhejna hai? Aise boliye: "Ravi ko reply karo, main aa raha hoon".');
        }
        Map<String, dynamic>? r;
        try {
          r = await _ch.invokeMapMethod<String, dynamic>('replyList');
        } catch (_) {}
        final status = r?['status'];
        if (status == 'off') {
          return _say(
              'Pehle Settings me "Notification padhna" chalu kijiye.');
        }
        if (status == 'locked') {
          return _say('Pehle phone unlock kijiye.');
        }
        if (status == 'wait') {
          return _say('Ek second, dobara boliye.');
        }
        if (status != 'ok') {
          return _say(
              'Is app me reply abhi nahi juda. Nayi build install kijiye.');
        }

        final chats = [
          for (final c in (r?['items'] as List? ?? const []))
            if (c is Map &&
                (app.isEmpty || '${c['app']}'.toLowerCase().contains(app)))
              c
        ];
        var found = chats;
        if (name.isNotEmpty) {
          var best = 1; // 0 score wale chhod do
          found = [];
          for (final c in chats) {
            final score = SocialService.nameScore(name, '${c['name']}');
            if (score > best) {
              best = score;
              found = [c];
            } else if (score == best) {
              found.add(c);
            }
          }
        }
        if (found.isEmpty) {
          return _say(name.isEmpty
              ? 'Abhi koi aisa message notification nahi hai jiska reply ho sake.'
              : '$name ka koi naya message notification nahi hai, isliye reply nahi ho sakta. Naya message bhejna ho to "$name ko WhatsApp message likho ..." boliye.');
        }
        final names = {for (final c in found) '${c['name']}'};
        if (name.isNotEmpty && names.length > 1) {
          return _say(
              'Kai chat mile: ${names.take(3).join(', ')}. Poora naam boliye.');
        }

        // list naye se purane hai
        final chat = found.first;
        final who = chat['group'] == true
            ? '"${chat['name']}" group me'
            : '${chat['name']} ko';
        return ClockCmd(
            '$who ${chat['app']} par "$message" reply bhejun? Haan ya cancel bolo.',
            () async {
          String? sent;
          try {
            sent = await _ch.invokeMethod<String>('replySend', {
              'key': '${chat['key']}',
              'name': '${chat['name']}',
              'text': message,
            });
          } catch (_) {}
          SocialService.report(sent == 'ok'
              ? 'Reply bhej diya.'
              : sent == 'gone'
                  ? 'Wo message notification ab nahi hai, isliye reply nahi gaya.'
                  : sent == 'locked'
                      ? 'Phone lock hai, isliye reply nahi gaya.'
                      : 'Reply nahi gaya. App kholkar bhej dijiye.');
        });
      });
}
