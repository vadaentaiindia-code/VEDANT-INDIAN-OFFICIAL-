import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_shell.dart';
import '../services/api_key.dart';
import '../state/assistant_state.dart';
import '../state/chat_state.dart';
import '../theme.dart';
import '../widgets/app_intro.dart';

/// App ka darwaza: pehle intro animation, pehli baar setup, fir app.
class StartGate extends StatefulWidget {
  const StartGate({super.key});
  @override
  State<StartGate> createState() => _StartGateState();
}

class _StartGateState extends State<StartGate> {
  bool _intro = true;
  bool _setup = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!(p.getBool('setupDone') ?? false) && mounted) {
        setState(() => _setup = true);
      }
    } catch (_) {}
  }

  Future<void> _finish() async {
    setState(() => _setup = false);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('setupDone', true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    // bolkar jagaya gaya ho to animation aur setup beech me na aayein
    final busy = context.select<AssistantState, bool>(
        (a) => a.orb != OrbState.idle || a.intro != null);
    if (busy) _intro = false;
    return Stack(
      fit: StackFit.expand,
      children: [
        const AppShell(),
        if (_setup && !busy) SetupScreen(onDone: _finish),
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _intro
                ? AppIntro(
                    onDone: () {
                      if (mounted) setState(() => _intro = false);
                    },
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _Step {
  /// permission ka naam, ya 'hello', 'key', 'done'
  final String id;
  final IconData icon;
  final String title, why, how;

  /// Bolne wala vakya. Isme koi agent ka naam nahi, warna khula mic jaag jaayega.
  final String say;
  const _Step(this.id, this.icon, this.title, this.why, this.how, this.say);
}

const _hello = _Step(
    'hello',
    Icons.waving_hand_rounded,
    'Namaste!',
    'Shuru karne se pehle kuch cheezein chalu karni hongi. Har ek ka kaam bataya jayega.',
    'Jo abhi na chahiye, us par "Baad me" dabayein.',
    'नमस्ते! शुरू करने से पहले कुछ चीज़ें चालू करनी होंगी। हर एक का काम बताया जाएगा। जो न चाहिए, उस पर बाद में दबा दीजिए।');

const _perms = <_Step>[
  _Step(
      'mic',
      Icons.mic_rounded,
      'Microphone',
      'Aapki awaaz sunne ke liye. Iske bina bolkar kuch nahi ho sakta.',
      'Button dabayein, phir popup me anumati dein.',
      'माइक चालू कीजिए। बटन दबाकर अनुमति दीजिए, तभी आपकी आवाज़ सुनाई देगी।'),
  _Step(
      'notify',
      Icons.notifications_rounded,
      'Notifications',
      'Reminder aap tak pahunchane ke liye.',
      'Khulne wale page par notification ON karke wapas aayein.',
      'नोटिफिकेशन चालू कीजिए, ताकि रिमाइंडर आप तक पहुँचें।'),
  _Step(
      'contacts',
      Icons.contacts_rounded,
      'Contacts',
      'Naam lekar call aur message karne ke liye.',
      'Popup me Allow dabayein.',
      'कॉन्टैक्ट की अनुमति दीजिए, ताकि नाम लेते ही कॉल और मैसेज हो सके।'),
  _Step(
      'call',
      Icons.call_rounded,
      'Phone call',
      'Bolte hi seedha call lagane ke liye.',
      'Popup me Allow dabayein.',
      'फ़ोन कॉल की अनुमति दीजिए, ताकि बोलते ही कॉल लग जाए।'),
  _Step(
      'location',
      Icons.location_on_rounded,
      'Location',
      'Aapke shehar ka mausam aur aap kahan hain, ye batane ke liye.',
      'Popup me anumati dein.',
      'लोकेशन दीजिए, ताकि आपके शहर का मौसम बताया जा सके।'),
  _Step(
      'notifyRead',
      Icons.mark_chat_unread_rounded,
      'Notification padhna',
      'Aaye message sunne aur bolkar reply karne ke liye. OTP aur bank wali nahi sunayi jaati.',
      'List me VEDANT AI ke aage switch ON karein, phir wapas aayein.',
      'इससे आए हुए मैसेज सुन सकते हैं और बोलकर जवाब दे सकते हैं। सूची में इस ऐप को चालू कीजिए।'),
  _Step(
      'accessibility',
      Icons.accessibility_new_rounded,
      'Accessibility',
      'Screen padhna, scroll, button dabana, gaana chalana aur WhatsApp bhejne ke liye.',
      'Installed apps me VEDANT AI chunkar ON karein. "Restricted setting" aaye to App info me ⋮ dabakar "Allow restricted settings" chunein.',
      'एक्सेसिबिलिटी से स्क्रीन पढ़ना, स्क्रॉल करना और बटन दबाना होता है। इंस्टॉल्ड ऐप्स में जाकर इस ऐप को चालू कीजिए।'),
  _Step(
      'overlay',
      Icons.layers_rounded,
      'Doosre apps ke upar dikhna',
      'Aap kisi bhi app me hon, bulane par jawab mile.',
      'List me VEDANT AI chunkar ON karein.',
      'दूसरे ऐप के ऊपर दिखने की अनुमति दीजिए, ताकि आप कहीं भी हों, बुलाने पर जवाब मिले।'),
  _Step(
      'assistant',
      Icons.assistant_rounded,
      'Default assistant',
      'Power button dabakar bulane ke liye. Ye zaroori nahi hai.',
      'Digital assistant app me VEDANT AI chunein.',
      'चाहें तो इसे डिफ़ॉल्ट असिस्टेंट बनाइए, फिर पावर बटन दबाकर बुला सकेंगे। यह ज़रूरी नहीं है।'),
  _Step(
      'alarm',
      Icons.alarm_rounded,
      'Exact alarm',
      'Reminder sahi time par bajne ke liye.',
      'Khulne wale page par ON karein.',
      'सही समय पर याद दिलाने के लिए अलार्म की अनुमति चालू कीजिए।'),
  _Step(
      'battery',
      Icons.battery_saver_rounded,
      'Battery ki rok hatana',
      'Taaki phone app ko peeche band na kare.',
      'Popup me Allow dabayein.',
      'बैटरी की रोक हटाइए, ताकि फ़ोन इस ऐप को पीछे से बंद न करे।'),
];

const _key = _Step(
    'key',
    Icons.key_rounded,
    'Gemini API key',
    'Sawaalon ke jawab aur samajhdaari isi se aati hai.',
    'Key wala page kholein, key banakar copy karein, phir yahan "Paste" dabayein.',
    'अब ए पी आई की। इसी से सवालों के जवाब आते हैं। पन्ना खोलकर की कॉपी कीजिए और यहाँ पेस्ट कीजिए।');

const _done = _Step(
    'done',
    Icons.check_rounded,
    'Sab tayyar!',
    'Neeche ka mic dabayein aur jise chahein naam lekar bulayein.',
    'Jaise: "Friday ko bulao", "torch jalao", "Ravi ko call karo".',
    'सब तैयार है! नीचे वाला माइक दबाइए और बोलिए।');

/// Ek ek permission, bolkar samjhate hue.
class SetupScreen extends StatefulWidget {
  final VoidCallback onDone;

  /// Settings se dobara kholne par pehle se chalu cheezein bhi dikhao.
  final bool all;
  const SetupScreen({super.key, required this.onDone, this.all = false});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _ch = MethodChannel('vedant/accessibility');

  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);
  final _name = TextEditingController();
  final _keyText = TextEditingController();

  List<_Step> _steps = const [_hello];
  Map<String, bool> _on = {};
  int _i = 0;
  bool _ready = false;
  bool _mute = false;
  Timer? _next;
  AssistantState? _av;

  _Step get _step => _steps[_i];
  bool get _granted => _on[_step.id] == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _av = context.read<AssistantState>();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _next?.cancel();
    _pulse.dispose();
    _name.dispose();
    _keyText.dispose();
    // jagaye jaane par beech me band hua ho to us awaaz ko mat roko
    if (_av?.orb == OrbState.idle) _av?.voice.stopAll();
    super.dispose();
  }

  Future<Map<String, bool>> _states() async {
    try {
      return await _ch.invokeMapMethod<String, bool>('permissions') ?? {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _start() async {
    final on = await _states();
    if (!mounted) return;
    setState(() {
      _on = on;
      _steps = [
        _hello,
        for (final p in _perms)
          if (on.containsKey(p.id) && (widget.all || on[p.id] != true)) p,
        if (widget.all || ApiKey.value.isEmpty) _key,
        _done,
      ];
      _ready = true;
    });
    // intro animation khatam hone ke baad bolo
    _next = Timer(Duration(milliseconds: widget.all ? 300 : 3200), _narrate);
  }

  Future<void> _narrate() async {
    final av = _av;
    if (_mute || av == null || !mounted || av.orb != OrbState.idle) return;
    final chat = context.read<ChatState>();
    try {
      await av.voice.speak(_step.say, rate: chat.rate, pitch: chat.pitch);
    } catch (_) {}
  }

  // phone ki settings ya popup se wapas aate hi jaanch
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _recheck();
    // Accessibility jaisi service judne me ek pal leti hai
    Timer(const Duration(milliseconds: 900), _recheck);
  }

  Future<void> _recheck() async {
    final was = _granted;
    final on = await _states();
    if (!mounted || on.isEmpty || !_ready) return;
    setState(() => _on = on);
    if (!was && _granted) {
      final at = _i;
      _next?.cancel();
      _next = Timer(const Duration(milliseconds: 1100), () {
        if (mounted && _i == at) _go(at + 1);
      });
    }
  }

  void _go(int to) {
    if (to < 0 || to >= _steps.length) return;
    _next?.cancel();
    FocusScope.of(context).unfocus();
    setState(() => _i = to);
    _narrate();
  }

  Future<void> _fix(String key) async {
    try {
      await _ch.invokeMethod('fix', {'key': key});
    } catch (_) {}
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData('text/plain');
    final t = d?.text?.trim() ?? '';
    if (t.isNotEmpty && mounted) setState(() => _keyText.text = t);
  }

  void _primary() {
    switch (_step.id) {
      case 'hello':
        final name = _name.text.trim();
        if (name.isNotEmpty) {
          final chat = context.read<ChatState>();
          for (final m in List.of(chat.memories)) {
            if (m.startsWith('User ka naam ')) chat.removeMemory(m);
          }
          chat.addMemory('User ka naam $name hai');
        }
        _go(_i + 1);
        break;
      case 'key':
        final k = _keyText.text.trim();
        if (k.isNotEmpty) ApiKey.save(k);
        _go(_i + 1);
        break;
      case 'done':
        widget.onDone();
        break;
      default:
        _granted ? _go(_i + 1) : _fix(_step.id);
    }
  }

  String get _primaryLabel {
    switch (_step.id) {
      case 'hello':
        return 'Shuru karein';
      case 'key':
        return 'Save karke aage';
      case 'done':
        return 'App kholein';
      default:
        return _granted ? 'Aage badhein' : 'Chalu karein';
    }
  }

  InputDecoration _box(String hint, Color c) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white.withOpacity(0.07),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c, width: 1.6),
        ),
      );

  Widget _badge(Color c1, Color c2) {
    final granted = _granted;
    final icon = _step.icon;
    return AnimatedBuilder(
        animation: _pulse,
        builder: (_, __) => Container(
          width: 128,
          height: 128,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: granted
                  ? const [Color(0xFF4ADE80), Color(0xFF16A34A)]
                  : [c1, c2],
            ),
            boxShadow: [
              BoxShadow(
                color: (granted ? const Color(0xFF4ADE80) : c1)
                    .withOpacity(0.25 + 0.3 * _pulse.value),
                blurRadius: 24 + 28 * _pulse.value,
                spreadRadius: 2 + 6 * _pulse.value,
              ),
            ],
          ),
          child: Icon(granted ? Icons.check_rounded : icon,
              size: 60, color: AppColors.onAcc),
        ),
      );
  }

  Widget _body(Color c1, Color c2) {
    final s = _step;
    return Column(
      key: ValueKey(s.id),
      children: [
        const SizedBox(height: 24),
        _badge(c1, c2),
        const SizedBox(height: 28),
        Text(s.title,
            textAlign: TextAlign.center,
            style: sora(size: 26, weight: FontWeight.w700)),
        const SizedBox(height: 12),
        Text(s.why,
            textAlign: TextAlign.center,
            style: inter(size: 15, height: 1.5)),
        const SizedBox(height: 10),
        Text(_granted ? 'Ho gaya, ye chalu hai.' : s.how,
            textAlign: TextAlign.center,
            style: inter(
                size: 13, height: 1.5, color: AppColors.textSecondary)),
        if (s.id == 'hello') ...[
          const SizedBox(height: 22),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: _box('Aapka naam (chaho to)', c1),
          ),
        ],
        if (s.id == 'key') ...[
          const SizedBox(height: 22),
          TextField(
            controller: _keyText,
            obscureText: true,
            decoration: _box(
                ApiKey.value.isEmpty ? 'Key yahan paste karein' : 'Key pehle se save hai',
                c1),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await launchUrl(
                        Uri.parse('https://aistudio.google.com/apikey'),
                        mode: LaunchMode.externalApplication);
                  } catch (_) {}
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Key wala page'),
              ),
              OutlinedButton.icon(
                onPressed: _paste,
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                label: const Text('Paste'),
              ),
            ],
          ),
        ],
        if (s.id == 'accessibility' && !_granted) ...[
          const SizedBox(height: 10),
          TextButton(
              onPressed: () => _fix('appinfo'),
              child: const Text('App info kholo')),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<ChatState>().agent;
    final optional = _step.id != 'hello' && _step.id != 'done' && !_granted;

    return PopScope(
      canPop: _i == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_i - 1);
      },
      child: Scaffold(
        backgroundColor: a.skin.bg,
        body: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.5),
              radius: 1.2,
              colors: [a.skin.deep, a.skin.bg],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _ready ? (_i + 1) / _steps.length : 0,
                            minHeight: 6,
                            color: a.c1,
                            backgroundColor: Colors.white.withOpacity(0.12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${_i + 1}/${_steps.length}',
                          style: inter(
                              size: 12, color: AppColors.textSecondary)),
                      IconButton(
                        tooltip: 'Awaaz',
                        onPressed: () {
                          setState(() => _mute = !_mute);
                          _mute ? _av?.voice.stopAll() : _narrate();
                        },
                        icon: Icon(_mute
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: _body(a.c1, a.c2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: a.c1,
                            foregroundColor: AppColors.onAcc,
                          ),
                          onPressed: _ready ? _primary : null,
                          child: Text(_primaryLabel,
                              style: sora(
                                  size: 16,
                                  weight: FontWeight.w700,
                                  color: AppColors.onAcc)),
                        ),
                      ),
                      SizedBox(
                        height: 44,
                        child: optional
                            ? TextButton(
                                onPressed: () => _go(_i + 1),
                                child: Text('Baad me',
                                    style: inter(
                                        size: 14,
                                        color: AppColors.textSecondary)),
                              )
                            : _step.id == 'hello'
                                ? TextButton(
                                    onPressed: widget.onDone,
                                    child: Text('Poora setup chhodein',
                                        style: inter(
                                            size: 13,
                                            color: AppColors.textSecondary)),
                                  )
                                : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
