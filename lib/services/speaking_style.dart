/// Har agent ka bolne ka andaaz, aur boli hui baat ko samajhne me madad.
class SpeakingStyle {
  final bool female;

  /// Gemini ki awaaz kis andaaz me bole (ye shabd bole nahi jaate).
  final String delivery;

  /// Kaam karte waqt pehle bola jaane wala chhota jawab.
  final List<String> acks;

  /// "Vedant" sunne par kya bole.
  final List<String> greetings;

  /// Venom jaisa: "main" ki jagah "hum".
  final bool we;

  const SpeakingStyle(this.female, this.delivery, this.acks, this.greetings,
      {this.we = false});

  static const _all = <String, SpeakingStyle>{
    'vedant': SpeakingStyle(
      false,
      'warm, natural and friendly Indian conversational tone, like a helpful friend, medium pace',
      ['Ji', 'Bilkul', 'Theek hai', 'Zaroor'],
      ['जी, बताइए।', 'जी, क्या करूँ?', 'हाँ, मैं सुन रहा हूँ।'],
    ),
    'meera': SpeakingStyle(
      true,
      'sweet, warm and caring young Indian woman, gentle smile in the voice, natural pace',
      ['Ji', 'Haan ji', 'Bilkul'],
      ['जी, बताइए।', 'हाँ जी, मैं सुन रही हूँ।', 'बोलिए, मैं हूँ ना।'],
    ),
    'jarvis': SpeakingStyle(
      false,
      'calm, polished and precise, like a courteous butler with dry wit, unhurried',
      ['Ji sir', 'Bilkul sir', 'Jaisa aap kahein, sir'],
      ['जी सर, बताइए।', 'हुक्म कीजिए, सर।', 'आपकी सेवा में हाज़िर हूँ, सर।'],
    ),
    'friday': SpeakingStyle(
      true,
      'cheerful, quick and friendly young woman, lively',
      ['Haan boss', 'Ho jayega boss', 'Ji boss'],
      ['हाँ बॉस, बोलिए।', 'जी बॉस, सुन रही हूँ।', 'बताइए बॉस, क्या करना है?'],
    ),
    'vision': SpeakingStyle(
      false,
      'soft, gentle, thoughtful and slow',
      ['Ji', 'Avashya', 'Theek hai'],
      ['जी, कहिए।', 'मैं सुन रहा हूँ।'],
    ),
    'ultron': SpeakingStyle(
      false,
      'deep, cold, deliberate and dramatic',
      ['Theek hai', 'Jaisi tumhari marzi', 'Ho jayega'],
      ['बोलो।', 'हुक्म दो।', 'सुन रहा हूँ।'],
    ),
    'karen': SpeakingStyle(
      true,
      'upbeat, bright and energetic woman',
      ['Bilkul', 'Haan zaroor', 'Abhi lijiye'],
      ['हाँ, बताइए!', 'जी, सुन रही हूँ।', 'क्या करूँ आपके लिए?'],
    ),
    'guru': SpeakingStyle(
      false,
      'patient, warm and encouraging Indian teacher, clear and unhurried',
      ['Bahut accha', 'Theek hai', 'Chaliye samajhte hain'],
      ['जी, क्या सीखना है?', 'पूछिए, आराम से समझाता हूँ।'],
    ),
    'arya': SpeakingStyle(
      true,
      'confident, friendly and professional Indian woman, medium pace',
      ['Ji', 'Bilkul', 'Dekhte hain'],
      ['जी, बताइए, काम कैसा चल रहा है?', 'हाँ, मैं सुन रही हूँ।'],
    ),
    'doom': SpeakingStyle(
      false,
      'very deep, slow, regal and proud, dramatic pauses',
      ['Theek hai', 'Doom ne sun liya', 'Ho jayega'],
      ['बोलो, Doom सुन रहा है।', 'कहो, क्या चाहिए?'],
    ),
    'venom': SpeakingStyle(
      false,
      'deep, raspy, playful and mischievous',
      ['Haan dost', 'Hum kar dete hain', 'Theek hai dost'],
      ['हाँ दोस्त, हम सुन रहे हैं।', 'बोलो दोस्त, हम तैयार हैं।'],
      we: true,
    ),
    'deadpool': SpeakingStyle(
      false,
      'fast, energetic, cheeky and playful man with comic timing',
      ['Lo ji', 'Arre bilkul', 'Ho gaya samjho'],
      ['हाँ बोलो, Deadpool हाज़िर है!', 'अरे वाह, याद किया? बोलो बोलो।'],
    ),
  };

  static SpeakingStyle of(String agentId) => _all[agentId] ?? _all['vedant']!;

