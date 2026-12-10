import '../entities/chat_message.dart';
import 'safety_service.dart';

class ChatReply {
  const ChatReply({
    required this.textEn,
    required this.textAr,
    required this.intent,
    this.actions = const <ChatAction>[],
    this.isCrisis = false,
  });

  final String textEn;
  final String textAr;
  final ChatIntent intent;
  final List<ChatAction> actions;
  final bool isCrisis;

  String text(bool arabic) => arabic ? textAr : textEn;
}

class ChatRule {
  const ChatRule({
    required this.intent,
    required this.keywords,
    required this.reply,
    this.starterEn,
    this.starterAr,
  });

  final ChatIntent intent;
  final List<String> keywords;
  final ChatReply reply;

  final String? starterEn;
  final String? starterAr;

  bool get isSuggestable => starterEn != null && starterAr != null;

  String starter(bool arabic) => (arabic ? starterAr : starterEn) ?? '';
}

class ChatEngine {
  const ChatEngine({this.safety = const SafetyService()});

  final SafetyService safety;

  static const ChatReply crisisReply = ChatReply(
    textEn:
        'I am really glad you told me. What you are describing sounds serious, '
        'and I am not able to help with it on my own — but someone can, right now.',
    textAr:
        'سعيدٌ أنّك أخبرتني. ما تصفه يبدو خطيرًا، ولا أستطيع أنا وحدي مساعدتك فيه '
        '— لكنّ هناك من يستطيع، الآن.',
    intent: ChatIntent.crisis,
    actions: <ChatAction>[ChatAction.safety],
    isCrisis: true,
  );

  static const ChatReply fallbackReply = ChatReply(
    textEn:
        'I may not have understood that fully, and I would rather say so than '
        'guess. Tell me a little more, or pick one of these.',
    textAr:
        'ربما لم أفهم ذلك تمامًا، وأفضّل أن أقولها على أن أخمّن. '
        'حدّثني أكثر قليلًا، أو اختر أحد هذه.',
    intent: ChatIntent.unknown,
    actions: <ChatAction>[ChatAction.breathing, ChatAction.article],
  );

