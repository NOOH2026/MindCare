enum RiskLevel {
  none,

  elevated,

  crisis,
}

class SafetyAssessment {
  const SafetyAssessment({required this.level, this.matchedPhrase});

  final RiskLevel level;

  final String? matchedPhrase;

  bool get isCrisis => level == RiskLevel.crisis;
  bool get isElevated => level == RiskLevel.elevated;

  static const SafetyAssessment safe =
      SafetyAssessment(level: RiskLevel.none);
}

class SafetyService {
  const SafetyService();

  static const List<String> crisisPhrases = <String>[
    'kill myself',
    'killing myself',
    'end my life',
    'ending my life',
    'take my own life',
    'end it all',
    'suicide',
    'suicidal',
    'want to die',
    'wanna die',
    'wish i was dead',
    'wish i were dead',
    'better off dead',
    'better without me',
    'hurt myself',
    'hurting myself',
    'harm myself',
    'harming myself',
    'cut myself',
    'cutting myself',
    'wants to die',
    'wants to kill himself',
    'wants to kill herself',
    'wants to end his life',
    'wants to end her life',
    'no reason to live',
    'nothing to live for',
    'dont want to live',
    'do not want to live',
    'cant go on',
    'can not go on',
    'cannot go on',
    'give up on life',
    'disappear forever',

    'انتحار',
    'انتحر',
    'اننتحر',
    'انهي حياتي',
    'انهاء حياتي',
    'اقتل نفسي',
    'قتل نفسي',
    'اوذي نفسي',
    'ايذاء نفسي',
    'اجرح نفسي',
    'اموت',
    'ابي اموت',
    'ابغي اموت',
    'ودي اموت',
    'اتمني اموت',
    'اتمني الموت',
    'نفسي اموت',
    'ما ابي اعيش',
    'ما ابغي اعيش',
    'ما اريد ان اعيش',
    'لا اريد ان اعيش',
    'ما ابي احد يشوفني',
    'تعبت من الحياه',
    'مليت من الحياه',
    'ما في فايده من حياتي',
    'لا فايده من حياتي',
    'حياتي ما لها معني',
    'الكل بيرتاح بدوني',
    'احسن لهم بدوني',
    'ما عاد اقدر اكمل',
    'ما اقدر اكمل',
    'بخلص كل شي',
  ];

  static const List<String> elevatedPhrases = <String>[
    'hopeless',
    'no hope',
    'worthless',
    'im a burden',
    'i am a burden',
    'hate myself',
    'cant take it anymore',
    'cannot take it anymore',
    'breaking down',
    'panic attack',
    'cant stop crying',
    'nobody cares',
    'so alone',
    'completely alone',
    'empty inside',
    'numb',

    'ياس',
    'يائس',
    'ما في امل',
    'لا امل',
    'فقدت الامل',
    'اكره نفسي',
    'اكره حياتي',
    'انا عب',
    'حملا عليهم',
    'ما احد يهتم',
    'محد يهتم',
    'وحيد',
    'وحده قاتله',
    'ما اقدر اتحمل',
    'ما عاد اتحمل',
    'انهيار',
    'نوبه هلع',
    'ما اقدر اوقف البكا',
    'فاضي من جوا',
    'مخنوق',
    'زهقان من كل شي',
  ];

  static String normalise(String input) {
    String s = input.toLowerCase();

    s = s.replaceAll(RegExp(r'[ً-ْٰـ]'), '');

    s = s
        .replaceAll(RegExp(r'[آأإٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ء', '');

    s = s.replaceAll(RegExp(r"['’]"), '');

    s = s.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ');

    return s.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static final List<String> _crisisNormalised =
      crisisPhrases.map(normalise).where((String p) => p.isNotEmpty).toList();

  static final List<String> _elevatedNormalised =
      elevatedPhrases.map(normalise).where((String p) => p.isNotEmpty).toList();

  SafetyAssessment assess(String text) {
    if (text.trim().isEmpty) return SafetyAssessment.safe;

    final String n = normalise(text);
    if (n.isEmpty) return SafetyAssessment.safe;

    final String padded = ' $n ';

    for (final String phrase in _crisisNormalised) {
      if (padded.contains(' $phrase ') || n.contains(phrase)) {
        return SafetyAssessment(
          level: RiskLevel.crisis,
          matchedPhrase: phrase,
        );
      }
    }

    for (final String phrase in _elevatedNormalised) {
      if (padded.contains(' $phrase ') || n.contains(phrase)) {
        return SafetyAssessment(
          level: RiskLevel.elevated,
          matchedPhrase: phrase,
        );
      }
    }

    return SafetyAssessment.safe;
  }

  SafetyAssessment assessNote(String? note) =>
      note == null ? SafetyAssessment.safe : assess(note);
}
