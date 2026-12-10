import '../../domain/entities/article.dart';

class ArticlesSeed {
  const ArticlesSeed._();

  static final List<Article> _items = <Article>[
    Article(
      id: 'art_deadline_pile',
      category: ArticleCategory.academicStress,
      titleEn: 'When everything is due at once',
      titleAr: 'حين يحين كلُّ شيءٍ دفعةً واحدة',
      summaryEn: 'A pile feels infinite until you can see its edges.',
      summaryAr: 'الكومةُ تبدو لا نهائيّةً حتى ترى حوافّها.',
      publishedAt: DateTime(2026, 10, 1),
      bodyEn: <String>[
        'Pressure distorts size. Four tasks and fourteen tasks produce the same '
            'feeling in your chest, because the feeling is not counting — it is '
            'reacting to the sense that there is no end.',
        'So give it an end. Write every pending item on one page: the task, the '
            'deadline, and an honest guess at the hours. Most students find the '
            'written list is shorter than the one in their head. Some find it is '
            'longer — which is also useful, because now it is a real problem with '
            'a real shape instead of a dread.',
        'Then pick one. Not the biggest, not the most interesting: the one due '
            'soonest. Work on it for twenty-five minutes without switching. When '
            'the timer ends you have two pieces of information you did not have '
            'before — what the task actually involves, and whether your estimate '
            'was anywhere near right.',
        'If the list is genuinely impossible in the time left, that is not a '
            'personal failing and it is not solved by staying up. It is a '
            'conversation with a lecturer or an advisor, and it goes much better '
            'before the deadline than after it.',
      ],
      bodyAr: <String>[
        'الضغطُ يُشوّه الحجم. أربعُ مهامّ وأربعَ عشرةَ مهمّةً تُنتجان الشعورَ نفسَه '
            'في صدرك، لأنّ الشعور لا يَعُدّ — بل يتفاعل مع الإحساس بأنّ الأمر بلا نهاية.',
        'فأعطِه نهاية. اكتُبْ كلَّ ما عليك في صفحةٍ واحدة: المهمّة، والموعد، وتقديرًا '
            'صادقًا للساعات. ويجد أكثرُ الطلبة أنّ القائمة المكتوبة أقصرُ من التي في '
            'رؤوسهم. ويجدها بعضهم أطول — وهذا مفيدٌ أيضًا، لأنّها صارت مشكلةً حقيقيّةً '
            'لها شكل، بدل أن تكون رهبةً بلا ملامح.',
        'ثمّ اختَرْ واحدة. لا الأكبر ولا الأمتع: بل أقربها موعدًا. واشتغِلْ عليها '
            'خمسًا وعشرين دقيقةً بلا تنقّل. وحين ينتهي الوقت تكون قد كسبتَ معلومتَين '
            'لم تكونا عندك: ما الذي تتطلّبه المهمّة فعلًا، وهل كان تقديرُك قريبًا.',
        'وإن كانت القائمة مستحيلةً فعلًا في الوقت الباقي، فهذا ليس قصورًا شخصيًّا '
            'ولا يحلّه السهر. هو حديثٌ مع محاضرٍ أو مرشدٍ أكاديميّ، وهو أنجحُ قبل '
            'الموعد منه بعده.',
      ],
    ),
    Article(
      id: 'art_anxiety_body',
      category: ArticleCategory.anxiety,
      titleEn: 'Why anxiety shows up in your body first',
      titleAr: 'لماذا يظهر القلقُ في جسدك أوّلًا',
      summaryEn: 'The racing heart is not a warning about the exam.',
      summaryAr: 'تسارعُ القلب ليس تحذيرًا من الامتحان.',
      publishedAt: DateTime(2026, 10, 3),
      bodyEn: <String>[
        'A tight chest, shallow breathing, a stomach that will not settle — these '
            'arrive before the thought does, and they feel like evidence that '
            'something is genuinely wrong right now.',
        'They are not evidence. They are an old alarm system preparing you to run '
            'from something physical. It cannot tell the difference between a '
            'threat and a deadline, so it fires the same way for both.',
        'This matters practically: you cannot argue a body out of alarm with '
            'reasoning, which is why telling yourself to calm down never works. '
            'What does work is giving the system the signal it is waiting for. A '
            'long exhale is the most direct one available — longer out than in, '
            'for about a minute.',
        'Anxiety that stays after the exam is over, or that shows up without '
            'anything to point at, is worth talking to someone about. Not because '
            'it is dangerous, but because it responds well to help and badly to '
            'waiting.',
      ],
      bodyAr: <String>[
        'ضيقٌ في الصدر، وتنفّسٌ سطحيّ، ومعدةٌ لا تستقرّ — تأتي هذه قبل الفكرة، '
            'وتبدو دليلًا على أنّ شيئًا خاطئًا يحدث الآن حقًّا.',
        'وهي ليست دليلًا. هي نظامُ إنذارٍ قديم يُعدّك للهرب من شيءٍ ماديّ. ولا '
            'يستطيع التفريق بين خطرٍ وموعدِ تسليم، فيشتعل لهما بالطريقة نفسها.',
        'وهذا مهمٌّ عمليًّا: لا تستطيع أن تُقنع جسدًا بالمنطق أن يهدأ، ولهذا لا '
            'ينفع أن تقول لنفسك «اهدأ». والذي ينفع أن تُعطي النظامَ الإشارةَ التي '
            'ينتظرها. والزفيرُ الطويل أقصرُ الطرق إليها — زفيرٌ أطولُ من الشهيق، '
            'نحو دقيقة.',
        'والقلقُ الذي يبقى بعد انتهاء الامتحان، أو الذي يأتي بلا شيءٍ تُشير إليه، '
            'يستحقّ أن تحدّث فيه أحدًا. لا لأنّه خطِر، بل لأنّه يستجيب للمساعدة '
            'جيّدًا، وللانتظار سيّئًا.',
      ],
    ),
    Article(
      id: 'art_night_before',
      category: ArticleCategory.exams,
      titleEn: 'The night before',
      titleAr: 'ليلةَ الامتحان',
      summaryEn: 'What the last eight hours can and cannot do.',
      summaryAr: 'ما تستطيعه الساعاتُ الثماني الأخيرة وما لا تستطيعه.',
      publishedAt: DateTime(2026, 10, 5),
      bodyEn: <String>[
        'The night before an exam can do two useful things: consolidate what you '
            'already half-know, and leave you rested enough to retrieve it. It '
            'cannot teach you a topic from zero, however long you sit with it.',
        'So spend it on recall, not reading. Close the notes and try to write out '
            'the main points from memory. The gaps you find are the only thing '
            'worth revisiting, and you will find them in minutes rather than hours.',
        'Then stop earlier than feels responsible. Sleep is not time off from '
            'revision; it is the part of revision where things get filed. Four '
            'extra hours of tired reading routinely perform worse than four hours '
            'of sleep, and every student discovers this the hard way at least once.',
        'In the morning, do not quiz yourself in the corridor. Checking what you '
            'know minutes before you need it mostly finds the gaps you no longer '
            'have time to fix, which is the worst possible moment to find them.',
      ],
      bodyAr: <String>[
        'ليلةُ الامتحان تستطيع أمرَين نافعَين: أن تُثبّت ما تعرفه نصفَ معرفة، وأن '
            'تتركك مرتاحًا بما يكفي لاستحضاره. ولا تستطيع أن تُعلّمك موضوعًا من الصفر، '
            'مهما طال جلوسك معه.',
        'فاصرِفْها في الاستحضار لا القراءة. أغلِقِ الملزمةَ وحاوِلْ أن تكتب النقاط '
            'الرئيسة من ذاكرتك. والفجواتُ التي تجدها هي وحدها ما يستحقّ المراجعة، '
            'وستجدها في دقائقَ لا ساعات.',
        'ثمّ توقّفْ أبكرَ ممّا يبدو مسؤولًا. النومُ ليس إجازةً من المراجعة؛ هو الجزءُ '
            'الذي تُرتَّب فيه الأشياء. وأربعُ ساعاتٍ إضافيّةٍ من قراءةٍ مُتعَبة تُؤدّي '
            'عادةً أسوأَ من أربع ساعاتِ نوم، ويكتشف كلُّ طالبٍ هذا بالطريق الصعب مرّةً '
            'على الأقلّ.',
        'وفي الصباح، لا تختبِرْ نفسك في الممرّ. فحصُ ما تعرفه قبل دقائقَ من حاجتك '
            'إليه يجد غالبًا الفجواتِ التي لم يعد لديك وقتٌ لسدّها — وهي أسوأُ لحظةٍ '
            'لاكتشافها.',
      ],
    ),
    Article(
      id: 'art_sleep_debt',
      category: ArticleCategory.sleep,
      titleEn: 'Sleep and stress feed each other',
      titleAr: 'النومُ والتوتّر يُغذّي كلٌّ منهما الآخر',
      summaryEn: 'Which is why bad weeks and bad nights arrive together.',
      summaryAr: 'ولهذا تأتي الأسابيعُ الصعبة والليالي الصعبة معًا.',
      publishedAt: DateTime(2026, 10, 8),
      bodyEn: <String>[
        'Stress makes sleep harder, and poor sleep makes everything feel more '
            'stressful the next day. Once that loop starts it sustains itself, '
            'which is why a hard week rarely stays one hard night.',
        'The loop breaks more easily at the sleep end than the stress end. Three '
            'things help more than their effort suggests: a consistent wake time '
            'even after a bad night, the phone out of arm\'s reach for the last '
            'twenty minutes, and a room that is dark and slightly cool.',
        'If you are lying awake with your mind running, get up and write the loop '
            'down. Thoughts circle because they are afraid of being forgotten; on '
            'paper they stop needing to repeat themselves.',
        'Persistent insomnia — most nights for several weeks — is worth raising '
            'with a doctor or counsellor rather than managing alone. It is common, '
            'it is treatable, and it quietly makes every other problem heavier.',
      ],
      bodyAr: <String>[
        'التوتّرُ يُصعّب النوم، والنومُ السيّئ يجعل كلَّ شيءٍ أثقلَ في اليوم التالي. '
            'ومتى بدأت هذه الحلقة أدامت نفسَها، ولهذا قلّما يبقى الأسبوعُ الصعب '
            'ليلةً واحدةً صعبة.',
        'والحلقةُ تنكسر من طرف النوم أسهلَ من طرف التوتّر. وثلاثةُ أمورٍ تنفع أكثرَ '
            'ممّا توحي كلفتُها: وقتُ استيقاظٍ ثابت ولو بعد ليلةٍ سيّئة، وهاتفٌ بعيدٌ '
            'عن متناول اليد في آخر عشرين دقيقة، وغرفةٌ مظلمةٌ باردةٌ قليلًا.',
        'وإن كنتَ مستلقيًا وعقلُك يدور، فقُمْ واكتُبِ الدورة. الأفكارُ تدور لأنّها '
            'تخاف أن تُنسى؛ وعلى الورق تكفّ عن الحاجة إلى تكرار نفسها.',
        'والأرقُ المستمرّ — أكثرَ الليالي لأسابيعَ عدّة — يستحقّ أن تعرضه على طبيبٍ '
            'أو مرشدٍ بدل أن تُدبّره وحدك. وهو شائعٌ وقابلٌ للعلاج، ويجعل كلَّ مشكلةٍ '
            'أخرى أثقلَ في صمت.',
      ],
    ),
    Article(
      id: 'art_small_start',
      category: ArticleCategory.timeManagement,
      titleEn: 'Procrastination is rarely laziness',
      titleAr: 'التسويفُ نادرًا ما يكون كسلًا',
      summaryEn: 'It is usually a task that feels too big to start.',
      summaryAr: 'هو غالبًا مهمّةٌ تبدو أكبر من أن تُبدأ.',
      publishedAt: DateTime(2026, 10, 11),
      bodyEn: <String>[
        'People who procrastinate are usually not avoiding work. They are '
            'avoiding a feeling — the discomfort of starting something they are '
            'not sure they can do well. Scrolling is not pleasure; it is relief.',
        'Which is why discipline advice mostly fails. You cannot push harder '
            'against a wall you are not actually standing in front of.',
        'What works is making the first step too small to be threatening. Not '
            '"write the report" but "open the document and type the title". Not '
            '"revise chapter four" but "read one page". The threshold is the whole '
            'problem, and once you are past it continuing is far easier than '
            'starting was.',
        'If you keep stalling on the same task for days, the task is probably '
            'unclear rather than hard. Ask what the first concrete action is. If '
            'you cannot answer, that is the thing to go and find out — and it is '
            'usually one question to one person.',
      ],
      bodyAr: <String>[
        'المُسوِّفون في الغالب لا يتجنّبون العمل. هم يتجنّبون شعورًا — ضيقَ البدء '
            'بشيءٍ لا يثقون أنّهم سيُحسِنونه. والتصفّحُ ليس متعة؛ هو راحةٌ من ذلك الضيق.',
        'ولهذا تفشل نصائحُ الانضباط غالبًا. لا تستطيع أن تدفع أقوى في جدارٍ لستَ '
            'واقفًا أمامه أصلًا.',
        'والذي ينفع أن تجعل الخطوة الأولى أصغرَ من أن تُهدّد. لا «اكتُبِ التقرير» '
            'بل «افتَحِ الملفّ واكتُبِ العنوان». لا «راجِعِ الفصل الرابع» بل «اقرأْ '
            'صفحةً واحدة». العتبةُ هي المشكلةُ كلُّها، ومتى تجاوزتَها كانت المتابعةُ '
            'أسهلَ بكثيرٍ من البدء.',
        'وإن بقيتَ تتعثّر في المهمّة نفسها أيّامًا، فالمهمّةُ غامضةٌ غالبًا لا صعبة. '
            'اسأَلْ: ما أوّلُ إجراءٍ ملموسٍ فيها؟ فإن لم تستطع الجواب، فهذا ما تذهب '
            'لتعرفه — وهو عادةً سؤالٌ واحدٌ لشخصٍ واحد.',
      ],
    ),
    Article(
      id: 'art_asking_help',
      category: ArticleCategory.emotional,
      titleEn: 'Asking for help is a normal step',
      titleAr: 'طلبُ المساعدة خطوةٌ عاديّة',
      summaryEn: 'Not a last resort, and not an admission of anything.',
      summaryAr: 'لا ملاذٌ أخير، ولا اعترافٌ بشيء.',
      publishedAt: DateTime(2026, 10, 14),
      bodyEn: <String>[
        'Most people wait far longer than they needed to. The usual reason is not '
            'that they do not want help — it is a quiet belief that their problem '
            'is not serious enough to take someone\'s time, or that needing help '
            'says something about them.',
        'Counselling services exist for ordinary difficulty, not only for crisis. '
            'Exam stress, homesickness, a bad few weeks, not knowing why you feel '
            'flat — these are the common reasons students go, and the sessions '
            'are usually practical rather than dramatic.',
        'A first appointment is mostly a conversation about what has been going '
            'on. You do not have to arrive with a diagnosis, a label, or a tidy '
            'explanation. "I have not felt like myself for a few weeks" is a '
            'complete reason.',
        'If talking to a stranger feels like too much, start with one person you '
            'already trust. The goal is simply that it stops being something you '
            'carry on your own.',
      ],
      bodyAr: <String>[
        'ينتظر أكثرُ الناس أطولَ ممّا كان يلزمهم. والسببُ عادةً ليس أنّهم لا يريدون '
            'المساعدة — بل اعتقادٌ صامتٌ أنّ مشكلتهم ليست خطيرةً بما يكفي لتأخذ وقتَ '
            'أحد، أو أنّ الحاجة إلى المساعدة تقول عنهم شيئًا.',
        'وخدماتُ الإرشاد موجودةٌ للصعوبة العاديّة، لا للأزمات وحدها. ضغطُ الامتحانات، '
            'والحنينُ إلى الأهل، وأسابيعُ سيّئة، وألّا تعرف لماذا تشعر بالخواء — هذه '
            'هي الأسبابُ الشائعة التي يذهب لأجلها الطلبة، والجلساتُ عمليّةٌ عادةً لا '
            'دراميّة.',
        'والموعدُ الأوّل حديثٌ في الأغلب عمّا يجري معك. ولستَ مطالَبًا أن تأتي '
            'بتشخيصٍ أو تسميةٍ أو تفسيرٍ مرتّب. و«لم أشعر أنّني على طبيعتي منذ أسابيع» '
            'سببٌ كاملٌ تمامًا.',
        'وإن كان الحديثُ مع غريبٍ كثيرًا عليك، فابدأْ بشخصٍ واحدٍ تثق به. والمقصودُ '
            'ببساطة أن يكفّ هذا عن أن يكون شيئًا تحمله وحدك.',
      ],
    ),
  ];

  static List<Article> all() => List<Article>.unmodifiable(_items);
}
