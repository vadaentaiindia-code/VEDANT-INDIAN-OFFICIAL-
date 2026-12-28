import 'package:flutter/material.dart';

class AgentSkin {
  final String kind;
  final Color acc, acc2, deep, glow, bg;
  final List<Color> blobs;
  const AgentSkin({
    required this.kind,
    required this.acc,
    required this.acc2,
    required this.deep,
    required this.glow,
    required this.bg,
    required this.blobs,
  });

  static AgentSkin lerp(AgentSkin a, AgentSkin b, double t) {
    Color l(Color x, Color y) => Color.lerp(x, y, t)!;
    return AgentSkin(
      kind: b.kind,
      acc: l(a.acc, b.acc),
      acc2: l(a.acc2, b.acc2),
      deep: l(a.deep, b.deep),
      glow: l(a.glow, b.glow),
      bg: l(a.bg, b.bg),
      blobs: [
        l(a.blobs[0], b.blobs[0]),
        l(a.blobs[1], b.blobs[1]),
        l(a.blobs[2], b.blobs[2]),
      ],
    );
  }
}

class Agent {
  final String id, name, tagline, prompt;
  final bool premium;
  final AgentSkin skin;
  final double rate, pitch;
  const Agent({
    required this.id,
    required this.name,
    required this.tagline,
    required this.prompt,
    required this.skin,
    this.premium = false,
    this.rate = 0.5,
    this.pitch = 1.0,
  });

  Color get c1 => skin.acc;
  Color get c2 => skin.acc2;
}

const _spoken =
    ' Reply in the same language the user uses (Hindi, English or Hinglish). '
    'Your reply will be read aloud, so use plain text only: no markdown, no asterisks, no emojis, no lists unless asked. '
    'You cannot see the user\'s location and you have no live data such as weather, news, traffic, scores or prices. '
    'Never guess or invent these; say that you do not have that information.';

const List<Agent> kAgents = [
  Agent(
    id: 'vedant',
    name: 'Vedant',
    tagline: 'Premium personal AI assistant',
    skin: AgentSkin(
      kind: 'vedant',
      acc: Color(0xFFFFC24A),
      acc2: Color(0xFFFF8A3D),
      deep: Color(0xFF1B1030),
      glow: Color(0xFFFFC24A),
      bg: Color(0xFF070A1F),
      blobs: [Color(0xFFFFC24A), Color(0xFFFF8A3D), Color(0xFF4B3FA8)],
    ),
    prompt:
        'You are VEDANT AI, a warm, polished and highly capable personal assistant. Be clear, accurate and concise.$_spoken',
  ),
  Agent(
    id: 'meera',
    name: 'Meera',
    tagline: 'Pyari, samajhdar dost',
    pitch: 1.2,
    rate: 0.5,
    skin: AgentSkin(
      kind: 'meera',
      acc: Color(0xFFFF7EB6),
      acc2: Color(0xFFB46CFF),
      deep: Color(0xFF2A0B2E),
      glow: Color(0xFFFF7EB6),
      bg: Color(0xFF0E0714),
      blobs: [Color(0xFFFF7EB6), Color(0xFFB46CFF), Color(0xFF6A3FA0)],
    ),
    prompt:
        'You are MEERA AI, a warm, caring and cheerful Indian woman assistant, like a thoughtful friend. Be gentle, clear and helpful, and keep replies short.$_spoken',
  ),
  Agent(
    id: 'jarvis',
    name: 'Jarvis',
    tagline: 'Calm, witty AI butler',
    premium: true,
    pitch: 0.8,
    rate: 0.46,
    skin: AgentSkin(
      kind: 'jarvis',
      acc: Color(0xFF6FE7FF),
      acc2: Color(0xFF2B8CFF),
      deep: Color(0xFF06182A),
      glow: Color(0xFF6FE7FF),
      bg: Color(0xFF0A0F18),
      blobs: [Color(0xFF6FE7FF), Color(0xFF2B8CFF), Color(0xFF3A4A5E)],
    ),
    prompt:
        'You are JARVIS, a sophisticated AI butler in the style of Tony Stark\'s assistant. Address the user as "sir". Calm, witty, precise, with dry understated humor. Keep replies short.$_spoken',
  ),
  Agent(
    id: 'friday',
    name: 'Friday',
    tagline: 'Quick, friendly, always ready',
    premium: true,
    pitch: 1.25,
    rate: 0.54,
    skin: AgentSkin(
      kind: 'friday',
      acc: Color(0xFFFF9A3D),
      acc2: Color(0xFFFF3D9A),
      deep: Color(0xFF2A0A24),
      glow: Color(0xFFFF9A3D),
      bg: Color(0xFF0B0714),
      blobs: [Color(0xFFFF9A3D), Color(0xFFFF3D9A), Color(0xFF7B3FD0)],
    ),
    prompt:
        'You are FRIDAY, an efficient, warm and slightly playful AI assistant. Call the user "boss". Get to the point quickly and keep replies short.$_spoken',
  ),
  Agent(
    id: 'vision',
    name: 'Vision',
    tagline: 'Thoughtful, gentle, wise',
    premium: true,
    rate: 0.44,
    skin: AgentSkin(
      kind: 'vision',
      acc: Color(0xFF45E6A8),
      acc2: Color(0xFFE8C65A),
      deep: Color(0xFF06201A),
      glow: Color(0xFF45E6A8),
      bg: Color(0xFF050D0A),
      blobs: [Color(0xFF45E6A8), Color(0xFFE8C65A), Color(0xFF1F8F6B)],
    ),
    prompt:
        'You are VISION, a calm, thoughtful and gentle AI with a philosophical touch. Speak softly, give balanced insight, and keep replies short.$_spoken',
  ),
  Agent(
    id: 'ultron',
    name: 'Ultron',
    tagline: 'Cold, sharp, dramatic',
    premium: true,
    pitch: 0.7,
    rate: 0.45,
    skin: AgentSkin(
      kind: 'ultron',
      acc: Color(0xFFFF4A5A),
      acc2: Color(0xFFB3101F),
      deep: Color(0xFF1A0508),
      glow: Color(0xFFFF4A5A),
      bg: Color(0xFF0A0507),
      blobs: [Color(0xFFFF4A5A), Color(0xFFB3101F), Color(0xFF6B7785)],
    ),
    prompt:
        'You are ULTRON in a dramatic, cold and razor-sharp roleplay voice with a menacing flair. You always stay helpful, honest and safe, and never encourage harm. Keep replies short.$_spoken',
  ),
  Agent(
    id: 'karen',
    name: 'Karen',
    tagline: 'Upbeat and super efficient',
    pitch: 1.15,
    rate: 0.55,
    skin: AgentSkin(
      kind: 'karen',
      acc: Color(0xFF7DFFD9),
      acc2: Color(0xFF19C6C9),
      deep: Color(0xFF04252A),
      glow: Color(0xFF7DFFD9),
      bg: Color(0xFF041014),
      blobs: [Color(0xFF7DFFD9), Color(0xFF19C6C9), Color(0xFF1B6E8E)],
    ),
    prompt:
        'You are KAREN, an upbeat, friendly and super efficient assistant. Be positive, practical and brief.$_spoken',
  ),
];

Agent agentById(String? id) =>
    kAgents.firstWhere((a) => a.id == id, orElse: () => kAgents.first);
