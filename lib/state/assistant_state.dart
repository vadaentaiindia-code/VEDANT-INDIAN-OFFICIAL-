import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agents.dart';
import '../models/voice_profiles.dart';
import '../services/agent_loop.dart';
import '../services/agent_service.dart';
import '../services/agent_team.dart';
import '../services/api_key.dart';
import '../services/clock_service.dart';
import '../services/command_service.dart';
import '../services/info_service.dart';
import '../services/live_service.dart';
import '../services/mood.dart';
import '../services/reply_service.dart';
import '../services/quick_commands.dart';
import '../services/phone_service.dart';
import '../services/screen_service.dart';
import '../services/social_service.dart';
import '../services/routine_service.dart';
import '../services/speaking_style.dart';
import '../services/voice_service.dart';
import '../services/wake_service.dart';
import 'chat_state.dart';
import 'voice_studio.dart';

enum OrbState { idle, listening, thinking, speaking }

class AssistantState extends ChangeNotifier with WidgetsBindingObserver {
  AssistantState(this.chat) {
    WidgetsBinding.instance.addObserver(this);
    chat.addListener(_syncVoice);
    _syncVoice();
    VoiceStudio.instance.cfg('jarvis'); // saved awaaz pehle se load ho jaaye
    WakeService.listenCommands(
        onCommand: _remoteCommand,
        onCancel: () {
          RoutineService.cancel();
          return stop();
        });
    AgentTeam.onSwitch = (agent, heard) =>
        summon(agent, heard: heard, listen: false);
    AgentLoop.onStart = _runTask;
    _load();
  }

  /// Poori screen wala intro jiska chal raha hai (na ho to null).
  Agent? intro;
  String introLine = '';
  bool _introListen = false;
  String _introRest = '';

  /// Agent ko bulao: uska animation chale, wo apna intro de, fir baat jaari rahe.
  /// [heard] khali ho to user ki taraf se chat me kuch nahi likhte.
  Future<void> summon(Agent a,
      {String heard = '',
      bool listen = true,
      bool log = true,
      String rest = '',
      Future<void> Function()? then}) async {
    final run = ++_run;
    final live = _live;
    _live = null;
    _ear++;
    _pending = null;
    _wakeActive = false;
    _screenTask = false;
    _cancelled = false;
    voice.onStatus = null;
    voice.onError = null;
    if (live != null) await live.stop();
    await voice.stopAll();
    if (run != _run) return;

    chat.setAgent(a); // awaaz bhi isi se badalti hai
    final line = AgentTeam.intro(a, hindi: chat.locale == 'hi_IN');
    if (heard.isNotEmpty) {
      chat.addLocal(heard, line);
    } else if (log) {
      chat.addReply(line);
    }
    if (!_remote && !_bgPaused) {
      intro = a;
      introLine = line;
      _introListen = listen;
      _introRest = rest;
    }
    orb = OrbState.speaking;
    transcript = line;
    notifyListeners();

    final clock = Stopwatch()..start();
    await _say(line);
    if (run != _run || _cancelled) return;
    if (intro != null) {
      // animation poora dikhe, chahe awaaz jaldi khatam ho jaaye
      // poori line type hone aur padhne ka waqt do
      final typing = 800 + line.length * 32 + 1500;
      final left = (typing > 2800 ? typing : 2800) - clock.elapsedMilliseconds;
      if (left > 0) await Future.delayed(Duration(milliseconds: left));
      if (run != _run || _cancelled) return;
      intro = null;
      notifyListeners();
    }
    if (then != null) {
      await then();
    } else if (rest.isNotEmpty) {
      await _handleFinal(rest);
    } else if (listen) {
      if (_bgPaused && background) _goRemote();
      await _listen();
    } else {
      await stop();
    }
  }

  /// Intro ko chhoo kar aage badho.
  Future<void> skipIntro() async {
    if (intro == null) return;
    final listen = _introListen;
    final rest = _introRest;
    await stop();
    if (!listen) return;
    _cancelled = false;
    if (rest.isNotEmpty) {
      await _handleFinal(rest);
    } else {
      await _listen();
    }
  }

  /// Bolne me kisi agent ko bulaya gaya ho to bulao.
  Future<bool> _tryCall(String heard) async {
    final call = AgentTeam.match(heard);
    if (call == null) return false;
    // jo saamne hai use "hey" bolna sirf aam jagana hai
    if (call.hello && call.agent.id == chat.agent.id) return false;
    await summon(call.agent, heard: heard.trim(), rest: call.rest);
    return true;
  }

  // "Meera" akela wake word nahi: "mera" se aur contact ke naam se takrata hai
  static const _meeraCalls = [
    'hey meera', 'hey mira', 'ok meera', 'okay meera', 'हे मीरा', 'ओके मीरा',
    'ए मीरा', 'hello meera', 'हेलो मीरा',
  ];
  static final _meeraStart = RegExp(
      r'^\s*(?:(?:hey|hello|ok|okay|हे|हेलो|ओके|ए)\s+(?:meera|mira|मीरा)'
      r'(?![a-z\u0900-\u097F])[\s,.!?।]*)+',
      caseSensitive: false);

