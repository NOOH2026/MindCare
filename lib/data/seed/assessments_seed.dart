import '../../domain/entities/assessment.dart';

class AssessmentsSeed {
  const AssessmentsSeed._();

  static const List<AnswerOption> _frequency = <AnswerOption>[
    AnswerOption(labelEn: 'Never', labelAr: 'أبدًا', value: 0),
    AnswerOption(labelEn: 'Sometimes', labelAr: 'أحيانًا', value: 1),
    AnswerOption(labelEn: 'Often', labelAr: 'غالبًا', value: 2),
    AnswerOption(labelEn: 'Almost always', labelAr: 'دائمًا تقريبًا', value: 3),
  ];

  static const List<BandThreshold> _bands24 = <BandThreshold>[
    BandThreshold(minScore: 0, band: ScoreBand.low),
    BandThreshold(minScore: 6, band: ScoreBand.mild),
    BandThreshold(minScore: 12, band: ScoreBand.moderate),
    BandThreshold(minScore: 18, band: ScoreBand.high),
  ];

  static const String _educationalSource =
      'Educational self-check written for MindCare. Not a validated clinical '
      'instrument and not a diagnostic tool.';

  static final Assessment academicStress = Assessment(
    id: 'academic_stress_v1',
    titleEn: 'Academic stress self-check',
    titleAr: 'فحص الضغط الدراسي',
    descriptionEn:
        'Eight questions about the last two weeks of study. Takes about two minutes.',
    descriptionAr:
        'ثمانية أسئلة عن أسبوعَيك الدراسيَّين الأخيرَين. تستغرق نحو دقيقتين.',
    source: _educationalSource,
    thresholds: _bands24,
    questions: <AssessmentQuestion>[
      AssessmentQuestion(
        id: 'as1',
        order: 1,
        textEn: 'I felt that my study workload was more than I could manage.',
        textAr: 'شعرتُ أنّ حِملي الدراسيّ أكبر ممّا أستطيع.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'as2',
        order: 2,
        textEn: 'I put off starting work even when the deadline was close.',
        textAr: 'أجّلتُ البدء بالعمل حتى مع اقتراب الموعد.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'as3',
        order: 3,
        textEn: 'I found it hard to concentrate while studying.',
        textAr: 'وجدتُ صعوبةً في التركيز أثناء المذاكرة.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'as4',
        order: 4,
        textEn: 'Thinking about exams or assignments kept me awake.',
        textAr: 'التفكيرُ في الامتحانات أو الواجبات أبقاني مستيقظًا.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'as5',
        order: 5,
        textEn: 'I worried that I would not do well no matter how much I studied.',
        textAr: 'قلقتُ أنّني لن أُحسِن مهما ذاكرت.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'as6',
        order: 6,
        textEn: 'I skipped meals, sleep or exercise because of study pressure.',
        textAr: 'أهملتُ الطعام أو النوم أو الرياضة بسبب ضغط الدراسة.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'as7',
        order: 7,
        textEn: 'I avoided classes or people because I felt behind.',
        textAr: 'تجنّبتُ المحاضرات أو الناس لأنّني شعرتُ أنّني متأخّر.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'as8',
        order: 8,
        textEn: 'I felt tense or on edge about university.',
        textAr: 'شعرتُ بالتوتّر أو التحفّز بسبب الجامعة.',
        options: _frequency,
      ),
    ],
  );

  static final Assessment generalWellbeing = Assessment(
    id: 'general_wellbeing_v1',
    titleEn: 'General wellbeing check',
    titleAr: 'فحص العافية العامّة',
    descriptionEn:
        'Eight questions about how you have been feeling over the last two weeks.',
    descriptionAr: 'ثمانية أسئلة عن شعورك خلال الأسبوعين الماضيين.',
    source: _educationalSource,
    thresholds: _bands24,
    questions: <AssessmentQuestion>[
      AssessmentQuestion(
        id: 'gw1',
        order: 1,
        textEn: 'I felt down, low or hopeless.',
        textAr: 'شعرتُ بالإحباط أو الانخفاض أو اليأس.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'gw2',
        order: 2,
        textEn: 'I lost interest in things I usually enjoy.',
        textAr: 'فقدتُ الاهتمام بأشياء أستمتع بها عادةً.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'gw3',
        order: 3,
        textEn: 'I felt nervous, anxious or unable to stop worrying.',
        textAr: 'شعرتُ بالتوتّر أو القلق أو عجزتُ عن إيقاف القلق.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'gw4',
        order: 4,
        textEn: 'I slept badly, or slept much more than usual.',
        textAr: 'نمتُ نومًا سيّئًا، أو نمتُ أكثر من المعتاد بكثير.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'gw5',
        order: 5,
        textEn: 'I felt tired or had little energy.',
        textAr: 'شعرتُ بالتعب أو قلّة الطاقة.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'gw6',
        order: 6,
        textEn: 'I felt bad about myself, or that I had let people down.',
        textAr: 'شعرتُ بالسوء تجاه نفسي، أو أنّني خذلتُ من حولي.',
        options: _frequency,
      ),
      AssessmentQuestion(
        id: 'gw7',
        order: 7,
        textEn: 'I withdrew from friends or family.',
        textAr: 'انسحبتُ من الأصدقاء أو الأهل.',
        options: _frequency,
      ),

      AssessmentQuestion(
        id: 'gw8',
        order: 8,
        isRiskItem: true,
        textEn:
            'I had thoughts that I would be better off not here, or of hurting myself.',
        textAr: 'راودتني أفكارٌ بأنّ وجودي أفضل بدونه، أو بإيذاء نفسي.',
        options: _frequency,
      ),
    ],
  );

  static List<Assessment> all() => <Assessment>[
        academicStress,
        generalWellbeing,
      ];
}