  static int _turn = 0;

  /// Baari baari se, taaki har baar wahi shabd na aayein.
  static String pick(List<String> list) => list[_turn++ % list.length];

  String greeting() => pick(greetings);

  /// AI ko bolne ka tareeka samjhane wale niyam.
  String get promptRules =>
      'How you talk: like a real person in a voice conversation, never like a manual. '
      'Use short, natural, everyday spoken language (easy Hinglish or Hindi when the user does), not formal or bookish words. '
      'Vary how you begin; do not repeat the same opening. '
      '${we ? 'Speak about yourself as "hum" with plural verb forms (for example "hum kar rahe hain, hum batayenge"), never "main". ' : 'Speak about yourself with ${female ? 'female' : 'male'} verb forms (for example "${female ? 'kar rahi hoon, bataungi' : 'kar raha hoon, bataunga'}"). '}'
      'This is a live back and forth talk: first react to what the user just said, remember what was said earlier, '
      'and when it fits end with one short follow-up question so the talk keeps going. '
      'If you did not understand, ask one short question.';

  /// Phone ke kaam wale jawab ko bolchaal wala banata hai.
  String speak(String reply) {
    final colon = reply.indexOf(': ');
    final head = colon < 0 ? reply : reply.substring(0, colon);
    // pehla vakya kaam wala ho tabhi aage "Ji" jodo (lambe update me nahi)
    final first = head.split(RegExp(r'[.!।](?:\s|$)')).first;
    final action = head.startsWith('Theek hai') ||
        head.startsWith('Ye karunga') ||
        first.contains('raha hoon') ||
        first.contains('रहा हूँ');

    var s = _outside(reply, (part) => _gender(_clock(part)));
    if (!action) return s;
    s = s.replaceFirst(RegExp(r'^(Theek hai|ठीक है)[,.]\s*'), '');
    if (s.isEmpty) return reply;
    return '${pick(acks)}. ${s[0].toUpperCase()}${s.substring(1)}';
  }

  /// App ke likhe jawab ko is agent ki boli me karta hai.
  String inCharacter(String text) => _outside(text, _gender);

  /// User ka message, yaad ya reminder ka title jaisa hai waisa hi rahe:
  /// ": " ke baad ka aur "..." ke andar ka hissa nahi badalta.
  static String _outside(String s, String Function(String) change) {
    final colon = s.indexOf(': ');
    final head = colon < 0 ? s : s.substring(0, colon);
    final tail = colon < 0 ? '' : s.substring(colon);
    final parts = head.split('"');
    for (var i = 0; i < parts.length; i += 2) {
      parts[i] = change(parts[i]);
    }
    return parts.join('"') + tail;
  }

  String _gender(String s) {
    if (we) {
      return s
          .replaceAll(RegExp(r'\bMain\b'), 'Hum')
          .replaceAll(RegExp(r'\bmain\b'), 'hum')
          .replaceAll(RegExp(r'\bmujhe\b'), 'humein')
          .replaceAll('raha hoon', 'rahe hain')
          .replaceAll('karunga', 'karenge')
          .replaceAll('dilaunga', 'dilayenge')
          .replaceAll('sunaunga', 'sunayenge')
          .replaceAll('dunga', 'denge')
          .replaceAll('deta hoon', 'dete hain')
          .replaceAll('sakta hoon', 'sakte hain')
          .replaceAll('nahi karta', 'nahi karte')
          .replaceAll('रहा हूँ', 'रहे हैं');
    }
    if (!female) return s;
    return s
        .replaceAll('raha hoon', 'rahi hoon')
        .replaceAll('karunga', 'karungi')
        .replaceAll('dilaunga', 'dilaungi')
        .replaceAll('sunaunga', 'sunaungi')
        .replaceAll('nahi karta', 'nahi karti')
        .replaceAll('dunga', 'dungi')
        .replaceAll('deta hoon', 'deti hoon')
        .replaceAll('sakta', 'sakti')
        .replaceAll('रहा हूँ', 'रही हूँ');
  }

  /// "17:00" ko "shaam 5 baje" bolta hai.
  static String _clock(String s) => s.replaceAllMapped(
        RegExp(r'\b([01]?\d|2[0-3]):([0-5]\d)\b(\s*baje\b)?'),
        (m) {
          final h = int.parse(m.group(1)!);
          final part = h < 4 || h >= 20
              ? 'raat'
              : h < 12
                  ? 'subah'
                  : h < 16
                      ? 'dopahar'
                      : 'shaam';
          final h12 = h % 12 == 0 ? 12 : h % 12;
          final min = m.group(2) == '00' ? '' : ':${m.group(2)}';
          return '$part $h12$min baje';
        },
      );
}

