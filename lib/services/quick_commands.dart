import 'dart:io';
import 'package:flutter/services.dart';
import 'app_launcher.dart';
import 'clock_service.dart';
import 'social_service.dart';

/// Gaana chalana aur app kholna: bina AI ke, turant.
class QuickCommands {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _music = {
    'gaana', 'gana', 'gaane', 'gane', 'gaano', 'song', 'songs', 'music',
    'गाना', 'गाने', 'गानों', 'गीत', 'संगीत', 'म्यूजिक', 'म्यूज़िक', 'सॉन्ग', 'सांग', 'सोंग',
  };
  static const _play = {
    'chalao', 'chala', 'chalado', 'chalu', 'play', 'bajao', 'baja', 'bajado',
    'sunao', 'suna', 'lagao', 'laga', 'lagado', 'shuru', 'start', 'resume',
    'चलाओ', 'चला', 'चालू', 'बजाओ', 'बजा', 'सुनाओ', 'सुना', 'लगाओ', 'लगा',
    'प्ले', 'शुरू',
  };
  static const _baja = {'bajao', 'baja', 'bajado', 'बजाओ', 'बजा'};
  static const _open = {'open', 'kholo', 'khol', 'ओपन', 'खोलो', 'खोल'};
  static const _stop = {
    'roko', 'ruko', 'rok', 'band', 'bandh', 'stop', 'pause', 'रोको', 'रोक',
    'बंद', 'बन्द', 'पॉज', 'पाउज', 'स्टॉप',
  };
  static const _next = {
    'next', 'agla', 'skip', 'aage', 'dusra', 'doosra', 'अगला', 'नेक्स्ट', 'आगे',
    'दूसरा',
  };
  static const _prev = {'pichla', 'pichhla', 'previous', 'prev', 'पिछला'};
  static const _video = {'video', 'वीडियो'};
  static const _youtubeWords = {'youtube', 'यूट्यूब', 'यूटयूब'};

  // in shabdon wala vakya gaane ka hukm nahi hai
  static const _notMusic = {
    'kya', 'kaun', 'kaunsa', 'konsa', 'kaise', 'kyu', 'kyun', 'likh', 'likho',
    'message', 'msg', 'volume', 'awaaz', 'alarm', 'timer', 'ringtone',
    'download', 'yaad', 'bare', 'baare', 'mat', 'nahi', 'app', 'क्या', 'कौन',
    'कौनसा', 'कैसे', 'क्यों', 'लिखो', 'लिख', 'मैसेज', 'वॉल्यूम', 'आवाज़',
    'आवाज', 'अलार्म', 'टाइमर', 'डाउनलोड', 'याद', 'बारे', 'मत', 'नहीं', 'ऐप',
    'call', 'कॉल',
  };

  // gaane ka naam nikalte waqt ye shabd hata do
  static const _filler = {
    'youtube', 'यूट्यूब', 'यूटयूब', 'you', 'tube', 'par', 'pe', 'पर', 'पे',
    'mein', 'me', 'में', 'ka', 'ki', 'ke', 'का', 'की', 'के', 'ko', 'को', 'ek',
    'एक', 'koi', 'कोई', 'kuch', 'कुछ', 'accha', 'acha', 'achha', 'अच्छा', 'sa',
    'si', 'सा', 'सी', 'wala', 'vala', 'वाला', 'mera', 'mere', 'मेरा', 'मेरे',
    'mujhe', 'मुझे', 'please', 'plz', 'karo', 'kar', 'kardo', 'karde', 'do',
    'de', 'dijiye', 'दीजिए', 'करो', 'कर', 'दो', 'दे', 'ab', 'अब', 'abhi',
    'अभी', 'bhi', 'भी', 'vedant', 'jarvis', 'friday', 'वेदांत', 'जार्विस',
    'फ्राइडे', 'video', 'वीडियो', 'na', 'ना', 'to', 'तो', 'ji', 'जी', 'zara',
    'ज़रा', 'जरा',
  };

  static const _openFiller = {
    'karo', 'kar', 'do', 'kardo', 'de', 'app', 'application', 'please',
    'vedant', 'jarvis', 'friday', 'mera', 'meri', 'ko', 'the', 'my', 'करो',
    'कर', 'दो', 'दे', 'ऐप', 'को', 'मेरा', 'मेरी', 'वेदांत',
  };
  static const _notApp = {
    'kya', 'kaise', 'kyu', 'kyun', 'kaun', 'how', 'why', 'what', 'mat', 'nahi',
    'message', 'msg', 'क्या', 'कैसे', 'क्यों', 'मत', 'नहीं', 'मैसेज',
  };