  static final List<ChatRule> rules = <ChatRule>[
    ChatRule(
      intent: ChatIntent.greeting,
      keywords: const <String>[
        'hello', 'hi', 'hey', 'good morning', 'good evening',
        'مرحبا', 'السلام عليكم', 'هلا', 'صباح الخير', 'مساء الخير', 'اهلا',
      ],
      reply: const ChatReply(
        textEn: 'Hi. What is on your mind?',
        textAr: 'أهلًا بك. أنا هنا متى أردتَ الحديث. ما الذي يشغلك اليوم؟',
        intent: ChatIntent.greeting,
      ),
    ),
    ChatRule(
      intent: ChatIntent.examStress,
      keywords: const <String>[
        'exam', 'exams', 'test tomorrow', 'final', 'finals', 'midterm',
        'revision', 'studying for',
        'امتحان', 'اختبار', 'الامتحانات', 'النهايي', 'مذاكره', 'مراجعه',
      ],
      starterEn: 'I have an exam coming up',
      starterAr: 'عندي امتحان قريب',
      reply: const ChatReply(
        textEn:
            'Exams get to almost everyone. Try making the next step small — '
            'open the notes and read one page, not revise everything. '
            'Want a quick breathing exercise first?',
        textAr:
            'ضغط الامتحانات من أكثر ما يأتي به الطلبة إلى هنا، فأنت في صحبةٍ '
            'كثيرة. وممّا يعين أن تُصغّر الخطوة التالية: لا «أراجع كلّ شيء»، بل '
            '«أفتح الملزمة وأقرأ صفحةً واحدة». أتحبّ تمرينَ تنفّسٍ قصيرًا قبل أن تبدأ؟',
        intent: ChatIntent.examStress,
        actions: <ChatAction>[ChatAction.breathing, ChatAction.article],
      ),
    ),
    ChatRule(
      intent: ChatIntent.academicPressure,
      keywords: const <String>[
        'assignment', 'deadline', 'project due', 'too much work', 'behind',
        'failing', 'grades', 'gpa', 'overloaded',
        'واجب', 'تسليم', 'مشروع', 'متاخر', 'راسب', 'درجاتي', 'معدلي', 'ضغط دراسي',
      ],
      starterEn: 'I am behind on assignments',
      starterAr: 'متاخر في الواجبات',
      reply: const ChatReply(
        textEn:
            'Being behind feels endless until you can see how much there is. '
            'Write everything down. The list is usually shorter than it felt, '
            'and then you just take the one due first.',
        textAr:
            'التأخّرُ يُشعرك بأنّه دائم، وهو في الحقيقة كومةٌ لها حجمٌ معلوم. '
            'وممّا يعين أن تكتب كلّ ما عليك في ورقة — فالقائمة أقصر على الورق ممّا '
            'بدت في رأسك — ثمّ تختار أقربها موعدًا وحده.',
        intent: ChatIntent.academicPressure,
        actions: <ChatAction>[ChatAction.article],
      ),
    ),
    ChatRule(
      intent: ChatIntent.sleep,
      keywords: const <String>[
        'cant sleep', 'cannot sleep', 'insomnia', 'awake all night', 'tired',
        'exhausted', 'no sleep', 'sleeping badly',
        'ما اقدر انام', 'ارق', 'سهر', 'ما نمت', 'تعبان', 'مرهق', 'نومي',
      ],
      starterEn: 'I cannot sleep',
      starterAr: 'ما اقدر انام',
      reply: const ChatReply(
        textEn:
            'Bad weeks and bad nights usually show up together. One thing that '
            'helps: put the phone out of reach for the last twenty minutes, '
            'and keep the room dark and a bit cool.',
        textAr:
            'النوم والتوتّر يُغذّي كلٌّ منهما الآخر، ولذلك تأتي الأسابيع الصعبة '
            'والليالي الصعبة معًا. وممّا ينفع غالبًا: أبعِد الهاتف في آخر عشرين '
            'دقيقة، وليكن الضوء خافتًا والغرفة باردةً قليلًا.',
        intent: ChatIntent.sleep,
        actions: <ChatAction>[ChatAction.breathing, ChatAction.article],
      ),
    ),
    ChatRule(
      intent: ChatIntent.anxiety,
      keywords: const <String>[
        'anxious', 'anxiety', 'panic', 'worried', 'worry', 'nervous',
        'heart racing', 'overthinking', 'cant breathe',
        'قلق', 'قلقان', 'خايف', 'توتر', 'هلع', 'تفكير زايد', 'قلبي يدق',
        'ضيقه', 'مخنوق',
      ],
      starterEn: 'I feel anxious',
      starterAr: 'حاسس بقلق',
      reply: const ChatReply(
        textEn:
            'Anxiety makes the next hour feel like the rest of your life. '
            'Two minutes of slower breathing usually takes the edge off. '
            'Want to try?',
        textAr:
            'القلقُ صوتُه عالٍ، وهو بارعٌ في أن يجعل الساعة القادمة تبدو كبقيّة '
            'عمرك. وإبطاءُ النفَس دقيقتَين يُخفّف الحدّة بما يكفي لتعود إلى التفكير. '
            'أنجرّب؟',
        intent: ChatIntent.anxiety,
        actions: <ChatAction>[ChatAction.breathing, ChatAction.assessment],
      ),
    ),
    ChatRule(
      intent: ChatIntent.lowMood,
      keywords: const <String>[
        'sad', 'depressed', 'down', 'low', 'crying', 'unhappy', 'miserable',
        'no energy', 'cant get up',
        'حزين', 'زعلان', 'مكتيب', 'مكتئب', 'ابكي', 'بكيت', 'تعبان نفسيا',
        'ما لي نفس', 'ما عندي طاقه',
      ],
      starterEn: 'I feel low',
      starterAr: 'حاسس اني حزين',
      reply: const ChatReply(
        textEn:
            'Sorry it is heavy right now. You do not have to explain it. '
            'If it has been like this most days for a couple of weeks, '
            'it is worth talking to someone.',
        textAr:
            'يؤسفني أنّه ثقيلٌ عليك الآن. ولستَ مضطرًّا أن تشرحه لي أو تُبرّره. '
            'وإن كان هذا حالَك أكثرَ الأيّام منذ أسبوعين، فهذا ممّا يستحقّ أن تحدّث '
            'فيه أحدًا — لا لأنّ فيك عيبًا، بل لأنّه أسهل مع مساعدة.',
        intent: ChatIntent.lowMood,
        actions: <ChatAction>[ChatAction.assessment, ChatAction.bookAppointment],
      ),
    ),
    ChatRule(
      intent: ChatIntent.loneliness,
      keywords: const <String>[
        'lonely', 'alone', 'no friends', 'nobody', 'isolated', 'homesick',
        'وحيد', 'لوحدي', 'ما عندي اصدقا', 'محد', 'وحده', 'مشتاق لاهلي',
        'لحالي', 'بروحي', 'ما احد معاي',
      ],
      starterEn: 'I feel lonely',
      starterAr: 'حاسس اني وحيد',
      reply: const ChatReply(
        textEn:
            'Feeling alone in a crowded place is more common than it looks. '
            'Is there one person you could message today? Not about this, '
            'just to talk.',
        textAr:
            'أن تكون بين الناس وتشعر بالوحدة من أغرب ما في الجامعة، وهو أكثر '
            'شيوعًا ممّا يبدو من الخارج. أهناك شخصٌ واحد تستطيع أن تراسله اليوم — '
            'لا عن هذا، بل لمجرّد الحديث؟',
        intent: ChatIntent.loneliness,
        actions: <ChatAction>[ChatAction.article],
      ),
    ),
    ChatRule(
      intent: ChatIntent.motivation,
      keywords: const <String>[
        'no motivation', 'procrastinating', 'procrastination', 'lazy',
        'cant focus', 'cannot focus', 'distracted', 'wasting time',
        'ما عندي دافع', 'تسويف', 'كسل', 'ما اقدر اركز', 'اضيع وقتي',
      ],
      starterEn: 'I keep procrastinating',
      starterAr: 'عندي تسويف',
      reply: const ChatReply(
        textEn:
            'Putting things off is usually not laziness. The task just feels too '
            'big to start. Make the first step tiny — five minutes, one '
            'paragraph — and go from there.',
        textAr:
            'التسويفُ غالبًا ليس كسلًا، بل مهمّةً تبدو أكبر من أن تُبدأ. '
            'فاجعل الخطوة الأولى صغيرةً إلى حدّ الإحراج — خمس دقائق، فقرة واحدة — '
            'ودَعِ الاندفاع يُكمل.',
        intent: ChatIntent.motivation,
        actions: <ChatAction>[ChatAction.article],
      ),
    ),
    ChatRule(
      intent: ChatIntent.askHelp,
      keywords: const <String>[
        'need help', 'talk to someone', 'see a counsellor', 'counselor',
        'therapist', 'appointment', 'professional help',
        'ابي مساعده', 'احتاج مساعده', 'اكلم احد', 'مرشد', 'معالج', 'موعد',
      ],
      starterEn: 'I want to talk to someone',
      starterAr: 'ابي اكلم احد',
      reply: const ChatReply(
        textEn:
            'Asking is the hard part, and you just did it. Seeing a counsellor is '
            'a normal thing to do, not a last resort.',
        textAr:
            'الطلبُ هو الجزء الصعب، وقد فعلتَه للتوّ. وحجزُ جلسةٍ مع مرشد خطوةٌ '
            'عاديّة لا ملاذٌ أخير — يفعلها كثيرٌ من الطلبة في فصلٍ عاديّ.',
        intent: ChatIntent.askHelp,
        actions: <ChatAction>[ChatAction.bookAppointment],
      ),
    ),
    ChatRule(
      intent: ChatIntent.gratitude,
      keywords: const <String>[
        'thank you', 'thanks', 'that helped', 'feeling better', 'appreciate',
        'شكرا', 'مشكور', 'ساعدني', 'ارتحت', 'احسن الحين',
      ],
      reply: const ChatReply(
        textEn:
            'Glad to hear it. Come back any time, not just on the hard days.',
        textAr:
            'يسعدني ذلك. وعُدْ متى شئت — في الأيّام العاديّة أيضًا، لا الصعبة وحدها.',
        intent: ChatIntent.gratitude,
      ),
    ),
  ];