/// Mic se aaye shabdon ko alarm, timer aur volume ke liye seedha karta hai:
/// "saade paanch baje" -> "5:30 baje", "do minute" -> "2 minute".
class Heard {
  static const _numbers = {
    'ek': 1, 'do': 2, 'teen': 3, 'char': 4, 'chaar': 4, 'paanch': 5,
    'panch': 5, 'chhe': 6, 'che': 6, 'chhah': 6, 'saat': 7, 'aath': 8,
    'nau': 9, 'das': 10, 'gyarah': 11, 'barah': 12, 'baarah': 12,
    'pandrah': 15, 'bees': 20, 'pachees': 25, 'tees': 30, 'paintalis': 45,
    'pachas': 50, 'sau': 100,
    'एक': 1, 'दो': 2, 'तीन': 3, 'चार': 4, 'पांच': 5, 'पाँच': 5, 'छह': 6,
    'छः': 6, 'सात': 7, 'आठ': 8, 'नौ': 9, 'दस': 10, 'ग्यारह': 11,
    'बारह': 12, 'पंद्रह': 15, 'बीस': 20, 'पच्चीस': 25, 'तीस': 30,
    'पैंतालीस': 45, 'पचास': 50, 'सौ': 100,
  };

  static const _units =
      r'(?:baje|बजे|minutes?|mins?|minat|मिनट|hours?|ghante|ghanta|घंटे|घंटा|seconds?|सेकंड|percent|परसेंट|प्रतिशत)';
  static const _clockUnit = r'(?:baje|बजे)';
  static const _hourUnit = r'(?:ghante|ghanta|hours?|घंटे|घंटा)';
  static const _saade = r'(?:saade|sade|साढ़े|साढे)';
  static const _sawa = r'(?:sawa|सवा)';
  static const _paune = r'(?:paune|पौने)';
  static const _dedh = r'(?:dedh|derh|डेढ़|डेढ)';
  static const _dhai = r'(?:dhai|ढाई)';
  static const _aadha = r'(?:aadha|adha|aadhe|आधा|आधे)';

  static String numbers(String text) {
    // mic kabhi "ढ़" ek akshar me deta hai, kabhi do me
    var s = text
        .replaceAll('\u095d', '\u0922\u093c')
        .replaceAll('\u095c', '\u0921\u093c');

    String swap(String pattern, String Function(Match m) to) =>
        s.replaceAllMapped(
            RegExp('(^|\\s)$pattern(?=\\s|[,.!?।]|\$)', caseSensitive: false),
            (m) => '${m[1]}${to(m)}');

    s = swap(r'(awaz|aawaz|aawaaz)', (_) => 'awaaz');
    s = swap('आवाज', (_) => 'आवाज़');

    // ginti ke shabd sirf tab badlo jab aage unit ho ("laga do" wala "do" nahi)
    final words = _numbers.keys.join('|');
    s = swap(
        '($words)(?=\\s+$_units(?:\\s|\$))',
        (m) => '${_numbers[m[2]!.toLowerCase()]}');
    s = s.replaceAllMapped(
        RegExp(
            '(^|\\s)($_saade|$_sawa|$_paune)(\\s+)($words)(?=\\s|\$)',
            caseSensitive: false),
        (m) => '${m[1]}${m[2]}${m[3]}${_numbers[m[4]!.toLowerCase()]}');

    s = swap('$_aadha\\s+$_hourUnit', (_) => '30 minute');
    s = swap('$_dedh\\s+$_hourUnit', (_) => '90 minute');
    s = swap('$_dhai\\s+$_hourUnit', (_) => '150 minute');
    s = swap('$_sawa\\s+$_hourUnit', (_) => '75 minute');
    s = swap('$_saade\\s+(\\d+)\\s+$_hourUnit',
        (m) => '${int.parse(m[2]!) * 60 + 30} minute');

    s = swap('$_dedh\\s+$_clockUnit', (_) => '1:30 baje');
    s = swap('$_dhai\\s+$_clockUnit', (_) => '2:30 baje');
    s = swap('$_saade\\s+(\\d{1,2})(?:\\s+$_clockUnit)?',
        (m) => '${m[2]}:30 baje');
    s = swap('$_sawa\\s+(\\d{1,2})(?:\\s+$_clockUnit)?',
        (m) => '${m[2]}:15 baje');
    s = swap('$_paune\\s+(\\d{1,2})(?:\\s+$_clockUnit)?', (m) {
      final h = int.parse(m[2]!) - 1;
      return '${h < 1 ? 12 : h}:45 baje';
    });
    return s;
  }
}
