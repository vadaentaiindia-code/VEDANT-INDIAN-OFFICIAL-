import '../models/agents.dart';
import 'clock_service.dart';

/// "Friday ko bulao" jaisa hukm.
class AgentCall {
  final Agent agent;

  /// Sirf "hey Friday" (bina "bulao" ke).
  final bool hello;

  /// "... aur torch jalao" wala baaki kaam.
  final String rest;
  const AgentCall(this.agent, {this.hello = false, this.rest = ''});
}

/// Type ya AI se agent badalne ka hukm. Voice wala raasta ise khud sambhalta hai.
class SwitchCmd extends ClockCmd {
  final Agent agent;
  final ClockCmd? then;
  SwitchCmd(this.agent, {this.then})
      : super('${agent.name} ko bula raha hoon.', () async {
          await AgentTeam.onSwitch?.call(agent, '');
          await then?.run();
        });
}

/// Saare agents ek team hain: naam, kaam aur har ek ka apna intro.
class AgentTeam {
  /// Screen wala hissa yahan apna intro dikhane wala kaam jodta hai.
  static Future<void> Function(Agent agent, String heard)? onSwitch;

  static const _names = <String, List<String>>{
    'vedant': ['vedant', 'vedanta', 'वेदांत', 'वेदान्त', 'वेदांता'],
    'meera': ['meera', 'mira', 'मीरा'],
    'jarvis': ['jarvis', 'jarvas', 'jarvish', 'जार्विस', 'जारविस', 'जर्विस'],
    'friday': ['friday', 'फ्राइडे', 'फ्राईडे', 'फ्रायडे'],
    'vision': ['vision', 'विजन'],
    'ultron': ['ultron', 'altron', 'अल्ट्रॉन', 'अल्ट्रोन', 'अलट्रॉन'],
    'karen': ['karen', 'कैरन', 'कैरेन', 'करेन'],
    'guru': ['guru', 'गुरु', 'गुरू'],
    'arya': ['arya', 'aarya', 'आर्या', 'आर्य'],
    'doom': ['doom', 'डूम'],
    'venom': ['venom', 'वेनम', 'वेनोम', 'वेनॉम'],
    'deadpool': ['deadpool', 'dead pool', 'डेडपूल', 'डेड पूल'],
  };

  /// Har agent kya karta hai (AI ko aur intro screen ke liye).
  static const _about = <String, String>{
    'vedant': 'the main all-round personal assistant, warm and clear',
    'meera': 'a caring, cheerful friend with a sweet voice',
    'jarvis': 'a calm, witty butler who calls the user "sir"',
    'friday': 'a quick, lively helper who calls the user "boss"',
    'vision': 'a gentle, thoughtful one for calm advice and deeper questions',
    'ultron': 'a cold, dramatic character who gets straight to the point',
    'karen': 'an upbeat, super efficient one for quick practical help',
    'guru': 'a patient teacher for studies, explains in simple steps',
    'arya': 'a practical business advisor for small businesses',
    'doom': 'a grand, proud, royal-sounding character',
    'venom': 'a playful, mischievous one who says "hum" and calls the user "dost"',
    'deadpool': 'a fast, funny one who answers first and then jokes',
  };

  static const _intros = <String, String>{
    'vedant':
        'नमस्ते, मैं वेदांत हूँ, आपका अपना assistant। Call, message, alarm या कोई सवाल, बस बोल दीजिए।',
    'meera': 'हाय, मैं मीरा। अच्छा किया जो बुलाया। बताइए, आज आपके लिए क्या करूँ?',
    'jarvis': 'जी सर, Jarvis हाज़िर है। सब कुछ तैयार है, बस हुक्म कीजिए।',
    'friday': 'हाँ बॉस, Friday आ गई! बताइए, पहले कौन सा काम निपटाएँ?',
    'vision': 'नमस्कार, मैं विज़न हूँ। आराम से बताइए, साथ मिलकर सोचेंगे।',
    'ultron': 'मैं Ultron हूँ। घुमा फिराकर मत कहो, सीधे काम बताओ।',
    'karen': 'हाय, मैं Karen! एकदम तैयार हूँ, चलिए फटाफट शुरू करें।',
    'guru': 'नमस्ते, मैं गुरु हूँ। जो समझना हो पूछिए, आसान भाषा में समझाऊँगा।',
    'arya':
        'नमस्ते, मैं आर्या। काम धंधे की कोई भी बात हो, साफ़ साफ़ सलाह दूँगी। बताइए, क्या चल रहा है?',
    'doom': 'तुमने Doom को याद किया है। कहो, क्या चाहिए।',
    'venom': 'हाँ दोस्त, हम आ गए। बताओ, आज हम क्या करें?',
    'deadpool': 'लो जी, Deadpool हाज़िर! काम बताओ, मज़ाक साथ में मुफ़्त मिलेगा।',
  };

  static String intro(Agent a, {bool hindi = true}) => hindi
      ? _intros[a.id] ?? 'नमस्ते, मैं ${a.name} हूँ। बताइए।'
      : 'Hello, I am ${a.name}. How can I help?';