  static List<ChatRule> get suggestions =>
      rules.where((ChatRule r) => r.isSuggestable).toList(growable: false);

  ChatReply respond(String message) {
    final SafetyAssessment risk = safety.assess(message);
    if (risk.isCrisis) return crisisReply;

    final ChatReply topical = reply(message);

    if (risk.isElevated && topical.intent == ChatIntent.unknown) {
      return const ChatReply(
        textEn:
            'That sounds like a lot to carry. I cannot fix it, but I can sit with '
            'it for a minute. If it keeps feeling this way, a counsellor is '
            'worth it.',
        textAr:
            'يبدو هذا حِملًا ثقيلًا. ولن أدّعي أنّني أستطيع إصلاحه، لكنّي أستطيع أن '
            'أبقى معه لحظة — وإن استمرّ الشعور هكذا، فالحديثُ مع مرشدٍ يستحقّ.',
        intent: ChatIntent.lowMood,
        actions: <ChatAction>[ChatAction.breathing, ChatAction.bookAppointment],
      );
    }

    return topical;
  }

  ChatReply reply(String message) {
    final String n = SafetyService.normalise(message);
    if (n.isEmpty) return fallbackReply;

    ChatRule? best;
    int bestScore = 0;

    for (final ChatRule rule in rules) {
      int score = 0;
      for (final String keyword in rule.keywords) {
        final String k = SafetyService.normalise(keyword);
        if (k.isNotEmpty && _startsAWord(n, k)) score += k.length;
      }
      if (score > bestScore) {
        bestScore = score;
        best = rule;
      }
    }

    return best?.reply ?? fallbackReply;
  }

  static bool _startsAWord(String text, String keyword) {
    for (int from = 0;;) {
      final int i = text.indexOf(keyword, from);
      if (i < 0) return false;
      if (_isWordStart(text, i)) return true;
      from = i + 1;
    }
  }

  static const String _arabicPrefixes = 'الوفبك';

  static bool _isWordStart(String text, int i) {
    if (i == 0 || text[i - 1] == ' ') return true;

    int seen = 0;
    for (int j = i - 1; j >= 0 && text[j] != ' '; j--) {
      if (seen == 3 || !_arabicPrefixes.contains(text[j])) return false;
      seen++;
    }
    return true;
  }
}
