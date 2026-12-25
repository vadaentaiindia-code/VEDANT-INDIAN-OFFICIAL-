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
    'on', 'my', 'out', 'loud', 'par', 'pe', 'पर', 'पे',
  };
  static const _scrollWords = {
    'scroll', 'स्क्रॉल', 'स्क्रोल', 'karo', 'करो', 'kar', 'do', 'दो', 'down',
    'up', 'neeche', 'niche', 'nichey', 'upar', 'uper', 'नीचे', 'ऊपर', 'thoda',
    'थोड़ा', 'aur', 'और', 'screen', 'स्क्रीन', 'ko', 'को', 'please',
  };
  static const _backWords = {
    'peeche', 'piche', 'pichhe', 'पीछे', 'back', 'jao', 'जाओ', 'chalo', 'चलो',
    'karo', 'करो', 'go', 'ek', 'baar', 'एक', 'बार', 'page', 'screen', 'par',
    'pe', 'चले',
  };
  static const _homeWords = {
    'home', 'होम', 'screen', 'स्क्रीन', 'jao', 'जाओ', 'chalo', 'चलो', 'go',
    'to', 'par', 'pe', 'पर', 'पे', 'karo', 'करो', 'ko',
  };

  /// 'read', 'down', 'up', 'back', 'home' ya null.
  static String? match(String text) {
    final w = text
        .toLowerCase()
        .split(RegExp(r'[\s,.!?।]+'))
        .where((x) => x.isNotEmpty && !_names.contains(x))
        .toList();
    if (w.isEmpty) return null;
    bool only(Set<String> allowed) => w.every(allowed.contains);
    bool any(List<String> keys) => w.any(keys.contains);

    if (only(_readWords) &&
        any(['screen', 'स्क्रीन']) &&
        any([
          'padho', 'padh', 'padhkar', 'padhke', 'read', 'sunao', 'sunaao',
          'likha', 'पढ़ो', 'पढ़', 'पढ़कर', 'सुनाओ', 'लिखा',
        ])) {
      return 'read';
    }
    if (only(_scrollWords) && any(['scroll', 'स्क्रॉल', 'स्क्रोल'])) {
      return any(['up', 'upar', 'uper', 'ऊपर']) ? 'up' : 'down';
    }
    if (only(_backWords) &&
        any(['peeche', 'piche', 'pichhe', 'पीछे', 'back']) &&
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

  static Future<ScreenResult> run(String action) async {
    Map<String, dynamic>? r;
    try {
      r = await _ch
          .invokeMapMethod<String, dynamic>('screen', {'action': action});
    } catch (_) {}

    ScreenResult tell(String m) => ScreenResult(m, say: m);

    switch (r?['status']) {
      case 'ok':
        if (action != 'read') return const ScreenResult('Ho gaya.');
        final text = '${r?['text'] ?? ''}'.trim();
        if (text.isEmpty) return tell('Screen par padhne layak kuch nahi mila.');
        return ScreenResult('Screen padhkar suna raha hoon.', content: text);
      case 'off':
        try {
          await const AndroidIntent(
                  action: 'android.settings.ACCESSIBILITY_SETTINGS')
              .launch();
        } catch (_) {}
        return tell('Pehle VEDANT AI ki Accessibility on kijiye.');
      case 'private':
        return tell('Bank aur payment apps me main ye nahi karta.');
    }
    return tell('Screen par ye kaam nahi ho paya.');
  }
}
