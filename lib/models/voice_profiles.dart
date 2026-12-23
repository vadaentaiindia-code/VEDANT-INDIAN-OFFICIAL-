import 'agents.dart';

class VoiceProfile {
  final double rate, pitch;
  final String greetHi, greetEn;
  const VoiceProfile(this.rate, this.pitch, this.greetHi, this.greetEn);

  double applyRate(double r) => (r * rate).clamp(0.25, 0.9).toDouble();
  double applyPitch(double p) => (p * pitch).clamp(0.5, 1.8).toDouble();

  static const _default = VoiceProfile(
      1.0, 1.0, 'जी, बताइए।', 'Yes, I am listening.');

  static const _map = <String, VoiceProfile>{
    'jarvis': VoiceProfile(0.95, 0.78, 'जी सर, बताइए।', 'Yes sir, I am listening.'),
    'stark': VoiceProfile(0.95, 0.78, 'जी सर, बताइए।', 'Yes sir, I am listening.'),
    'girl': VoiceProfile(1.0, 1.35, 'हाँ बोलो, मैं सुन रही हूँ।', 'Yes dear, I am listening.'),
    'friend': VoiceProfile(1.12, 1.05, 'बोल भाई, सुन रहा हूँ।', 'Yo, I am listening.'),
    'shayari': VoiceProfile(0.78, 0.95, 'फ़रमाइए, हुज़ूर।', 'Go on, I am all ears.'),
    'teacher': VoiceProfile(0.9, 0.9, 'हाँ बेटा, पूछो।', 'Yes, go ahead and ask.'),
    'one': VoiceProfile(1.2, 1.0, 'हाँ?', 'Yes?'),
    'hinglish': VoiceProfile(1.05, 1.0, 'Haan bolo, sun raha hoon.', 'Yes, I am listening.'),
  };

  static VoiceProfile of(Agent a) {
    final key = '${a.id} ${a.name}'.toLowerCase();
    for (final e in _map.entries) {
      if (key.contains(e.key)) return e.value;
    }
    return _default;
  }
}
