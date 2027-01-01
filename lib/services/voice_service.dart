import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';
import 'api_key.dart';
import 'live_service.dart';

class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();

  bool _ready = false;
  bool _fired = false;
  String _last = '';
  List<String> _localeIds = [];
  void Function(String)? _onFinal;

  int _speakId = 0;
  Completer<void>? _playDone;
  DateTime _gemOffUntil = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _ttsOffUntil = DateTime.fromMillisecondsSinceEpoch(0);
  bool _ttsLimit = false;
  WebSocket? _liveWs;
  Completer<bool>? _liveDone;
  // ek hi line (jaise agent ka parichay) baar baar na banwani pade
  final _cache = <String, Uint8List>{};
  String lastSource = '';

  String locale = 'hi_IN';
  // phone ki awaaz turant bolti hai; Gemini awaaz Settings se chalu hoti hai
  bool useGemini = false;
  String geminiVoice = 'Kore';

  /// Kis andaaz me bole; bola nahi jaata.
  String style = '';

  /// Chune hue agent ke hisaab se aurat ya aadmi ki phone wali awaaz.
  bool female = false;
  String lastTtsError = '';
  void Function(String)? onStatus;
  void Function(String)? onError;
  List<Map<String, String>> voices = [];

  bool get isListening => _stt.isListening;

  /// Sirf bolne ki taiyari, mic ko chhue bina (app ke bahar ke liye).
  Future<void> prepare() async {
    try {
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  Future<bool> init() async {
    if (_ready) return true;
    try {
      // bolna khatam hone tak rukna; warna mic apni hi awaaz sun leta hai
      await _tts.awaitSpeakCompletion(true);
      _ready = await _stt.initialize(
        onStatus: _handleStatus,
        onError: (e) => onError?.call(e.errorMsg),
      );
      if (_ready) {
        try {
          final list = await _stt.locales();
          _localeIds =
              list.map((l) => l.localeId.replaceAll('-', '_')).toList();
        } catch (_) {}
      }
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  String _pick(String want) {
    final w = want.replaceAll('-', '_');
    if (_localeIds.isEmpty || _localeIds.contains(w)) return w;
    for (final c in ['hi_IN', 'en_IN', 'en_US']) {
      if (_localeIds.contains(c)) return c;
    }
    return _localeIds.first;
  }

  void _handleStatus(String s) {
    onStatus?.call(s);
    if ((s == 'done' || s == 'notListening') &&
        !_fired &&
        _last.trim().isNotEmpty &&
        _onFinal != null) {
      _fired = true;
      _onFinal!(_last);
    }
  }

  Future<List<Map<String, String>>> loadVoices() async {
    if (voices.isNotEmpty) return voices;
    try {
      final r = await _tts.getVoices;
      final list = (r as List)
          .map<Map<String, String>>(
              (e) => {'name': '${e['name']}', 'locale': '${e['locale']}'})
          .toList();
      list.sort((a, b) {
        final c = a['locale']!.compareTo(b['locale']!);
        return c != 0 ? c : a['name']!.compareTo(b['name']!);
      });
      voices = list;
    } catch (_) {}
    return voices;
  }

  String? localeOf(String? name) {
    if (name == null) return null;
    for (final v in voices) {
      if (v['name'] == name) return v['locale'];
    }
    return null;
  }

  Future<void> listen({
    required void Function(String) onPartial,
    required void Function(String) onFinal,
    bool continuous = false,
  }) async {
    if (!_ready) {
      final ok = await init();
      if (!ok) {
        onError?.call('stt_not_ready');
        return;
      }
    }
    _fired = false;
    _last = '';
    _onFinal = onFinal;
    try {
      await _stopSpeaking();
      if (_stt.isListening) await _stt.cancel();
      await _stt.listen(
        localeId: _pick(locale),
        listenFor: Duration(seconds: continuous ? 120 : 30),
        // bolna shuru karne ke liye poora waqt; bolne lagein to chhota ruko
        pauseFor: Duration(seconds: continuous ? 10 : 6),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
        onResult: (r) {
          final t = r.recognizedWords;
          _last = t;
          if (r.finalResult) {
            if (_fired) return;
            _fired = true;
            onFinal(t);
          } else {
            if (!continuous && t.isNotEmpty) _shortPause();
            onPartial(t);
          }
        },
      );
    } catch (_) {
      onError?.call('listen_failed');
    }
  }

  /// Shabd aane lage: ab 2 second chup rehne par hi mic band ho.
  void _shortPause() {
    try {
      if (_stt.isListening) _stt.changePauseFor(const Duration(seconds: 2));
    } catch (_) {}
  }

  String _prep(String t) => t
      .replaceAll(RegExp(r'[*#`~>]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Lambi baat ko vaakyon par tukdon me baantta hai, kuch chhootta nahi.
  static List<String> chunks(String text, int max) {
    final out = <String>[];
    var s = text.trim();
    while (s.length > max) {
      final cut = s.substring(0, max);
      var i = [
        cut.lastIndexOf('. '),
        cut.lastIndexOf('? '),
        cut.lastIndexOf('! '),
        cut.lastIndexOf('।'),
      ].reduce(math.max);
      if (i < max ~/ 3) i = cut.lastIndexOf(' ');
      if (i < 0) i = max - 1;
      out.add(s.substring(0, i + 1).trim());
      s = s.substring(i + 1).trim();
    }
    if (s.isNotEmpty) out.add(s);
    return out;
  }

  Uint8List _wav(Uint8List pcm, {int rate = 24000}) {
    final h = ByteData(44);
    void s(int o, String t) {
      for (var i = 0; i < 4; i++) {
        h.setUint8(o + i, t.codeUnitAt(i));
      }
    }

    s(0, 'RIFF');
    h.setUint32(4, 36 + pcm.length, Endian.little);
    s(8, 'WAVE');
    s(12, 'fmt ');
    h.setUint32(16, 16, Endian.little);
    h.setUint16(20, 1, Endian.little);
    h.setUint16(22, 1, Endian.little);
    h.setUint32(24, rate, Endian.little);
    h.setUint32(28, rate * 2, Endian.little);
    h.setUint16(32, 2, Endian.little);
    h.setUint16(34, 16, Endian.little);
    s(36, 'data');
    h.setUint32(40, pcm.length, Endian.little);
    return Uint8List.fromList([...h.buffer.asUint8List(), ...pcm]);
  }

  Uint8List _asWav(Uint8List raw) {
    final isWav = raw.length > 4 &&
        raw[0] == 0x52 &&
        raw[1] == 0x49 &&
        raw[2] == 0x46 &&
        raw[3] == 0x46;
    return isWav ? raw : _wav(raw);
  }

  String _short(String s) => s.length > 120 ? s.substring(0, 120) : s;

  Future<Uint8List?> _ttsBytes(String text) async {
    final wait = Duration(seconds: 15 + text.length ~/ 100);
    final headers = {
      'Content-Type': 'application/json',
      'x-goog-api-key': ApiKey.value,
    };

    for (final m in ['gemini-3.8-flash-tts', 'gemini-3.8-flash-lite-tts']) {
      // pehle andaaz ke saath; server na maane to saada
      for (final styled in [if (style.isNotEmpty) true, false]) {
        try {
          final res = await http
              .post(
                Uri.parse(
                    'https://generativelanguage.googleapis.com/v1beta/interactions'),
                headers: headers,
                body: jsonEncode({
                  'model': m,
                  'input': [
                    {
                      'type': 'user_input',
                      'content': [
                        {
                          'type': 'text',
                          'text': text,
                          if (styled)
                            'annotations': [
                              {'type': 'speech_metadata', 'style': style}
                            ],
                        }
                      ]
                    }
                  ],
                  'response_format': {'type': 'audio'},
                  'generation_config': {
                    'speech_config': [
                      {'voice': geminiVoice}
                    ]
                  },
                }),
              )
              .timeout(wait);
          if (res.statusCode != 200) {
            if (res.statusCode == 429) _ttsLimit = true;
            lastTtsError = '$m: ${res.statusCode} ${_short(res.body)}';
            if (styled && res.statusCode == 400) continue;
            break;
          }
          final j = jsonDecode(res.body);
          String? data;
          final steps = j['steps'];
          if (steps is List) {
            for (final s in steps) {
              final c = s is Map ? s['content'] : null;
              if (c is List) {
                for (final x in c) {
                  if (x is Map && x['type'] == 'audio' && x['data'] != null) {
                    data = x['data'] as String;
                  }
                }
              }
            }
          }
          if (data == null) {
            lastTtsError = '$m: no audio';
            break;
          }
          return _asWav(base64Decode(data));
        } catch (e) {
          lastTtsError = '$m: $e';
          return null; // net dheema ya band: baaki model bhi nahi chalenge
        }
      }
    }

    try {
      const m = 'gemini-3.1-flash-tts-preview';
      final res = await http
          .post(
            Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent'),
            headers: headers,
            body: jsonEncode({
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': text}
                  ]
                }
              ],
              'generationConfig': {
                'responseModalities': ['AUDIO'],
                'speechConfig': {
                  'voiceConfig': {
                    'prebuiltVoiceConfig': {'voiceName': geminiVoice}
                  }
                },
              },
            }),
          )
          .timeout(wait);
      if (res.statusCode != 200) {
        if (res.statusCode == 429) _ttsLimit = true;
        lastTtsError = '$m: ${res.statusCode} ${_short(res.body)}';
        return null;
      }
      final j = jsonDecode(res.body);
      final part = j['candidates']?[0]?['content']?['parts']?[0];
      final data = (part?['inlineData'] ?? part?['inline_data'])?['data'];
      if (data == null) {
        lastTtsError = '$m: no audio';
        return null;
      }
      return _asWav(base64Decode(data as String));
    } catch (e) {
      lastTtsError = 'gemini-3.1-flash-tts-preview: $e';
    }
    return null;
  }

  Future<Uint8List?> _geminiBytes(String text, int id) async {
    final key = '$geminiVoice|$style|$text';
    final hit = _cache[key];
    if (hit != null) {
      lastSource = 'cache';
      return hit;
    }
    Uint8List? bytes;
    if (DateTime.now().isAfter(_ttsOffUntil)) {
      _ttsLimit = false;
      bytes = await _ttsBytes(text);
      if (bytes != null) {
        lastSource = 'tts';
      } else if (_ttsLimit) {
        // TTS ki free limit khatam: kuch der seedhe Live se bulwao
        _ttsOffUntil = DateTime.now().add(const Duration(minutes: 30));
      }
    }
    if (bytes == null && id == _speakId) {
      bytes = await _liveBytes(text, id);
      if (bytes != null) lastSource = 'live';
    }
    if (bytes != null) {
      if (_cache.length >= 24) _cache.remove(_cache.keys.first);
      _cache[key] = bytes;
    }
    return bytes;
  }

  /// TTS ki free limit bahut kam hai; tab yahi awaaz Live model se banti hai.
  Future<Uint8List?> _liveBytes(String text, int id) async {
    for (final model in LiveService.models) {
      if (id != _speakId) return null;
      final pcm = await _livePcm(model, chunks(text, 350), id);
      if (pcm != null) return _wav(pcm);
    }
    return null;
  }

  Future<Uint8List?> _livePcm(String model, List<String> parts, int id) async {
    WebSocket? ws;
    try {
      ws = await WebSocket.connect('${LiveService.endpoint}?key=${ApiKey.value}')
          .timeout(const Duration(seconds: 8));
      if (id != _speakId) return null;
      final sock = ws;
      _liveWs = sock;
      final done = Completer<bool>();
      _liveDone = done;
      void end(bool ok) {
        if (!done.isCompleted) done.complete(ok);
      }

      final out = BytesBuilder();
      var next = 0;
      var got = 0;
      void sendNext() {
        got = 0;
        sock.add(jsonEncode({
          'realtimeInput': {
            'text': 'Read aloud exactly this, nothing else:\n'
                '"""\n${parts[next++]}\n"""'
          }
        }));
      }

      sock.listen(
        (data) {
          if (done.isCompleted) return;
          try {
            final m = jsonDecode(
                data is String ? data : utf8.decode(data as List<int>));
            if (m is! Map) return;
            if (m.containsKey('setupComplete')) {
              sendNext();
              return;
            }
            final c = m['serverContent'];
            if (c is! Map) return;
            final turn = c['modelTurn'];
            if (turn is Map && turn['parts'] is List) {
              for (final p in turn['parts'] as List) {
                final inline = p is Map ? p['inlineData'] : null;
                if (inline is Map && inline['data'] is String) {
                  final b = base64Decode(inline['data'] as String);
                  got += b.length;
                  out.add(b);
                }
              }
            }
            if (c['turnComplete'] == true && next > 0) {
              // aadhi awaaz aayi ho to adhoori baat mat sunao
              if (got < parts[next - 1].length * 1200) {
                end(false);
              } else if (next < parts.length) {
                sendNext();
              } else {
                end(true);
              }
            }
          } catch (_) {
            end(false);
          }
        },
        onDone: () => end(false),
        onError: (_) => end(false),
        cancelOnError: true,
      );
      sock.add(jsonEncode({
        'setup': {
          'model': 'models/$model',
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {'voiceName': geminiVoice}
              }
            },
          },
          'systemInstruction': {
            'parts': [
              {
                'text': 'You are a text to speech voice. Read the quoted script '
                    'aloud word for word in its own language. Never answer it, '
                    'never add, skip or translate anything.'
                    '${style.isEmpty ? '' : ' Speaking style: $style'}'
              }
            ]
          },
        }
      }));
      final ok = await done.future.timeout(
          Duration(seconds: 15 + 15 * parts.length),
          onTimeout: () => false);
      if (!ok) {
        final why = sock.closeReason;
        lastTtsError = '$lastTtsError\nLive ($model): '
            '${why == null || why.isEmpty ? 'poori awaaz nahi aayi' : _short(why)}';
        return null;
      }
      return out.takeBytes();
    } catch (_) {
      // error me key wala address hota hai, isliye nahi likhte
      lastTtsError = '$lastTtsError\nLive ($model): connect nahi hua';
      return null;
    } finally {
      if (identical(_liveWs, ws)) _liveWs = null;
      ws?.close().catchError((_) => null);
    }
  }

  void _cancelLive() {
    final d = _liveDone;
    if (d != null && !d.isCompleted) d.complete(false);
  }

  /// Settings se jaanch: chale to awaaz sunao, warna wajah batao.
  Future<String> testGemini() async {
    if (ApiKey.value.isEmpty) return 'API key nahi daali hai.';
    await _stopSpeaking();
    lastTtsError = '';
    lastSource = '';
    _gemOffUntil = DateTime.fromMillisecondsSinceEpoch(0);
    _ttsOffUntil = DateTime.fromMillisecondsSinceEpoch(0);
    _cache.clear();
    final ok = await _geminiSpeak('Namaste, ye Gemini awaaz hai.', _speakId);
    if (ok) {
      final off = useGemini
          ? ''
          : '\n"Gemini awaaz" switch band hai, use chalu karo.';
      return lastSource == 'live'
          ? 'Gemini awaaz chal rahi hai (Live se, kyunki TTS abhi nahi mila).$off'
          : 'Gemini awaaz chal rahi hai.$off';
    }
    return lastTtsError.isEmpty ? 'Audio baj nahi paya.' : lastTtsError;
  }

  Future<bool> _geminiSpeak(String text, int id) async {
    final bytes = await _geminiBytes(text, id);
    if (bytes == null) return id != _speakId; // roka gaya to nakami nahi
    // default me ye player doosre app ka gaana hamesha ke liye band kar deta hai
    try {
      await _player.setAudioContext(AudioContext(
          android: const AudioContextAndroid(
              audioFocus: AndroidAudioFocus.gainTransientMayDuck)));
    } catch (_) {}
    if (id != _speakId) return true;
    final done = Completer<void>();
    _playDone = done;
    final sub = _player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    try {
      await _player.play(BytesSource(bytes, mimeType: 'audio/wav'));
      await done.future.timeout(const Duration(seconds: 180), onTimeout: () {});
    } catch (_) {
      await sub.cancel();
      return false;
    }
    await sub.cancel();
    return true;
  }

  Future<void> speak(
    String text, {
    double rate = 0.5,
    double pitch = 1.0,
    String? voiceName,
    bool onDevice = false, // true: text internet par nahi bheja jaata
  }) async {
    final id = ++_speakId;
    _cancelLive();
    try {
      await _stt.stop();
    } catch (_) {}
    try {
      await _player.stop();
    } catch (_) {}
    // purana bolna chal raha ho to naya wala chupchap chhoot jaata hai
    try {
      await _tts.stop();
    } catch (_) {}
    if (id != _speakId) return;

    final clean = _prep(text);
    if (clean.isEmpty) return;

    final deviceOnly = onDevice ||
        (voiceName != null && voiceName.isNotEmpty) ||
        !useGemini ||
        ApiKey.value.isEmpty ||
        clean.length > 1200 || // bahut lambi baat: phone turant aur poori padhta hai
        DateTime.now().isBefore(_gemOffUntil);

    if (!deviceOnly) {
      final ok = await _geminiSpeak(clean, id);
      if (ok || id != _speakId) return;
      // limit khatam ho to baar baar koshish me der na lage
      _gemOffUntil = DateTime.now().add(const Duration(minutes: 1));
    }
    if (id != _speakId) return;
    // phone ki awaaz "*" aur "#" ko bolkar na padhe
    // phone ek baar me 4000 akshar tak hi bol paata hai
    for (final part
        in chunks(text.replaceAll(RegExp(r'[*#`~]'), ' '), 3500)) {
      if (id != _speakId) return;
      await _deviceSpeak(part, rate, pitch, voiceName);
    }
  }

  Future<void> _deviceSpeak(
      String text, double rate, double pitch, String? voiceName) async {
    try {
      String lang;
      if (voiceName != null && voiceName.isNotEmpty) {
        if (voices.isEmpty) await loadVoices();
        lang = (localeOf(voiceName) ?? 'en-IN').replaceAll('_', '-');
        await _tts.setLanguage(lang);
        await _tts.setVoice({'name': voiceName, 'locale': lang});
      } else {
        final hasDeva = RegExp(r'[\u0900-\u097F]').hasMatch(text);
        final lang = hasDeva ? 'hi-IN' : locale.replaceAll('_', '-');
        await _tts.setLanguage(lang);
        final v = await _personaVoice(lang);
        if (v != null) await _tts.setVoice(v);
      }
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(pitch);
      // bolna khatam hone tak ruko, warna parichay beech me band ho jaata hai
      await _tts.awaitSpeakCompletion(true);
      await _tts.speak(text);
    } catch (_) {}
  }

  /// Google TTS ki awaazon ke code se aadmi/aurat ki awaaz dhundhta hai.
  /// Phone me na mile to null (phone ki apni awaaz chalegi).
  Future<Map<String, String>?> _personaVoice(String lang) async {
    final hindi = lang.startsWith('hi');
    if (!hindi && lang != 'en-IN') return null;
    if (voices.isEmpty) await loadVoices();
    final codes = hindi
        ? (female ? ['hia', 'hic'] : ['hid', 'hie'])
        : (female ? ['ena', 'enc'] : ['end', 'ene']);
    final prefix = hindi ? 'hi-in-x-' : 'en-in-x-';
    for (final kind in ['local', 'network']) {
      for (final c in codes) {
        for (final v in voices) {
          if (v['name']?.toLowerCase() == '$prefix$c-$kind') return v;
        }
      }
    }
    return null;
  }

  Future<void> _stopSpeaking() async {
    _speakId++;
    _cancelLive();
    try {
      await _player.stop();
    } catch (_) {}
    final d = _playDone;
    if (d != null && !d.isCompleted) d.complete();
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> stopAll() async {
    _fired = true;
    _onFinal = null;
    _last = '';
    await _stopSpeaking();
    try {
      await _stt.cancel();
    } catch (_) {}
  }
}
