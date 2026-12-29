import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/services.dart';

class ScreenResult {
  /// Chat me dikhne wala chhota jawab.
  final String shown;

  /// Bolne wala jawab; khaali ho to chup rehna hai.
  final String say;

  /// Screen ka likha. Sirf phone ki awaaz me padha jaata hai, kahin bheja nahi.
  final String content;

  const ScreenResult(this.shown, {this.say = '', this.content = ''});
}

/// Doosre app ki screen: padhna, scroll, back, home (Accessibility se).
class ScreenService {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _names = {'vedant', 'jarvis', 'friday', 'वेदांत', 'जार्विस'};

  // Pura vakya inhi shabdon se bana ho tabhi screen ka hukm maano.
  static const _readWords = {
    'screen', 'स्क्रीन', 'padho', 'padh', 'padhkar', 'padhke', 'kar', 'ke',
    'sunao', 'sunaao', 'batao', 'read', 'the', 'this', 'ye', 'yeh', 'ko',
    'karo', 'do', 'dikh', 'raha', 'hai', 'kya', 'likha', 'पढ़ो', 'पढ़', 'पढ़कर',
    'कर', 'के', 'सुनाओ', 'बताओ', 'ये', 'यह', 'को', 'क्या', 'लिखा', 'है',
    'on', 'my', 'out', 'loud', 'par', 'pe', 'पर', 'पे', 'zara', 'जरा', 'ज़रा',
  };
  static const _scrollWords = {
    'scroll', 'स्क्रॉल', 'स्क्रोल', 'karo', 'करो', 'kar', 'do', 'दो', 'down',
    'up', 'neeche', 'niche', 'nichey', 'upar', 'uper', 'नीचे', 'ऊपर', 'thoda',
    'थोड़ा', 'aur', 'और', 'screen', 'स्क्रीन', 'ko', 'को', 'please', 'zara',
    'जरा', 'ज़रा', 'थोडा', 'ki', 'taraf', 'की', 'तरफ', 'ek', 'baar', 'एक', 'बार',
    'jao', 'जाओ',
  };
  static const _backWords = {
    'peeche', 'piche', 'pichhe', 'पीछे', 'back', 'jao', 'जाओ', 'chalo', 'चलो',
    'karo', 'करो', 'go', 'ek', 'baar', 'एक', 'बार', 'page', 'screen', 'par',
    'pe', 'चले', 'wapas', 'vapas', 'वापस', 'वापिस', 'jaao', 'zara', 'जरा',
  };
  static const _homeWords = {
    'home', 'होम', 'screen', 'स्क्रीन', 'jao', 'जाओ', 'chalo', 'चलो', 'go',
    'to', 'par', 'pe', 'पर', 'पे', 'karo', 'करो', 'ko',
  };

  /// 'notifications', 'read', 'down', 'up', 'back', 'home' ya null.
  static String? match(String text) {
    final w = text
        .toLowerCase()
        .split(RegExp(r'[\s,.!?।]+'))
        .where((x) => x.isNotEmpty && !_names.contains(x))
        .toList();
    if (w.isEmpty) return null;
    bool only(Set<String> allowed) => w.every(allowed.contains);
    bool any(List<String> keys) => w.any(keys.contains);

    if (w.length <= 7 &&
        any(['notification', 'notifications', 'नोटिफिकेशन', 'नोटिफिकेशंस']) &&
        any([
          'padho', 'padh', 'sunao', 'sunaao', 'batao', 'read', 'check', 'पढ़ो',
          'पढ़', 'सुनाओ', 'बताओ', 'चेक',
        ]) &&
        !w.any(_notTap.difference({'kya', 'क्या'}).contains)) {
      return 'notifications';
    }
    if (w.length <= 6 &&
        any(['orb', 'ऑर्ब', 'bubble', 'बबल']) &&
        !w.any(_notTap.contains)) {
      if (any(['band', 'बंद', 'hatao', 'हटाओ', 'off', 'ऑफ'])) return 'orb_off';
      if (any(['chalu', 'चालू', 'on', 'ऑन', 'dikhao', 'दिखाओ', 'lagao', 'लगाओ'])) {
        return 'orb_on';
      }
    }
    if (only(_readWords) &&
        any(['screen', 'स्क्रीन']) &&
        any([
          'padho', 'padh', 'padhkar', 'padhke', 'read', 'sunao', 'sunaao',
          'likha', 'पढ़ो', 'पढ़', 'पढ़कर', 'सुनाओ', 'लिखा',
        ])) {
      return 'read';
    }
    // "neeche karo" / "upar jao" bhi scroll hi hai
    if (only(_scrollWords) &&
        (any(['scroll', 'स्क्रॉल', 'स्क्रोल']) ||
            (any(['neeche', 'niche', 'nichey', 'नीचे', 'upar', 'uper', 'ऊपर']) &&
                any(['karo', 'करो', 'jao', 'जाओ'])))) {
      return any(['up', 'upar', 'uper', 'ऊपर']) ? 'up' : 'down';
    }
    if (only(_backWords) &&
        any([
          'peeche', 'piche', 'pichhe', 'पीछे', 'back', 'wapas', 'vapas', 'वापस',
          'वापिस',
        ]) &&
        any(['jao', 'जाओ', 'chalo', 'चलो', 'karo', 'करो', 'go'])) {
      return 'back';
    }
    if (only(_homeWords) &&
        any(['home', 'होम']) &&
        any(['jao', 'जाओ', 'chalo', 'चलो', 'go', 'screen', 'स्क्रीन'])) {
      return 'home';
    }
    return null;
  }

