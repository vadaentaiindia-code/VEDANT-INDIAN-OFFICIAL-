import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// Live baatcheet (Gemini Live API): mic ki awaaz seedhi Gemini ko jaati hai
/// aur uski awaaz seedhi speaker par aati hai.
class LiveService {
  static const _audio = MethodChannel('vedant/live');
  static const _mic = EventChannel('vedant/live_audio');

  static String endpoint = 'wss://generativelanguage.googleapis.com/ws/'
      'google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent';

  // pehla na chale to dusra (free plan par chalta hai)
  static const models = ['gemini-3.8-live', 'gemini-3.1-flash-live-preview'];

  /// Itni der koi na bole to Live apne aap band.
  static Duration quietLimit = const Duration(seconds: 45);

  /// true: model bol raha hai; false: aapki baari.
  void Function(bool speaking)? onSpeaking;

  /// Bolte waqt ab tak ka likha hua.
  void Function(String user, String bot)? onText;

  /// Ek sawaal-jawab poora hua.
  void Function(String user, String bot)? onTurn;

  /// Phone ka kaam; jo lautaye wo model ko bataya jaata hai.
  Future<String> Function(String name, Map<String, dynamic> args)? onTool;

  /// Apne aap band hua (stop() se band karne par nahi aata).
  void Function(String reason)? onClosed;

  WebSocket? _ws;
  StreamSubscription? _wsSub, _micSub;
  Timer? _quiet, _watch;
  Completer<String?>? _ready;
  bool _closed = false;
  bool _headphones = false;
  bool _speaking = false;
  bool _heardServer = false;
  bool _goingAway = false;
  int _model = 0;
  DateTime _playUntil = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _active = DateTime.now();
  final _user = StringBuffer();
  final _bot = StringBuffer();
  final _dropped = <String>{};
  Future<void> _tools = Future.value();
  String _key = '', _voice = '', _prompt = '';
  List<Map<String, dynamic>> _declarations = const [];

  /// Is baari me ab tak aapne jo bola.
  String get heard => _user.toString().trim();

  /// null matlab chalu ho gaya, warna na chalne ki wajah.
  Future<String?> start({
    required String apiKey,
    required String voice,
    required String prompt,
    required List<Map<String, dynamic>> tools,
  }) async {
    _key = apiKey;
    _voice = voice;
    _prompt = prompt;
    _declarations = tools;

    final why = await _open();
    if (why != null) {
      await stop();
      return why;
    }
    if (_closed) return '';

    try {
      _micSub = _mic.receiveBroadcastStream().listen(_onMic, onError: (_) {
        _end('Mic band ho gaya, isliye Live band kar diya.');
      });
      final info = await _audio.invokeMethod<Map>('start');
      if (_closed) {
        await _audio.invokeMethod('stop');
        return '';
      }
      if (info?['ok'] != true) {
        await stop();
        return 'Mic nahi mila. Mic permission check karo.';
      }
      _headphones = info?['headphones'] == true;
    } catch (_) {
      await stop();
      return 'Is app me Live awaaz abhi nahi juda. Nayi build install karo.';
    }

    _active = DateTime.now();
    _watch = Timer.periodic(const Duration(seconds: 1), (_) {
      if (DateTime.now().difference(_active) > quietLimit) {
        _end('Kaafi der chuppi rahi, isliye Live band kar diya.');
      }
    });
    return null;
  }

  Future<String?> _open() async {
    var why = 'Live server se connect nahi hua. Internet check karo.';
    while (_model < models.length && !_closed) {
      final WebSocket ws;
      try {
        ws = await WebSocket.connect('$endpoint?key=$_key')
            .timeout(const Duration(seconds: 12));
      } catch (_) {
        // error me key wala address hota hai, isliye dikhate nahi
        return 'Live server se connect nahi hua. Internet aur API key check karo.';
      }
      if (_closed) {
        ws.close();
        return '';
      }
      _ws = ws;
      final ready = Completer<String?>();
      _ready = ready;
      _wsSub = ws.listen(
        (data) => _onData(ws, data),
        onDone: () => _onDone(ws),
        onError: (_) => _onDone(ws),
        cancelOnError: true,
      );
      _send(_setup(models[_model]));

      final result = await ready.future.timeout(const Duration(seconds: 12),
          onTimeout: () => 'Live server ne jawab nahi diya.');
      if (result == null) return null;
      why = result;
      await _wsSub?.cancel();
      _ws = null;
      ws.close();
      if (why.startsWith('API key')) break;
      _model++;
    }
    return why;
  }