  // "पॉज़" aur "पॉज" ek hi maane jaayein (nukta hata do)
  static List<String> _words(String text) => text
      .toLowerCase()
      .replaceAll('\u093c', '')
      .replaceAll('\u095b', 'ज')
      .split(RegExp(r'[\s,.!?।]+'))
      .where((w) => w.isNotEmpty)
      .toList();

  /// Gaane ka hukm ho to uska kaam, warna null.
  static ClockCmd? parse(String text) {
    if (!Platform.isAndroid) return null;
    final w = _words(text);
    if (w.isEmpty || w.length > 12 || w.any(_notMusic.contains)) return null;
    bool any(Set<String> set) => w.any(set.contains);

    final music = any(_music);
    final video = any(_video);
    final media = music || video;
    final paused = w.contains('pause') || w.contains('पॉज') || w.contains('पाउज');
    if (w.length <= 6 && any(_stop) && (media || paused)) {
      return _key('pause', 'Gaana rok raha hoon.');
    }
    if (w.length <= 5 && any(_next) && (media || w.contains('skip') || w.length <= 3)) {
      return _key('next', 'Agla gaana laga raha hoon.');
    }
    if (w.length <= 5 && any(_prev) && media) {
      return _key('previous', 'Pichla gaana laga raha hoon.');
    }
    if (any(_stop) || any(_next) || any(_prev)) return null;

    final youtube = any(_youtubeWords);
    final play = any(_play);
    final startsPlay = w.first == 'play' &&
        w.length >= 2 &&
        w.length <= 6 &&
        !w.contains('store') &&
        !w.contains('game');
    final wanted = (media && (play || any(_open))) ||
        (youtube && play) ||
        (any(_baja) && w.length <= 8) ||
        startsPlay;
    if (!wanted) return null;

    final title = w
        .where((x) =>
            !_music.contains(x) &&
            !_play.contains(x) &&
            !_open.contains(x) &&
            !_filler.contains(x))
        .join(' ');
    // "purane gaane" ko YouTube par "purane song" dhundho
    if (title.isNotEmpty) {
      return playSong(title, search: music ? '$title song' : title);
    }
    if (music) return resume();
    // ruka hua video chalao; "youtube chalao" me app hi kholna hai
    return video && !youtube ? _key('play', 'Video chala raha hoon.') : null;
  }

  static Future<bool> isPlaying() async {
    try {
      return await _ch.invokeMethod<bool>('isPlaying') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Baat ke waqt gaana rokna. Lautata hai ki pehle kuch baj raha tha ya nahi.
  static Future<bool> hush(bool on) async {
    try {
      return await _ch.invokeMethod<bool>('hush', {'on': on}) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> media(String key) async {
    try {
      await _ch.invokeMethod('media', {'key': key});
    } catch (_) {}
  }

  static ClockCmd _key(String key, String reply) =>
      ClockCmd(reply, () => media(key));

  /// Ruka hua gaana chalao; kuch na chale to YouTube se chalao.
  static ClockCmd resume() => ClockCmd('Gaana chala raha hoon.', () async {
        await media('play');
        await Future.delayed(const Duration(milliseconds: 1800));
        try {
          if (await _ch.invokeMethod<bool>('isPlaying') != false) return;
        } catch (_) {
          return;
        }
        await _youtube('new hindi songs');
      });

  static ClockCmd playSong(String query, {String? search}) =>
      ClockCmd('$query chala raha hoon.', () => _youtube(search ?? query));

  static Future<void> _youtube(String query) async {
    await SocialService.youtubeSearch(query).run();
    // search khulne do, phir pehla video dabao (Accessibility on ho to)
    await Future.delayed(const Duration(milliseconds: 2500));
    for (var i = 0; i < 8; i++) {
      try {
        if (await _ch.invokeMethod<bool>('tapVideo') == true) return;
      } catch (_) {
        return;
      }
      await Future.delayed(const Duration(milliseconds: 800));
    }
  }

  /// "calculator kholo" -> "calculator"
  static String? appName(String text) {
    final w = _words(text);
    if (w.length < 2 || w.length > 6 || !w.any(_open.contains)) return null;
    if (w.any(_notApp.contains)) return null;
    final name = w
        .where((x) => !_open.contains(x) && !_openFiller.contains(x))
        .toList();
    if (name.isEmpty || name.length > 3) return null;
    return name.join(' ');
  }

  /// Phone me us naam ka app ho to use kholne ka kaam.
  static Future<ClockCmd?> openApp(String text) async {
    final name = appName(text);
    if (name == null) return null;
    final found = AppLauncher.match(await AppLauncher.list(), name);
    if (found == null) return null;
    return ClockCmd('${found.label} khol raha hoon.',
        () => AppLauncher.open(found.package));
  }
}