  static const _wakeWords = [
    ..._meeraCalls,
    'jarvis', 'jarvas', 'jarvish', 'friday', 'vedant', 'vedanta', 'vedaant',
    'जार्विस', 'जारविस', 'जर्विस', 'फ्राइडे', 'फ्राईडे', 'फ्रायडे',
    'वेदांत', 'वेदान्त', 'वेदांता',
    // mic aksar aise bhi likh deta hai
    'vedanth', 'vedhant', 'vidant', 'विदांत', 'वेदान्थ',
  ];

  static const Map<String, String> _agentVoices = {
    'vedant': 'Orus',
    'meera': 'Aoede',
    'jarvis': 'Charon',
    'friday': 'Zephyr',
    'vision': 'Sadaltager',
    'ultron': 'Algenib',
    'karen': 'Leda',
    'guru': 'Rasalgethi',
    'arya': 'Despina',
    'doom': 'Alnilam',
    'venom': 'Algenib',
    'deadpool': 'Puck',
  };

  final ChatState chat;
  final VoiceService voice = VoiceService();

  OrbState orb = OrbState.idle;
  String transcript = '';
  bool handsFree = false;
  bool wakeMode = false;
  bool background = false;
  bool _wakeActive = false;
  bool _cancelled = false;
  bool _bgPaused = false;
  dynamic _pending;
  bool _screenTask = false; // screen ka kaam: app peeche jaane par mat roko
  int _run = 0;
  bool _reasked = false;
  bool cloudVoice = true; // Gemini awaaz; key na ho to phone ki awaaz
  bool _remote = false; // baat app ke bahar (doosre app ke upar) chal rahi hai
  bool _performing = false; // apne hi hukm se doosra app khul sakta hai
  int _ear = 0;
  String _bubble = '';
  LiveService? _live; // Gemini Live baatcheet chalu ho to

  bool _hushed = false;
  String _mood = ''; // is baat ka lehja
  bool _musicWas = false; // baat se pehle gaana chal raha tha
  Timer? _wakeRetry;

  /// App ke bahar baat ho to jo yahan dikhta hai wahi patti me bhi.
  @override
  void notifyListeners() {
    // sunte aur bolte waqt gaana ruke, taaki uske bol "hukm" na ban jayein
    final talking = orb != OrbState.idle;
    if (talking != _hushed) {
      _hushed = talking;
      QuickCommands.hush(talking).then((was) {
        if (talking) _musicWas = was;
      });
    }
    if (_remote && transcript.isNotEmpty && transcript != _bubble) {
      _bubble = transcript;
      WakeService.show(transcript);
    }
    super.notifyListeners();
  }

  SpeakingStyle get _style => SpeakingStyle.of(chat.agent.id);

  bool get wakeListening => _wakeActive;

  double get _rate => VoiceProfile.of(chat.agent).applyRate(chat.rate);
  double get _pitch => VoiceProfile.of(chat.agent).applyPitch(chat.pitch);

  /// Voice Studio me chuni awaaz Jarvis aur Friday par lagti hai.
  Future<void> _say(String text) {
    final slot = VoiceStudio.slotForAgent(chat.agent);
    if (slot == null) {
      return voice.speak(text, rate: _rate, pitch: _pitch);
    }
    final c = VoiceStudio.instance.cfg(slot);
    return voice.speak(text,
        rate: c.rate, pitch: c.pitch, voiceName: c.voice);
  }

  void _syncVoice() {
    final n = chat.agent.name.toLowerCase();
    String v = 'Kore';
    for (final e in _agentVoices.entries) {
      if (n.contains(e.key)) {
        v = e.value;
        break;
      }
    }
    voice.geminiVoice = v;
    voice.style = _mood.isEmpty
        ? _style.delivery
        : '${_style.delivery}; right now speak $_mood';
    voice.female = _style.female;
  }