  Map<String, dynamic> _setup(String model) {
    // naye model me tool ka jawab aane tak rukna alag se batana padta hai
    final tools = model.startsWith('gemini-3.8')
        ? [
            for (final t in _declarations) {...t, 'behavior': 'BLOCKING'}
          ]
        : _declarations;
    return {
      'setup': {
        'model': 'models/$model',
        'generationConfig': {
          'responseModalities': ['AUDIO'],
          'speechConfig': {
            'voiceConfig': {
              'prebuiltVoiceConfig': {'voiceName': _voice}
            }
          },
        },
        'systemInstruction': {
          'parts': [
            {'text': _prompt}
          ]
        },
        if (tools.isNotEmpty)
          'tools': [
            {'functionDeclarations': tools}
          ],
        'inputAudioTranscription': {},
        'outputAudioTranscription': {},
      }
    };
  }

  void _send(Map<String, dynamic> message) {
    try {
      _ws?.add(jsonEncode(message));
    } catch (_) {}
  }

  static String _reason(String? raw) {
    final r = (raw ?? '').toLowerCase();
    if (r.contains('api key') || r.contains('api_key')) {
      return 'API key galat hai. Settings me sahi Gemini key daalo.';
    }
    if (r.contains('quota') || r.contains('exhaust') || r.contains('rate')) {
      return 'Live ki free limit abhi khatam hai, thodi der baad try karo.';
    }
    if (r.isEmpty) return 'Live server ne connection band kar diya.';
    final short = raw!.length > 90 ? raw.substring(0, 90) : raw;
    return 'Live chalu nahi hua: $short';
  }

  void _onDone(WebSocket ws) {
    if (!identical(ws, _ws) || _closed) return;
    final why = _reason(ws.closeReason);
    final ready = _ready;
    if (ready != null && !ready.isCompleted) {
      ready.complete(why);
      return;
    }
    _ws = null;
    // jud to gaya par kuch bola hi nahi: dusra model aazmao
    if (!_heardServer && !why.startsWith('API key') && _model + 1 < models.length) {
      _model++;
      _open().then((again) {
        if (again != null && again.isNotEmpty) _end(again);
      });
      return;
    }
    _end(_goingAway
        ? 'Live ka time poora ho gaya. Dobara "live baat karo" bolo.'
        : why);
  }

  void _onData(WebSocket ws, dynamic data) {
    if (!identical(ws, _ws) || _closed) return;
    try {
      final m = jsonDecode(data is String ? data : utf8.decode(data as List<int>));
      if (m is Map) _onMessage(m);
    } catch (_) {}
  }

