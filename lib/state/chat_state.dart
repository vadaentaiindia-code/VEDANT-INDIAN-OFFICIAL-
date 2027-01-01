import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agents.dart';
import '../models/message.dart';
import '../services/agent_loop.dart';
import '../services/agent_service.dart';
import '../services/agent_team.dart';
import '../services/clock_service.dart';
import '../services/error_text.dart';
import '../services/gemini_service.dart';
import '../services/info_service.dart';
import '../services/mood.dart';
import '../services/social_service.dart';
import '../services/speaking_style.dart';

class ChatState extends ChangeNotifier {
  final _gemini = GeminiService();

  List<ChatMessage> messages = [];
  List<ChatSession> sessions = [];
  List<String> memories = [];
  bool loading = false;
  bool get premium => true; // sab features free
  int replyStyle = 0;
  String locale = 'hi_IN';
  Agent agent = kAgents.first;

  final Map<String, double> _vr = {};
  final Map<String, double> _vp = {};

  double get rate => _vr[agent.id] ?? agent.rate;
  double get pitch => _vp[agent.id] ?? agent.pitch;

  ChatState() {
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      memories = p.getStringList('mem') ?? [];
      replyStyle = p.getInt('replyStyle') ?? 0;
      locale = p.getString('locale') ?? 'hi_IN';
      final aid = p.getString('agent');
      agent = kAgents.firstWhere((a) => a.id == aid, orElse: () => kAgents.first);
      final raw = p.getString('sessions');
      if (raw != null) {
        sessions = (jsonDecode(raw) as List)
            .map((e) => ChatSession.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      final cur = p.getString('current');
      if (cur != null) {
        messages = ChatSession.fromJson(
                Map<String, dynamic>.from(jsonDecode(cur)))
            .messages;
      }
      final v = p.getString('voice');
      if (v != null) {
        final m = Map<String, dynamic>.from(jsonDecode(v));
        m.forEach((k, val) {
          _vr[k] = (val[0] as num).toDouble();
          _vp[k] = (val[1] as num).toDouble();
        });
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList('mem', memories);
      await p.setInt('replyStyle', replyStyle);
      await p.setString('locale', locale);
      await p.setString('agent', agent.id);
      await p.setString(
          'sessions', jsonEncode(sessions.map((s) => s.toJson()).toList()));
      await p.setString(
          'current',
          jsonEncode(ChatSession(
            title: 'current',
            agentId: agent.id,
            messages: List.of(messages),
          ).toJson()));
      final v = <String, List<double>>{};
      for (final k in _vr.keys) {
        v[k] = [_vr[k]!, _vp[k] ?? 1.0];
      }
      await p.setString('voice', jsonEncode(v));
    } catch (_) {}
  }

  // agent badalne ke baad AI ko pichhle agent ki baatein na bhejen,
  // warna wo uska naam aur andaaz utha leta hai
  int _from = 0;

  /// Har agent ko apna naam pakka yaad rahe.
  static String identity(Agent a) =>
      'Your name is ${a.name}. If you say your name or who you are, use only this name. '
      'Earlier replies in this chat may be from a different assistant with another name; '
      'never take that name or its way of speaking.';

  void setAgent(Agent a) {
    if (a.id != agent.id) _from = messages.length;
    agent = a;
    _save();
    notifyListeners();
  }

  void setReplyStyle(int v) {
    replyStyle = v;
    _save();
    notifyListeners();
  }

  void setLocale(String v) {
    locale = v;
    _save();
    notifyListeners();
  }

  void setVoice(double r, double p) {
    _vr[agent.id] = r;
    _vp[agent.id] = p;
    _save();
    notifyListeners();
  }

  void newChat() {
    if (loading) return;
    if (messages.isNotEmpty) {
      final first = messages.firstWhere((m) => m.isUser,
          orElse: () => messages.first);
      sessions.insert(
        0,
        ChatSession(
          title: first.text,
          agentId: agent.id,
          messages: List.of(messages),
        ),
      );
      if (sessions.length > 50) sessions.removeLast();
    }
    messages = [];
    _from = 0;
    _save();
    notifyListeners();
  }

  void deleteSession(ChatSession s) {
    sessions.remove(s);
    _save();
    notifyListeners();
  }

  void addMemory(String t) {
    final v = t.trim();
    if (v.isEmpty || memories.contains(v)) return;
    memories.insert(0, v);
    if (memories.length > 60) memories.removeLast();
    _save();
    notifyListeners();
  }

  void removeMemory(String t) {
    memories.remove(t);
    _save();
    notifyListeners();
  }

  // "forget it" ya "bhool jao yaar" se yaadein na mitein
  static const _vague = {
    'it', 'that', 'this', 'all', 'about it', 'yaar', 'sab', 'kuch', 'ye', 'yeh',
    'wo', 'woh', 'ab', 'mat', 'ise', 'isko', 'use', 'usko', 'इसे', 'ये', 'वो',
    'यार', 'सब', 'कुछ', 'मत',
  };

  void forgetMemory(String q) {
    final key = q.trim().toLowerCase().replaceAll(RegExp(r'[.!?।]+$'), '');
    if (key.length < 3 || _vague.contains(key)) return;
    memories.removeWhere((m) => m.toLowerCase().contains(key));
    _save();
    notifyListeners();
  }

  void clearMemory() {
    memories.clear();
    _save();
    notifyListeners();
  }

  String _prompt() {
    const lens = [
      'Keep replies very short (1-2 sentences), ideal for voice.',
      'Keep replies concise.',
      'Give detailed, well-structured replies.',
    ];
    final mem = memories.isEmpty
        ? ''
        : '\nKnown facts about the user: ${memories.join('; ')}.';
    return '${agent.prompt}\n${identity(agent)}\n${AgentTeam.roster(agent)}\n'
        '${lens[replyStyle]}\n'
        'Reply in the same language the user used (Hindi, English or Hinglish).\n'
        '${Mood.rule}\n'
        '${SpeakingStyle.of(agent.id).promptRules}$mem';
  }

  /// Aakhri jawab badlo (screen wale kaam ka nateeja baad me aata hai).
  void setLastReply(String text) {
    if (messages.isEmpty || messages.last.isUser) return;
    messages.last = ChatMessage(text, isUser: false);
    _save();
    notifyListeners();
  }

  /// App ke likhe jawab is agent ki boli me: Meera "rahi hoon" bole.
  String _voiced(String reply) =>
      SpeakingStyle.of(agent.id).inCharacter(reply);

  /// Bina sawaal ke ek aur jawab, jaise "contact nahi mila".
  void addReply(String text) {
    messages.add(ChatMessage(_voiced(text), isUser: false));
    _save();
    notifyListeners();
  }

  static final _rememberRe = RegExp(
      r'(yaad rakh(?:o|na)?|yaad kar ?lo|remember(?: that)?|याद रख(?:ो|ना)?|याद कर ?लो)(?:\s+(?:that|ki|कि))?\s+(?<m>.+)$',
      caseSensitive: false,
      dotAll: true);

  static final _forgetRe = RegExp(
      r'(bhool ja(?:o|na)?|bhul ja(?:o|na)?|forget(?: that)?|भूल जा(?:ओ|ना)?)(?:\s+(?:that|ki|कि))?\s+(?<m>.+)$',
      caseSensitive: false,
      dotAll: true);
  
    void addLocal(String userText, String replyText) {
    final u = userText.trim();
    if (u.isEmpty) return;
    messages.add(ChatMessage(u, isUser: true));
    messages.add(ChatMessage(_voiced(replyText), isUser: false));
    _save();
    notifyListeners();
  }

  /// Pichle jawab me AI ne jo phone action maanga (voice agent).
  ClockCmd? action;

  ClockCmd? _pendingTyped;

  /// Type kiya hua message: jawab bhi aur phone ke kaam bhi.
  Future<void> sendTyped(String text) async {
    final t = text.trim();
    if (t.isEmpty || loading) return;

    final waiting = _pendingTyped;
    _pendingTyped = null;
    // "haan" tabhi maanein jab sawaal abhi bhi aakhri message ho
    if (waiting != null &&
        messages.isNotEmpty &&
        messages.last.text == _voiced(waiting.reply)) {
      // keyboard aksar "haan" ko "hai" bana deta hai
      final answer = const {'hai', 'है'}.contains(t.toLowerCase())
          ? true
          : AgentService.yesNo(t);
      if (answer != null) {
        addLocal(t, answer ? 'Theek hai.' : 'Cancel kar diya.');
        if (answer) await _runAction(waiting);
        return;
      }
    }

    final call = AgentTeam.match(t);
    if (call != null && !(call.hello && call.agent.id == agent.id)) {
      final show = AgentTeam.onSwitch;
      if (show != null) {
        await show(call.agent, t);
      } else {
        setAgent(call.agent);
        addLocal(t, AgentTeam.intro(call.agent, hindi: locale == 'hi_IN'));
      }
      if (call.rest.isNotEmpty) await sendTyped(call.rest);
      return;
    }

    final task = AgentLoop.parse(t);
    if (task != null) {
      addLocal(t, task.reply);
      _pendingTyped = task;
      return;
    }

    final info = await InfoService.command(t, memories: memories);
    if (info != null) {
      addLocal(t, info.reply);
      if (SocialService.needsConfirm(info.reply)) {
        _pendingTyped = info;
      } else {
        await _runAction(info);
      }
      return;
    }

    await sendMessage(t, useTools: true);
    final a = action;
    if (a == null) return;
    if (a is ScreenCmd) {
      // app khud saamne hai, to doosri screen ka kaam mic se hi hota hai
      await _runAction(a);
      setLastReply('Screen wala kaam mic se bolkar karaiye.');
      return;
    }
    if (SocialService.needsConfirm(a.reply)) {
      _pendingTyped = a;
    } else {
      await _runAction(a);
    }
  }

  Future<void> _runAction(ClockCmd cmd) async {
    try {
      await cmd.run();
      final problem = SocialService.takeProblem();
      if (problem != null) addReply(problem);
    } catch (_) {
      addReply('Ye command abhi nahi chal payi.');
    }
  }

  Future<String> sendMessage(String text, {bool useTools = false}) async {
    action = null;
    final t = text.trim();
    if (t.isEmpty || loading) return '';
    messages.add(ChatMessage(t, isUser: true));

    final mem = _rememberRe.firstMatch(t);
    final fg = _forgetRe.firstMatch(t);
    // AI ne memory tool chalaya to wahi sahi hai, warna ye seedha niyam
    var aiSaved = false, aiForgot = false;
    void plain() {
      if (mem != null && !aiSaved) addMemory(mem.namedGroup('m')!);
      if (fg != null && !aiForgot) forgetMemory(fg.namedGroup('m')!);
    }

    if (!useTools) plain();

    loading = true;
    _save();
    notifyListeners();

    var start = messages.length > 20 ? messages.length - 20 : 0;
    if (_from > start && _from < messages.length) start = _from;
    final recent = messages.sublist(start);
    final history = recent
        .map((m) => {'role': m.isUser ? 'user' : 'model', 'text': m.text})
        .toList();

    String reply;
    try {
      reply = await _gemini.send(
        history: history,
        systemPrompt:
            useTools ? '${_prompt()}\n${AgentService.rules()}' : _prompt(),
        tools: useTools ? AgentService.tools : null,
      );
      if (useTools && !_gemini.failed && _gemini.calls.isNotEmpty) {
        aiSaved = _gemini.calls.any((c) => c['name'] == 'save_memory');
        aiForgot = _gemini.calls.any((c) => c['name'] == 'delete_memory');
        action = await AgentService.build(
          _gemini.calls,
          memories: List.of(memories),
          remember: addMemory,
          forget: removeMemory,
        );
        reply = action!.reply;
      }
    } catch (e) {
      reply = friendlyError(e);
    }
    if (useTools) plain();
    // AI ke apne jawab jaise hain waise; phone ke kaam wale jawab agent ki boli me
    messages.add(ChatMessage(
        action != null && reply == action!.reply ? _voiced(reply) : reply,
        isUser: false));
    loading = false;
    _save();
    notifyListeners();
    return reply;
  }
}