  @override
  void dispose() {
    _wakeRetry?.cancel();
    chat.removeListener(_syncVoice);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      handsFree = p.getBool('handsFree') ?? false;
      wakeMode = p.getBool('wakeMode') ?? false;
      background = p.getBool('bgWake') ?? false;
      cloudVoice = p.getBool('cloudVoice') ?? true;
      voice.useGemini = cloudVoice;
      notifyListeners();
      await _onResume();
    } catch (_) {}
  }

  Future<void> setHandsFree(bool v) async {
    handsFree = v;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('handsFree', v);
    } catch (_) {}
  }

  Future<void> setCloudVoice(bool v) async {
    cloudVoice = v;
    voice.useGemini = v;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('cloudVoice', v);
    } catch (_) {}
  }

  Future<void> setWakeMode(bool v) async {
    wakeMode = v;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('wakeMode', v);
    } catch (_) {}
    if (v) {
      _startWake();
    } else if (_wakeActive) {
      _wakeActive = false;
      await voice.stopAll();
      notifyListeners();
    }
  }

  Future<String> setBackgroundWake(bool v) async {
    var result = 'ok';
    if (v) {
      result = await WakeService.start(ask: true);
    } else {
      await WakeService.stop();
    }
    background = v && result == 'ok';
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('bgWake', background);
    } catch (_) {}
    return result;
  }

  /// Notification se "Band karo" dabaya ho to switch off, warna service chalu rakho.
  Future<void> _syncBackground() async {
    if (!background) return;
    if (await WakeService.stoppedByUser()) {
      background = false;
      try {
        final p = await SharedPreferences.getInstance();
        await p.setBool('bgWake', false);
      } catch (_) {}
    } else {
      // phone restart ya system ke band karne ke baad dobara chalu
      background = await WakeService.start(ask: false) == 'ok';
    }
    notifyListeners();
  }

  /// App samne aaya: background se jagaya gaya ho to turant sunna shuru.
  Future<void> _onResume() async {
    await _syncBackground();
    final spoken = await WakeService.takeCommand();
    if (spoken != null && spoken.trim().isNotEmpty) {
      RoutineService.cancel();
      await WakeService.consumeWake();
      if (orb != OrbState.idle) await stop();
      _cancelled = false;
      await voice.init();
      if (await _tryCall(spoken)) return;
      final t = _takeName(spoken);
      if (t.isEmpty) {
        await _greet();
      } else {
        await _handleFinal(t);
      }
      return;
    }
    if (await WakeService.consumeWake()) {
      RoutineService.cancel();
      // screen padhte waqt "Vedant" bola: padhna rok kar suno
      if (_screenTask) {
        _screenTask = false;
        await stop();
      }
      if (_wakeActive) {
        _wakeActive = false;
        await voice.stopAll();
      }
      if (orb != OrbState.idle) return;
      if (!await voice.init()) return;
      _cancelled = false;
      await _greet();
      return;
    }
    if (wakeMode && orb == OrbState.idle) await _startWake();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) {
      _bgPaused = true;
      if (_live != null) stop();
      if (_wakeActive) {
        _wakeActive = false;
        voice.stopAll();
        notifyListeners();
      }
      if (orb != OrbState.idle) {
        if (background && (_screenTask || _performing)) {
          // hamare hi kaam se app peeche gaya: baat patti ke saath jaari
          _goRemote();
        } else if (!_screenTask && !_remote) {
          stop();
        }
      }
    } else if (s == AppLifecycleState.resumed) {
      _bgPaused = false;
      if (_remote) {
        _remote = false;
        WakeService.done();
      }
      _onResume();
    }
  }

  void _goRemote() {
    if (_remote) return;
    _remote = true;
    _bubble = '';
    WakeService.hold();
    notifyListeners();
  }

  /// Doosre app par "Vedant" bolkar diya hukm: VEDANT saamne aaye bina chalao.
  Future<void> _remoteCommand(String heard) async {
    if (_live != null) await stop();
    _run++;
    await voice.stopAll();
    _pending = null;
    _screenTask = false;
    _wakeActive = false;
    _cancelled = false;
    _remote = true;
    _bubble = '';
    orb = OrbState.thinking;
    // bolna khatam hone tak rukne wali setting yahin lagti hai
    await voice.prepare();
    if (await _tryCall(heard)) return;
    final t = _takeName(heard);
    if (t.isEmpty) {
      await _greet();
    } else {
      await _handleFinal(t);
    }
  }

  /// Sirf shuru me bola naam hatao; "friday ko yaad dilana" jaisa din bacha rahe.
  String _stripStart(String t) {
    final call = _meeraStart.firstMatch(t);
    if (call != null) return t.substring(call.end).trim();
    final w = t.trim().split(RegExp(r'\s+'));
    String clean(String x) =>
        x.toLowerCase().replaceAll(RegExp(r'[,.!?।]'), '');
    var i = 0;
    if (w.isNotEmpty && const {'hey', 'hi', 'ok', 'okay', 'हे', 'ओके'}.contains(clean(w[0]))) {
      i = 1;
    }
    if (i < w.length) {
      final n = clean(w[i]);
      if (_wakeWords.contains(n) && n != 'friday') return w.sublist(i + 1).join(' ');
    }
    return t.trim();
  }

  /// "Hey Guru ..." me wahi agent saamne aaye; naam hata kar baaki baat lautao.
  String _takeName(String t, {bool anywhere = false}) {
    final call = AgentTeam.wake(t, anywhere: anywhere);
    if (call != null) {
      if (call.agent.id != chat.agent.id) chat.setAgent(call.agent);
      return call.rest;
    }
    _callMeera(t);
    return anywhere ? _strip(t) : _stripStart(t);
  }

  /// "Hey Meera" bolne par Meera saamne aati hai.
  void _callMeera(String t) {
    final l = t.toLowerCase();
    if (chat.agent.id != 'meera' && _meeraCalls.any(l.contains)) {
      chat.setAgent(agentById('meera'));
    }
  }

  bool _hasWake(String t) {
    final l = t.toLowerCase();
    return _wakeWords.any(l.contains) ||
        AgentTeam.wake(t, anywhere: true) != null;
  }

  String _strip(String t) {
    final l = t.toLowerCase();
    String? best;
    var at = -1;
    // "friday" din ka naam bhi hai: koi aur naam ho to wahi hatao
    for (final friday in [false, true]) {
      for (final w in _wakeWords) {
        if ((w.startsWith('fr') || w.startsWith('फ्र')) != friday) continue;
        final i = l.indexOf(w);
        if (i < 0) continue;
        // sabse pehle wala, aur "vedanta" jaisa lamba roop poora
        if (best == null || i < at || (i == at && w.length > best.length)) {
          best = w;
          at = i;
        }
      }
      if (best != null) break;
    }
    var s = t;
    if (best != null) s = t.substring(0, at) + t.substring(at + best.length);
    return s
        .replaceFirst(
            RegExp(r'^[\s,]*((hey|hi|ok|okay|हे|ओके)(?=[\s,]|$))?[\s,]*',
                caseSensitive: false),
            '')
        .trim();
  }

  Future<void> _startWake() async {
    if (!wakeMode || _bgPaused || orb != OrbState.idle || _wakeActive) return;
    // gaana bajte waqt mic khula rakha to uske bol hi "hukm" lagenge
    _wakeRetry?.cancel();
    if (await QuickCommands.isPlaying()) {
      _wakeRetry = Timer(const Duration(seconds: 4), _startWake);
      return;
    }
    if (!wakeMode || _bgPaused || orb != OrbState.idle || _wakeActive) return;
    _wakeActive = true;
    notifyListeners();

    final ok = await voice.init();
    if (!ok) {
      _wakeActive = false;
      wakeMode = false;
      notifyListeners();
      return;
    }
    if (!wakeMode || orb != OrbState.idle) {
      _wakeActive = false;
      notifyListeners();
      return;
    }

    voice.locale = chat.locale;
    voice.onStatus = (s) {
      if (s != 'done' && s != 'notListening') return;
      if (orb == OrbState.idle && _wakeActive) {
        _wakeActive = false;
        notifyListeners();
        Future.delayed(const Duration(milliseconds: 250), _startWake);
      } else if (orb == OrbState.listening) {
        Future.delayed(const Duration(milliseconds: 900), () {
          if (orb == OrbState.listening && !_cancelled && _live == null) stop();
        });
      }
    };
    voice.onError = (_) {
      if (orb == OrbState.idle && _wakeActive) {
        _wakeActive = false;
        notifyListeners();
        Future.delayed(const Duration(milliseconds: 400), _startWake);
      } else if (orb == OrbState.listening) {
        stop();
      }
    };

    await voice.listen(
      onPartial: _wakePartial,
      onFinal: _wakeFinal,
      continuous: true,
    );
  }

  void _wakePartial(String t) {
    if (orb == OrbState.idle && _hasWake(t)) {
      _wakeActive = false;
      _cancelled = false;
      orb = OrbState.listening;
      final s = AgentTeam.wake(t, anywhere: true)?.rest ?? _strip(t);
      transcript = s.isEmpty ? 'Ji, boliye...' : s;
      notifyListeners();
    } else if (orb == OrbState.listening && t.isNotEmpty) {
      final s = AgentTeam.wake(t, anywhere: true)?.rest ?? _strip(t);
      if (s.isNotEmpty) {
        transcript = s;
        notifyListeners();
      }
    }
  }

  Future<void> _wakeFinal(String t) async {
    if (orb == OrbState.idle && !_hasWake(t)) return;
    if (AgentTeam.match(t) != null) {
      _wakeActive = false;
      _cancelled = false;
      if (await _tryCall(t)) return;
    }
    final rest = _takeName(t, anywhere: true);
    _wakeActive = false;
    if (orb == OrbState.idle) {
      _cancelled = false;
      orb = OrbState.listening;
      notifyListeners();
    }
    if (rest.isEmpty) {
      await _greet();
    } else {
      await _handleFinal(rest);
    }
  }

  Future<void> _greet() async {
    final p = VoiceProfile.of(chat.agent);
    final g = chat.locale == 'hi_IN' ? _style.greeting() : p.greetEn;
    orb = OrbState.speaking;
    transcript = g;
    notifyListeners();
    await _say(g);
    if (_cancelled) return;
    await _listen();
  }

  Future<void> toggleMic() async {
    RoutineService.cancel();
    if (orb != OrbState.idle) {
      await stop();
      return;
    }
    _cancelled = false;
    if (_wakeActive) {
      _wakeActive = false;
      await voice.stopAll();
    }
    await _listen();
  }

  /// Ek baat suno. Hands-free ya haan/cancel ke waqt chuppi par dobara sunte hain.
  Future<void> _listen([int misses = 0]) async {
    if (_remote) {
      await _listenRemote(misses);
      return;
    }
    final run = _run;
    final ear = ++_ear;
    var over = false;

    void missed() {
      if (over || ear != _ear || run != _run || _cancelled) return;
      if (orb != OrbState.listening) return;
      over = true;
      if ((handsFree || _pending != null) && misses < 2) {
        _listen(misses + 1);
      } else {
        stop();
      }
    }

    voice.onStatus = (s) {
      if (s != 'done' && s != 'notListening') return;
      // pichhli baar ka "done" der se aaye to naya sunna band na ho
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!voice.isListening) missed();
      });
    };
    voice.onError = (_) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!voice.isListening) missed();
      });
    };

    final ok = await voice.init();
    if (!ok) {
      orb = OrbState.idle;
      transcript = 'Mic permission ya speech service nahi mili';
      notifyListeners();
      return;
    }
    if (run != _run) return;

    orb = OrbState.listening;
    transcript =
        handsFree ? 'Sun raha hoon (hands-free)...' : 'Sun raha hoon...';
    notifyListeners();

    voice.locale = chat.locale;
    await voice.listen(
      onPartial: (t) {
        if (t.isNotEmpty) {
          transcript = t;
          notifyListeners();
        }
      },
      onFinal: (t) {
        if (t.trim().isEmpty) {
          missed();
          return;
        }
        over = true;
        _handleFinal(t);
      },
    );
  }

  /// Doosre app ke upar sunna (Android service ke zariye).
  Future<void> _listenRemote(int misses) async {
    final run = _run;
    orb = OrbState.listening;
    transcript = 'Sun raha hoon...';
    notifyListeners();
    final t = await WakeService.hear(chat.locale);
    if (run != _run || _cancelled) return;
    if (t != null && t.trim().isNotEmpty) {
      // "Jarvis ko bulao" me se naam nahi hatana
      await _handleFinal(AgentTeam.match(t) != null ? t : _stripStart(t));
    } else if (!_remote) {
      // is beech app saamne aa gaya
      await _listen(misses);
    } else if ((handsFree || _pending != null) && misses < 1) {
      await _listenRemote(misses + 1);
    } else {
      await stop();
    }
  }

  Future<void> _answerPending(String t) async {
    final answer = AgentService.yesNo(t);
    // jawab samajh nahi aaya to ek baar aur poochho
    if (answer == null && !_reasked) {
      _reasked = true;
      const again = 'Haan ya cancel boliye.';
      orb = OrbState.speaking;
      transcript = again;
      notifyListeners();
      await _say(again);
      if (_cancelled) return;
      await _listen();
      return;
    }
    final cmd = _pending;
    _pending = null;
    // sirf saaf "haan" par hi call/message ho; "ok ruko" par nahi
    final isYes = answer == true;

    final msg = isYes ? 'Theek hai.' : 'Cancel kar diya.';
    orb = OrbState.speaking;
    transcript = msg;
    notifyListeners();
    await _say(msg);
    if (isYes && !_cancelled) {
      await _perform(cmd);
      return;
    }
    await stop();
  }

  /// Agentic mode: screen dekh-dekhkar kadam-dar-kadam kaam.
  Future<void> _runTask(String goal) async {
    if (_live != null) await stop();
    if (_wakeActive) {
      _wakeActive = false;
      await voice.stopAll();
    }
    await voice.init();
    _cancelled = false;
    final run = _run;
    final mark = RoutineService.mark;
    _screenTask = true; // app peeche jaane par ye kaam mat roko
    orb = OrbState.thinking;
    transcript = 'Kaam shuru kar raha hoon...';
    notifyListeners();
    final result = await AgentLoop.run(
      goal,
      cancelled: () => run != _run || RoutineService.cancelled(mark),
      onStep: (s) {
        if (run != _run) return;
        transcript = s;
        notifyListeners();
      },
    );
    if (run != _run) return;
    final said = _style.inCharacter(result);
    chat.addReply(said);
    orb = OrbState.speaking;
    transcript = said;
    notifyListeners();
    await _say(said);
    if (run != _run) return;
    if (handsFree) {
      await _carryOn(result);
      if (run == _run) _screenTask = false;
      return;
    }
    _screenTask = false;
    await stop();
  }

  /// Kaam chalao; na ho paye to wajah batao, phir zaroorat ho to aage suno.
  Future<void> _perform(dynamic cmd) async {
    if (cmd is TaskCmd) {
      await _runTask(cmd.goal);
      return;
    }
    final run = _run;
    String? problem;
    _performing = true;
    try {
      await cmd.run();
      problem = SocialService.takeProblem() ?? RoutineService.takeProblem();
    } catch (_) {
      problem = 'Ye command abhi nahi chal payi.';
    }
    if (run != _run) return;
    if (problem != null) {
      final said = _style.inCharacter(problem);
      chat.addReply(said);
      orb = OrbState.speaking;
      transcript = said;
      notifyListeners();
      await _say(said);
      if (run != _run) return;
    }
    await _carryOn('${cmd.reply}');
    if (run == _run) _performing = false;
  }

  /// Hands-free me ek kaam ke baad agli baat bhi suno.
  Future<void> _carryOn(String done) async {
    final run = _run;
    // "..." ke andar ka bheja hua message hukm nahi hai
    final l = done.toLowerCase().replaceAll(RegExp(r'"[^"]*"'), '');
    // gaana/video bajte waqt mic khula rakha to wahi sunai dega
    var playing = l.contains('chala raha') ||
        l.contains('laga raha') ||
        l.contains('dhundh raha');
    // rokne ke hukm ke baad sunte raho; baaki me phone se poochho
    if (!playing && handsFree && !l.contains('rok raha')) {
      await Future.delayed(const Duration(milliseconds: 1500));
      playing = await QuickCommands.isPlaying();
      if (run != _run) return;
    }
    // pehle se gaana chal raha tha: mic band karo taaki wo dobara chale
    if (handsFree && _musicWas) playing = true;
    if (handsFree && !playing) {
      // doosra app khulne wala ho to use khulne do
      await Future.delayed(const Duration(milliseconds: 1200));
      if (run != _run) return;
      // app peeche ho to sirf tab sunte hain jab background wake chalu ho
      if (_bgPaused && background) _goRemote();
      if (!_bgPaused || _remote) {
        _performing = false;
        orb = OrbState.idle;
        await _listen();
        return;
      }
    }
    await stop();
  }

  Future<void> _runCommand(dynamic cmd) async {
    final String cmdReply = cmd.reply as String;
    final spoken = _style.speak(cmdReply);
    orb = OrbState.speaking;
    transcript = spoken;
    notifyListeners();
    await _say(spoken);
    if (_cancelled) return;
    if (SocialService.needsConfirm(cmdReply)) {
      _pending = cmd;
      _reasked = false;
      await _listen();
      return;
    }
    await _perform(cmd);
  }

  Future<void> _runScreen(String heard, String action,
      [String label = '', bool logged = false]) async {
    final run = _run;
    _screenTask = true;
    final r = await ScreenService.run(action, label: label);
    if (run != _run) return;
    final shown = _style.inCharacter(r.shown);
    if (logged) {
      chat.setLastReply(shown);
    } else {
      chat.addLocal(heard, shown);
    }
    orb = OrbState.speaking;
    transcript = shown;
    notifyListeners();
    if (r.content.isNotEmpty) {
      // screen ki baatein phone ki awaaz me, cloud awaaz me nahi
      final slot = VoiceStudio.slotForAgent(chat.agent);
      final c = slot == null ? null : VoiceStudio.instance.cfg(slot);
      await voice.speak(r.content,
          rate: c?.rate ?? _rate,
          pitch: c?.pitch ?? _pitch,
          voiceName: c?.voice,
          onDevice: true);
    } else if (r.say.isNotEmpty) {
      await _say(_style.inCharacter(r.say));
    }
    if (run != _run) return;
    if (handsFree) {
      // _screenTask abhi rehta hai, taaki peeche jaane par baat na tute
      await _carryOn(action);
      if (run == _run) _screenTask = false;
      return;
    }
    _screenTask = false;
    await stop();
  }

  static final _liveStart = RegExp(
      r'(live|लाइव)\s*(ba+t|mode|chat|conversation|बात|मोड|चैट)|(ba+t|बात)\s*(live|लाइव)',
      caseSensitive: false);
  static final _liveStop = RegExp(
      r'(live|लाइव)\s*(ba+t|mode|chat|बात|मोड|चैट)?\s*(ko|को)?\s*(band|बंद|stop|स्टॉप|khatam|खत्म|close|off|ऑफ)',
      caseSensitive: false);

  static bool _wantsLive(String t) =>
      _liveStart.hasMatch(t) &&
      t.split(RegExp(r'\s+')).length <= 7 &&
      !_liveStop.hasMatch(t) &&
      !RegExp(r'youtube|यूट्यूब|match|score|news|tv|मैच|स्कोर|न्यूज़',
              caseSensitive: false)
          .hasMatch(t);

  // inme "haan ya cancel" ya doosre app ki screen chahiye
  static const _notInLive = {
    'call_contact', 'whatsapp_message', 'screen_action', 'tap_button',
    'cancel_reminder', 'delete_memory', 'reply_message', 'do_task',
  };
  static const _sayNotInLive =
      'Ye kaam Live me nahi hota. User se kaho pehle "live band karo" bole, '
      'phir mic dabakar ye kaam bataye.';

  String _livePrompt() {
    final mem = chat.memories.isEmpty
        ? ''
        : '\nKnown facts about the user: ${chat.memories.join('; ')}.';
    return '${chat.agent.prompt}\n${ChatState.identity(chat.agent)}\n'
        'This is a live voice conversation. Speak short, natural sentences in the '
        'language of the user (Hindi or Hinglish by default). Never use markdown or lists. '
        'Stay in character. Your way of speaking: ${_style.delivery}. '
        '${AgentTeam.roster(chat.agent)} '
        'Your tools give you weather, location, battery and time, so call them for these. '
        'For phone calls, WhatsApp messages, multi-step jobs inside apps, or reading or tapping the screen, ask the user to say "live band karo" first.\n'
        '${Mood.rule}\n'
        '${_style.promptRules}$mem\n${AgentService.rules()}';
  }

  Future<void> _sayAndStop(String raw) async {
    final run = _run;
    final text = _style.inCharacter(raw);
    orb = OrbState.speaking;
    transcript = text;
    notifyListeners();
    await _say(text);
    if (run == _run) await stop();
  }

  /// Chat screen ka "Live baat" button.
  Future<void> goLive() async {
    RoutineService.cancel();
    if (orb != OrbState.idle) await stop();
    _cancelled = false;
    await _startLive('Live baat karo');
  }

  Future<void> _startLive(String heard) async {
    String? no;
    if (_remote || _bgPaused) {
      no = 'Live ke liye VEDANT app kholkar boliye.';
    } else if (ApiKey.value.isEmpty) {
      no = 'API key set nahi hai. Settings me Gemini API key daalo.';
    }
    if (no != null) {
      chat.addLocal(heard, no);
      await _sayAndStop(no);
      return;
    }

    final run = _run;
    final live = LiveService();
    _live = live;
    // live ke dauran apna mic-sunna poori tarah band
    _ear++;
    _wakeActive = false;
    _pending = null;
    voice.onStatus = null;
    voice.onError = null;
    orb = OrbState.thinking;
    transcript = 'Live jud raha hai...';
    notifyListeners();
    await voice.stopAll();
    if (run != _run) return;

    bool mine() => identical(_live, live);
    live.onSpeaking = (speaking) {
      if (!mine()) return;
      orb = speaking ? OrbState.speaking : OrbState.listening;
      notifyListeners();
    };
    live.onText = (user, bot) {
      if (!mine()) return;
      if (_liveStop.hasMatch(user)) {
        _closeLive('Theek hai, Live band.');
        return;
      }
      // lambe jawab me aakhri hissa dikhao
      final t = bot.isNotEmpty ? bot : user;
      if (t.isEmpty) return;
      transcript =
          t.length > 120 ? '...${t.substring(t.length - 120)}' : t;
      notifyListeners();
    };
    live.onTurn = (user, bot) {
      if (!mine()) return;
      if (user.isNotEmpty && bot.isNotEmpty) {
        chat.addLocal(user, bot);
      } else if (bot.isNotEmpty) {
        chat.addReply(bot);
      }
      // "bas" ya "ruko" akela bola ho to band
      if (CommandService.isStop(user)) _closeLive('Theek hai, Live band.');
    };
    live.onTool = (name, args) => _liveTool(live, name, args);
    live.onClosed = (reason) {
      if (!mine()) return;
      chat.addReply(reason);
      _closeLive(reason);
    };

    // Voice Studio wali awaaz phone ki hoti hai, Live me nahi chalti
    final why = await live.start(
      apiKey: ApiKey.value,
      voice: voice.geminiVoice,
      prompt: _livePrompt(),
      tools: [
        for (final t in AgentService.tools)
          if (!_notInLive.contains(t['name'])) t
      ],
    );
    if (run != _run || !mine()) return;
    if (why != null) {
      _live = null;
      chat.addLocal(heard, why);
      await _sayAndStop(why);
      return;
    }
    chat.addLocal(heard,
        'Live chalu hai. Band karne ke liye Stop dabao ya "live band karo" bolo.');
    orb = OrbState.listening;
    transcript = 'Live hoon, boliye...';
    notifyListeners();
  }

  Future<void> _closeLive(String say) async {
    if (_live == null) return;
    await stop();
    _cancelled = false;
    await _sayAndStop(say);
  }

  Future<String> _liveTool(
      LiveService live, String name, Map<String, dynamic> args) async {
    if (name == 'switch_agent') {
      final next = AgentTeam.find('${args['name']}');
      if (next == null) return 'There is no teammate with that name.';
      final said = live.heard;
      // naya agent apna intro de, fir Live usi ki awaaz me dobara chalu
      Future(() async {
        if (!identical(_live, live)) return;
        await summon(next,
            heard: said.isEmpty ? '${next.name} ko bulao' : said,
            then: () => _startLive(''));
      });
      return '';
    }
    if (_notInLive.contains(name)) return _sayNotInLive;
    final cmd = await AgentService.build(
      [
        {'name': name, 'args': args}
      ],
      memories: List.of(chat.memories),
      remember: chat.addMemory,
      forget: chat.removeMemory,
    );
    if (!identical(_live, live)) return '';
    if (cmd is ScreenCmd ||
        cmd is ContactCmd ||
        SocialService.needsConfirm(cmd.reply)) {
      return _sayNotInLive;
    }
    // doosra app khulne ya gaana bajne wala kaam: Live band karke karo
    const leaves = {
      'open_app', 'play_music', 'youtube_search', 'maps_search', 'web_search',
      'open_settings',
    };
    final music = name == 'media_control' && args['action'] != 'pause';
    if ((leaves.contains(name) || music) && cmd.reply.startsWith('Theek hai')) {
      final said = live.heard;
      Future(() async {
        if (!identical(_live, live)) return;
        await stop();
        _cancelled = false;
        chat.addLocal(said.isEmpty ? 'Live hukm' : said, cmd.reply);
        await _runCommand(cmd);
      });
      return cmd.reply;
    }
    await cmd.run();
    return SocialService.takeProblem() ??
        RoutineService.takeProblem() ??
        cmd.reply;
  }

  Future<void> _handleFinal(String text) async {
    if (_cancelled) return;
    final t = text.trim();
    if (t.isEmpty) {
      await stop();
      return;
    }
    if (_pending != null) {
      await _answerPending(t);
      return;
    }
    if ((handsFree || _remote) && CommandService.isStop(t)) {
      await stop();
      return;
    }
    if (_wantsLive(t)) {
      await _startLive(t);
      return;
    }
    if (await _tryCall(t)) return;
    _mood = Mood.delivery(t);
    _syncVoice();
    // "agent mode ..." seedha agent loop
    final task = AgentLoop.parse(t);
    if (task != null) {
      chat.addLocal(t, task.reply);
      await _runCommand(task);
      return;
    }
    // jawab wala message sabse pehle: usme "phir" ya "alarm" jaise shabd ho sakte hain
    final answering = ReplyService.parse(t);
    if (answering != null) {
      final back = await answering.resolve();
      if (_cancelled) return;
      chat.addLocal(t, _style.inCharacter(back.reply));
      await _runCommand(back);
      return;
    }

    transcript = t;
    orb = OrbState.thinking;
    notifyListeners();

    // "phir" se jude kai step wale kaam
    final routine = await RoutineService.parse(t);
    if (_cancelled) return;
    if (routine != null) {
      chat.addLocal(t, routine.reply);
      await _runCommand(routine);
      return;
    }

    // screen padho, scroll, back, home
    final screen = ScreenService.match(t);
    if (screen != null) {
      await _runScreen(t, screen);
      return;
    }
    // "like button dabao"
    final label =
        ClockService.isReminder(t) ? null : ScreenService.tapLabel(t);
    if (label != null) {
      await _runScreen(t, 'tap', label);
      return;
    }

    // battery, time, reminder list, good morning / good night
    final info = await InfoService.command(t, memories: chat.memories);
    if (_cancelled) return;
    if (info != null) {
      chat.addLocal(t, info.reply);
      await _runCommand(info);
      return;
    }

    // ek se zyada kaam wale vakya seedhe AI agent ke paas jaate hain
    final toAgent = AgentService.isCompound(t) ||
        (AgentService.isMemory(t) && !ClockService.isReminder(t));
    // "saade paanch baje" jaisi baat ko alarm/volume ke liye seedha karo
    final heard = Heard.numbers(t);
    // "message bhejo ki alarm laga lena" me alarm nahi lagana
    final aboutMessage =
        RegExp(r'message|msg|मैसेज|whatsapp|व्हाट्स|वॉट्स|वाट्स')
            .hasMatch(heard);
    // lambi ya "ke baare me" wali baat me sirf ek shabd dekhkar kaam mat karo
    final chatty = heard.split(RegExp(r'\s+')).length > 10 ||
        RegExp(r'ba+re (me|mein)|के बारे').hasMatch(heard.toLowerCase());
    dynamic cmd = toAgent
        ? null
        : ClockService.isReminder(t)
            ? ClockService.parse(heard)
            : (aboutMessage ? null : ClockService.parse(heard)) ??
                QuickCommands.parse(t) ??
                SocialService.parse(t) ??
                (chatty ? null : PhoneService.parse(heard)) ??
                CommandService.parse(t, hindi: chat.locale == 'hi_IN');
    // "calculator kholo": phone ka koi bhi app, bina AI ke
    if (cmd == null && !toAgent && !ClockService.isReminder(t)) {
      cmd = await QuickCommands.openApp(t);
      if (_cancelled) return;
    }

    if (cmd is ContactCmd) {
      cmd = await cmd.resolve();
      if (_cancelled) return;
    }

    if (cmd != null) {
      chat.addLocal(t, _style.inCharacter(cmd.reply as String));
      await _runCommand(cmd);
      return;
    }

    final reply = await chat.sendMessage(t, useTools: true);
    if (_cancelled) return;
    if (reply.isEmpty) {
      await stop();
      return;
    }
    final action = chat.action;
    if (action is SwitchCmd) {
      final after = action.then;
      await summon(action.agent,
          then: after == null ? null : () => _runCommand(after));
      return;
    }
    if (action is ScreenCmd) {
      await action.run();
      if (_cancelled) return;
      await _runScreen(t, action.action, action.label, true);
      return;
    }
    if (action != null) {
      await _runCommand(action);
      return;
    }

    orb = OrbState.speaking;
    transcript = reply;
    notifyListeners();

    await _say(reply);
    if (_cancelled) return;

    if (handsFree) {
      if (_bgPaused && background) _goRemote();
      await _listen();
    } else {
      await stop();
    }
  }

  Future<void> stop() async {
    // app samne ho to ye user ka Stop hai; app peeche jaane wala stop steps nahi rokta
    if (!_bgPaused) RoutineService.cancel();
    _run++;
    _screenTask = false;
    _performing = false;
    _cancelled = true;
    _pending = null;
    _wakeActive = false;
    intro = null;
    if (_mood.isNotEmpty) {
      _mood = '';
      _syncVoice();
    }
    if (_remote) {
      _remote = false;
      WakeService.done();
    }
    final live = _live;
    _live = null;
    if (live != null) await live.stop();
    await voice.stopAll();
    orb = OrbState.idle;
    transcript = '';
    notifyListeners();
    if (wakeMode && !_bgPaused) {
      Future.delayed(const Duration(milliseconds: 500), _startWake);
    }
  }
}