  void _onMessage(Map m) {
    if (m.containsKey('setupComplete')) {
      final ready = _ready;
      if (ready != null && !ready.isCompleted) ready.complete(null);
      return;
    }
    if (m['goAway'] != null) _goingAway = true;

    final cancel = m['toolCallCancellation'];
    if (cancel is Map && cancel['ids'] is List) {
      _dropped.addAll((cancel['ids'] as List).map((e) => '$e'));
    }

    final call = m['toolCall'];
    if (call is Map && call['functionCalls'] is List) {
      _heardServer = true;
      final calls = call['functionCalls'] as List;
      _tools = _tools.then((_) => _runTools(calls));
    }

    final content = m['serverContent'];
    if (content is! Map) return;
    _heardServer = true;

    if (content['interrupted'] == true) _flush();

    final input = content['inputTranscription'];
    if (input is Map && '${input['text'] ?? ''}'.isNotEmpty) {
      _user.write(input['text']);
      _active = _later(_active, DateTime.now());
      onText?.call(heard, _bot.toString().trim());
    }
    if (_closed) return;

    final turn = content['modelTurn'];
    if (turn is Map && turn['parts'] is List) {
      for (final p in turn['parts'] as List) {
        final inline = p is Map ? p['inlineData'] : null;
        if (inline is Map && inline['data'] is String) {
          _play(base64Decode(inline['data'] as String));
        }
      }
    }

    final output = content['outputTranscription'];
    if (output is Map && '${output['text'] ?? ''}'.isNotEmpty) {
      _bot.write(output['text']);
      onText?.call(heard, _bot.toString().trim());
    }

    if (content['turnComplete'] == true) {
      final user = heard;
      final bot = _bot.toString().trim();
      _user.clear();
      _bot.clear();
      if (user.isNotEmpty || bot.isNotEmpty) onTurn?.call(user, bot);
    }
  }

  static DateTime _later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  void _play(Uint8List pcm) {
    if (pcm.isEmpty) return;
    _audio.invokeMethod('play', pcm).catchError((_) => null);
    final now = DateTime.now();
    // 24 kHz, 16 bit: 48 byte = 1 millisecond
    _playUntil = _later(_playUntil, now)
        .add(Duration(microseconds: pcm.length * 1000 ~/ 48));
    _active = _later(_active, _playUntil);
    _setSpeaking(true);
    _quiet?.cancel();
    _quiet = Timer(
        _playUntil.difference(now) + const Duration(milliseconds: 200),
        () => _setSpeaking(false));
  }

  void _flush() {
    _playUntil = DateTime.fromMillisecondsSinceEpoch(0);
    _quiet?.cancel();
    _audio.invokeMethod('flush').catchError((_) => null);
    _setSpeaking(false);
  }

  void _setSpeaking(bool v) {
    if (_closed || v == _speaking) return;
    _speaking = v;
    onSpeaking?.call(v);
  }

  void _onMic(dynamic data) {
    if (_closed || _ws == null || !(_ready?.isCompleted ?? false)) return;
    var pcm = data as Uint8List;
    // speaker par bol raha ho to apni hi goonj na sune: tab chuppi bhejo
    final playing = DateTime.now()
        .isBefore(_playUntil.add(const Duration(milliseconds: 350)));
    if (playing && !_headphones) pcm = Uint8List(pcm.length);
    _send({
      'realtimeInput': {
        'audio': {'data': base64Encode(pcm), 'mimeType': 'audio/pcm;rate=16000'}
      }
    });
  }

  Future<void> _runTools(List calls) async {
    for (final c in calls) {
      if (_closed || c is! Map) return;
      final id = '${c['id'] ?? ''}';
      final name = '${c['name'] ?? ''}';
      final args = c['args'] is Map
          ? Map<String, dynamic>.from(c['args'] as Map)
          : <String, dynamic>{};
      _active = _later(_active, DateTime.now());
      var result = 'Ye kaam abhi nahi ho paya.';
      try {
        final run = onTool;
        if (run != null) result = await run(name, args);
      } catch (_) {}
      if (_closed) return;
      if (_dropped.remove(id)) continue;
      _send({
        'toolResponse': {
          'functionResponses': [
            {
              'id': id,
              'name': name,
              'response': {'result': result}
            }
          ]
        }
      });
    }
  }

  void _end(String reason) {
    if (_closed) return;
    stop();
    onClosed?.call(reason);
  }

  Future<void> stop() async {
    if (_closed) return;
    _closed = true;
    _quiet?.cancel();
    _watch?.cancel();
    final ready = _ready;
    if (ready != null && !ready.isCompleted) ready.complete('');
    final mic = _micSub;
    final ws = _ws;
    _micSub = null;
    _ws = null;
    try {
      await mic?.cancel();
    } catch (_) {}
    try {
      await _audio.invokeMethod('stop');
    } catch (_) {}
    try {
      ws?.close();
    } catch (_) {}
  }
}
