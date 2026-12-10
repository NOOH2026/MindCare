import '../../domain/entities/relaxation.dart';

class RelaxationSeed {
  const RelaxationSeed._();

  static const RelaxationExercise boxBreathing = RelaxationExercise(
    id: 'box_breathing',
    kind: RelaxationKind.breathing,
    titleEn: 'Box breathing',
    titleAr: 'تنفّس المربّع',
    bodyEn:
        'Four equal counts: in, hold, out, hold. Follow the circle and let it '
        'set the pace — if you lose the rhythm, just join again on the next breath.',
    bodyAr:
        'أربعُ عدّاتٍ متساوية: شهيق، حبس، زفير، حبس. اتبعِ الدائرةَ ودَعْها تضبط '
        'الإيقاع — وإن فقدتَ الإيقاع فانضمّ مع النفَس التالي.',
    durationSeconds: 120,
    pattern: <BreathPhase>[
      BreathPhase(labelKey: 'inhale', seconds: 4),
      BreathPhase(labelKey: 'hold', seconds: 4),
      BreathPhase(labelKey: 'exhale', seconds: 4),
      BreathPhase(labelKey: 'hold', seconds: 4),
    ],
  );

  static const RelaxationExercise calmBreathing = RelaxationExercise(
    id: 'calm_breathing_478',
    kind: RelaxationKind.breathing,
    titleEn: 'Longer exhale',
    titleAr: 'زفيرٌ أطول',
    bodyEn:
        'Breathe in for four, hold for seven, out for eight. The long exhale is '
        'the part that does the work, so do not rush it.',
    bodyAr:
        'شهيقٌ لأربع، حبسٌ لسبع، زفيرٌ لثمان. والزفيرُ الطويل هو ما يؤدّي العمل، '
        'فلا تستعجله.',
    durationSeconds: 150,
    pattern: <BreathPhase>[
      BreathPhase(labelKey: 'inhale', seconds: 4),
      BreathPhase(labelKey: 'hold', seconds: 7),
      BreathPhase(labelKey: 'exhale', seconds: 8),
    ],
  );

  static const RelaxationExercise grounding54321 = RelaxationExercise(
    id: 'grounding_54321',
    kind: RelaxationKind.grounding,
    titleEn: 'Five senses',
    titleAr: 'الحواسّ الخمس',
    bodyEn:
        'When your head is somewhere else, this pulls attention back into the '
        'room. Take your time on each step.',
    bodyAr:
        'حين يكون رأسُك في مكانٍ آخر، يُعيد هذا الانتباهَ إلى الغرفة. '
        'خُذ وقتك في كلّ خطوة.',
    durationSeconds: 180,
    steps: <String>[
      'Name five things you can see.',
      'Name four things you can feel touching you.',
      'Name three things you can hear.',
      'Name two things you can smell.',
      'Name one thing you can taste.',
      'Take one slow breath and notice where you are.',
    ],
    stepsAr: <String>[
      'سمِّ خمسةَ أشياء تراها.',
      'سمِّ أربعةَ أشياء تلمسك.',
      'سمِّ ثلاثةَ أصوات تسمعها.',
      'سمِّ رائحتَين تشمّهما.',
      'سمِّ مذاقًا واحدًا تتذوّقه.',
      'خُذ نفَسًا بطيئًا وانتبِه أين أنت.',
    ],
  );

  static const RelaxationExercise bodyScan = RelaxationExercise(
    id: 'body_scan',
    kind: RelaxationKind.mindfulness,
    titleEn: 'Quick body scan',
    titleAr: 'مسحٌ سريع للجسد',
    bodyEn:
        'Move attention through the body without trying to change anything. '
        'Noticing tension is enough; it often loosens on its own.',
    bodyAr:
        'انقُلِ الانتباهَ عبر الجسد بلا محاولةِ تغييرِ شيء. '
        'ملاحظةُ الشدّ تكفي؛ وهو غالبًا يرتخي وحده.',
    durationSeconds: 180,
    steps: <String>[
      'Settle your shoulders and let them drop.',
      'Notice your jaw. Unclench it if it is tight.',
      'Notice your hands. Open them if they are closed.',
      'Notice your stomach and let the breath reach it.',
      'Notice your feet on the floor.',
      'Sit with the whole body for three breaths.',
    ],
    stepsAr: <String>[
      'أرخِ كتفَيك ودَعْهما ينزلان.',
      'انتبِه لفكّك. أرخِه إن كان مشدودًا.',
      'انتبِه ليدَيك. افتحهما إن كانتا مقبوضتَين.',
      'انتبِه لبطنك ودَعِ النفَس يصل إليه.',
      'انتبِه لقدمَيك على الأرض.',
      'اجلِس مع الجسد كلِّه ثلاثةَ أنفاس.',
    ],
  );

  static const RelaxationExercise beforeExam = RelaxationExercise(
    id: 'before_exam_reset',
    kind: RelaxationKind.mindfulness,
    titleEn: 'Two minutes before an exam',
    titleAr: 'دقيقتان قبل الامتحان',
    bodyEn:
        'For the corridor outside the hall. It will not add knowledge, but it '
        'stops the panic from taking the knowledge you already have.',
    bodyAr:
        'للممرّ خارج القاعة. لن يزيدك علمًا، لكنّه يمنع الذعر من أن يأخذ منك '
        'ما تعرفه أصلًا.',
    durationSeconds: 120,
    steps: <String>[
      'Put the notes down. Reading now will not add anything.',
      'Breathe out longer than you breathe in, five times.',
      'Unclench your hands and your jaw.',
      'Name one question type you know you can answer.',
      'Walk in at a normal pace.',
    ],
    stepsAr: <String>[
      'ضَعِ الملزمة. القراءةُ الآن لن تزيد شيئًا.',
      'اجعلِ الزفيرَ أطولَ من الشهيق، خمسَ مرّات.',
      'أرخِ يدَيك وفكَّك.',
      'سمِّ نوعَ سؤالٍ واحدٍ تعرف أنّك تُجيبه.',
      'ادخُلْ بخطًى عاديّة.',
    ],
  );

  static List<RelaxationExercise> all() => <RelaxationExercise>[
        boxBreathing,
        calmBreathing,
        grounding54321,
        bodyScan,
        beforeExam,
      ];
}