  static const _tapVerbs = {
    'dabao', 'daba', 'dabado', 'click', 'tap', 'press', 'दबाओ', 'दबा', 'क्लिक',
    'टैप', 'प्रेस',
  };
  static const _tapFiller = {
    'karo', 'kar', 'do', 'de', 'kardo', 'button', 'par', 'pe', 'ko', 'wala',
    'vala', 'the', 'on', 'please', 'screen', 'is', 'us', 'बटन', 'पर', 'पे',
    'को', 'वाला', 'करो', 'कर', 'दो', 'दे', 'स्क्रीन', 'इस', 'उस',
  };
  static const _notTap = {
    'kya', 'kaise', 'mat', 'nahi', 'क्या', 'कैसे', 'मत', 'नहीं',
  };
  // mic aksar English button ka naam Hindi akshar me likhta hai
  static const _spoken = {
    'सेंड': 'send', 'सर्च': 'search', 'लाइक': 'like', 'प्ले': 'play',
    'पॉज': 'pause', 'सब्सक्राइब': 'subscribe', 'स्किप': 'skip',
    'फॉलो': 'follow', 'शेयर': 'share', 'ओके': 'ok', 'नेक्स्ट': 'next',
    'कमेंट': 'comment', 'सेव': 'save', 'डाउनलोड': 'download',
  };

  /// "like button dabao" -> "like". Button dabane ka hukm na ho to null.
  static String? tapLabel(String text) {
    final w = text
        .toLowerCase()
        .split(RegExp(r'[\s,.!?।]+'))
        .where((x) => x.isNotEmpty && !_names.contains(x))
        .toList();
    if (w.length < 2 || w.length > 7) return null;
    if (!w.any(_tapVerbs.contains) || w.any(_notTap.contains)) return null;
    final label = w
        .where((x) => !_tapVerbs.contains(x) && !_tapFiller.contains(x))
        .map((x) => _spoken[x] ?? x)
        .toList();
    if (label.isEmpty || label.length > 4) return null;
    return label.join(' ');
  }

  static Future<ScreenResult> run(String action, {String label = ''}) async {
    Map<String, dynamic>? r;
    try {
      r = await _ch.invokeMapMethod<String, dynamic>(
          action == 'notifications' ? 'notifications' : 'screen',
          {'action': action, 'label': label});
    } catch (_) {}

    ScreenResult tell(String m) => ScreenResult(m, say: m);

    switch (r?['status']) {
      case 'ok':
        final alerts = action == 'notifications';
        if (action != 'read' && !alerts) return const ScreenResult('Ho gaya.');
        final text = '${r?['text'] ?? ''}'.trim();
        if (text.isEmpty) {
          return tell(alerts
              ? 'Koi nayi notification nahi hai.'
              : 'Screen par padhne layak kuch nahi mila.');
        }
        return ScreenResult(
            alerts
                ? 'Notifications suna raha hoon.'
                : 'Screen padhkar suna raha hoon.',
            content: text);
      case 'locked':
        return tell('Pehle phone unlock kijiye, phir notification sunaunga.');
      case 'wait':
        return tell('Ek second, dobara boliye.');
      case 'off':
        if (action == 'notifications') {
          try {
            await const AndroidIntent(
                    action:
                        'android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS')
                .launch();
          } catch (_) {}
          return tell('Pehle VEDANT AI ko notification access dijiye.');
        }
        try {
          await const AndroidIntent(
                  action: 'android.settings.ACCESSIBILITY_SETTINGS')
              .launch();
        } catch (_) {}
        return tell('Pehle VEDANT AI ki Accessibility on kijiye.');
      case 'private':
        return tell('Bank aur payment apps me main ye nahi karta.');
      case 'risky':
        return tell(
            'Ye button paise ya delete se juda lagta hai, aap khud dabaiye.');
      case 'notfound':
        return tell('$label naam ka button screen par nahi mila.');
    }
    return tell('Screen par ye kaam nahi ho paya.');
  }
}