  static final _wakeNames = _names.entries
      .where((e) => e.key != 'vedant') // "Vedant" se agent nahi badalta
      .expand((e) => e.value)
      .map((n) => n.replaceAll('ज', '(?:\u095b|ज\u093c?)'))
      .join('|');
  static final _wake = RegExp(
      '(?<![a-z\u0900-\u097F])(?:hey|hello|hi|ok|okay|हे|हेलो|हैलो|हाय|ओके)'
      '[ ,]+($_wakeNames)(?![a-z\u0900-\u097F])[ ,.!?।]*',
      caseSensitive: false);

  /// "Hey Guru ..." jaisi pukaar: kaunsa agent, aur uske baad ki baat.
  /// [anywhere] na ho to pukaar vaakya ke shuru me honi chahiye.
  static AgentCall? wake(String text, {bool anywhere = false}) {
    final m = _wake.firstMatch(text);
    if (m == null) return null;
    if (!anywhere && text.substring(0, m.start).trim().isNotEmpty) return null;
    final name = m.group(1)!;
    var rest = text.substring(m.end).trim();
    // mic kabhi naam dobara likh deta hai
    if (rest.toLowerCase().startsWith('${name.toLowerCase()} ')) {
      rest = rest.substring(name.length).trim();
    }
    return AgentCall(find(name)!, hello: true, rest: rest);
  }

  /// AI ko poori team ki jaankari.
  static String roster(Agent me) {
    final others = [
      for (final a in kAgents)
        if (a.id != me.id) '${a.name} (${_about[a.id] ?? a.tagline})'
    ].join('; ');
    return 'You belong to a team of assistants inside the VEDANT AI app and you know all of them: $others. '
        'When the user asks about a teammate, tell them warmly in your own speaking style what that teammate is like and is good at. '
        'Never pretend to be a teammate. The user can bring one by saying its name, for example "Friday ko bulao".';
  }

  /// AI ke bataye naam se agent.
  static Agent? find(String name) {
    final n = _clean(name);
    for (final e in _names.entries) {
      if (e.value.any((v) => _clean(v) == n)) return agentById(e.key);
    }
    return null;
  }

  // nukta hata do, taaki "विज़न" aur "विजन" ek hi hon
  static String _clean(String s) => s
      .toLowerCase()
      .replaceAll('\u095b', '\u091c')
      .replaceAll('\u093c', '')
      .replaceAll(RegExp('[,.!?।"\']'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static final _anyName =
      _names.values.expand((v) => v).map(_clean).join('|');

  static const _lead =
      r'(?:(?:hey|hello|hi|ok|okay|accha|acha|achha|zara|jara|please|mujhe|ab|abhi|yaar|'
      r'हे|हेलो|ओके|अच्छा|जरा|मुझे|अब|अभी) )*';
  static const _to =
      r'(?: (?:ko|ji|agent|ai|bhai|wapas|vapas|को|जी|एजेंट|भाई|वापस))*';
  static const _verb = r'(?:bulao|bulaao|bulaiye|bulaiyega|bulana|bula(?: ?(?:do|dijiye|lo))|'
      r'lao|le aao|le ao|aao|aa ?jao|se (?:baat|bat) (?:karao|karwao|kara ?do|karwa ?do|karni hai|karna hai)|'
      r'chahiye|बुलाओ|बुलाइए|बुलाइये|बुलाना|बुला(?: ?(?:दो|दीजिए|दीजिये|लो))|'
      r'लाओ|ले आओ|आओ|आ ?जाओ|से बात (?:कराओ|करवाओ|करा ?दो|करवा ?दो|करनी है|करना है)|चाहिए)';
  static const _tail = r'(?: (?:na|please|yaar|ji|zara|abhi|ना|यार|जी|अभी))*';
  static const _more = r'(?: (?:aur|phir|fir|और|फिर) (.+))?';

  // lead me doosre agent ka naam bhi ho sakta hai: "vedant friday ko bulao"
  static final _call = RegExp(
      '^$_lead(?:(?:$_anyName) )?($_anyName)$_to (?:$_verb)$_tail$_more\$');
  static final _switch = RegExp(
      '^$_lead(?:(?:$_anyName) )?(?:switch to|change to) ($_anyName)$_tail$_more\$');
  static final _hello = RegExp(
      '^(?:hey|hello|hi|ok|okay|namaste|हे|हेलो|हैलो|हाय|ओके|नमस्ते) ($_anyName)\$');

  /// Kisi agent ko bulaya gaya ho to wahi, warna null.
  static AgentCall? match(String text) {
    final t = _clean(text);
    if (t.isEmpty) return null;
    for (final re in [_call, _switch]) {
      final m = re.firstMatch(t);
      if (m != null) {
        return AgentCall(find(m.group(1)!)!, rest: m.group(2) ?? '');
      }
    }
    final h = _hello.firstMatch(t);
    if (h == null) return null;
    final a = find(h.group(1)!)!;
    // "hey Vedant" har agent ko jagane wala aam shabd hai
    return a.id == 'vedant' ? null : AgentCall(a, hello: true);
  }
}
