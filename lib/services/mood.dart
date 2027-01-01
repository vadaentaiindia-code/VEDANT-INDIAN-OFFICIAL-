/// Aapki baat ke shabdon se mood ka andaza, taaki awaaz ka lehja badle.
class Mood {
  /// AI ke nirdesh me judta hai (chat aur Live).
  static const rule =
      'Notice how the user feels from their words, and from their voice when you hear it: '
      'angry, sad, stressed, happy or affectionate. Fit your manner to it while staying in your own character: '
      'calm and brief when they are angry, gentle and warm when they are sad or stressed, lively when they are happy. '
      'Do not name their mood unless it helps, and do not guess when they sound neutral.';

  static const _soft = [
    'udaas', 'udas', 'dukhi', 'pareshan', 'tension', 'akela', 'akeli', 'rona',
    'ro raha', 'ro rahi', 'thak gaya', 'thak gayi', 'sad', 'उदास', 'दुखी',
    'परेशान', 'टेंशन', 'अकेला', 'अकेली', 'रोना', 'रो रहा', 'रो रही',
    'थक गया', 'थक गई', 'थक गयी',
  ];
  static const _calm = [
    'gussa', 'bakwas', 'bekar', 'bekaar', 'dimag kharab', 'dimaag kharab',
    'गुस्सा', 'बकवास', 'बेकार', 'दिमाग खराब', 'दिमाग़ ख़राब',
  ];
  static const _bright = [
    'khush', 'khushi', 'maza aa gaya', 'mazza aa gaya', 'badhiya', 'shandar',
    'jeet gaye', 'खुश', 'ख़ुश', 'खुशी', 'मज़ा आ गया', 'मजा आ गया', 'बढ़िया',
    'शानदार', 'जीत गए',
  ];

  /// TTS ke liye lehja; kuch saaf na ho to khaali.
  static String delivery(String text) {
    final t =
        ' ${text.toLowerCase().split(RegExp(r'[\s,.!?।]+')).join(' ')} ';
    bool any(List<String> words) => words.any((w) => t.contains(' $w '));
    if (any(_soft)) return 'gently and warmly, a little slower';
    if (any(_calm)) return 'calmly, in a low and steady voice';
    // "khush nahi" khushi nahi hai
    if (any(_bright) && !any(const ['nahi', 'nahin', 'नहीं', 'mat', 'मत'])) {
      return 'cheerfully, with some energy';
    }
    return '';
  }
}
