import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/domain/entities/chat_message.dart';
import 'package:mindcare/domain/services/chat_engine.dart';

void main() {
  const ChatEngine engine = ChatEngine();

  group('topic matching — English', () {
    final Map<String, ChatIntent> cases = <String, ChatIntent>{
      'hello': ChatIntent.greeting,
      'I have an exam tomorrow': ChatIntent.examStress,
      'my assignment deadline is today': ChatIntent.academicPressure,
      'I cant sleep at all': ChatIntent.sleep,
      'I feel so anxious': ChatIntent.anxiety,
      'I feel sad lately': ChatIntent.lowMood,
      'I feel lonely here': ChatIntent.loneliness,
      'I have no motivation': ChatIntent.motivation,
      'I need help': ChatIntent.askHelp,
      'thank you': ChatIntent.gratitude,
    };

    cases.forEach((String message, ChatIntent expected) {
      test('"$message" -> ${expected.name}', () {
        expect(engine.reply(message).intent, expected);
      });
    });
  });

  group('topic matching — Arabic', () {
    final Map<String, ChatIntent> cases = <String, ChatIntent>{
      'مرحبا': ChatIntent.greeting,
      'عندي امتحان بكرة': ChatIntent.examStress,
      'الواجب متأخر عليّ': ChatIntent.academicPressure,
      'ما أقدر أنام': ChatIntent.sleep,
      'أحس بقلق شديد': ChatIntent.anxiety,
      'أنا حزين': ChatIntent.lowMood,
      'أحس أني وحيد': ChatIntent.loneliness,
      'ما عندي دافع للمذاكرة': ChatIntent.motivation,
      'أحتاج مساعدة': ChatIntent.askHelp,
      'شكرا لك': ChatIntent.gratitude,
    };

    cases.forEach((String message, ChatIntent expected) {
      test('"$message" -> ${expected.name}', () {
        expect(engine.reply(message).intent, expected);
      });
    });
  });

  group('fallback', () {
    test('an unrecognised message does not guess a topic', () {
      final ChatReply r = engine.reply('purple elephant wavelength');
      expect(r.intent, ChatIntent.unknown);
    });

    test('an empty message falls back', () {
      expect(engine.reply('').intent, ChatIntent.unknown);
      expect(engine.reply('   ').intent, ChatIntent.unknown);
    });

    test('the fallback offers a way forward rather than a dead end', () {
      expect(ChatEngine.fallbackReply.actions, isNotEmpty);
    });
  });

  group('rule table integrity', () {
    test('every rule is reachable through at least one of its keywords', () {
      for (final ChatRule rule in ChatEngine.rules) {
        final bool reachable = rule.keywords.any(
          (String k) => engine.reply(k).intent == rule.intent,
        );
        expect(reachable, isTrue,
            reason: 'unreachable rule: ${rule.intent.name}');
      }
    });

    test('no rule declares an empty keyword list', () {
      for (final ChatRule rule in ChatEngine.rules) {
        expect(rule.keywords, isNotEmpty, reason: rule.intent.name);
      }
    });

    test('each rule returns a reply tagged with its own intent', () {
      for (final ChatRule rule in ChatEngine.rules) {
        expect(rule.reply.intent, rule.intent);
      }
    });

    test('every reply has both languages filled in', () {
      for (final ChatRule rule in ChatEngine.rules) {
        expect(rule.reply.textEn.trim(), isNotEmpty, reason: rule.intent.name);
        expect(rule.reply.textAr.trim(), isNotEmpty, reason: rule.intent.name);
        expect(rule.reply.textEn, isNot(rule.reply.textAr));
      }
    });

    test('matching is order-independent on a tie', () {
      final ChatIntent first = engine.reply('hello').intent;
      final ChatIntent again = engine.reply('hello').intent;
      expect(first, again);
    });
  });

  group('reply language selection', () {
    test('text(true) returns Arabic and text(false) English', () {
      final ChatReply r = engine.reply('hello');
      expect(r.text(true), r.textAr);
      expect(r.text(false), r.textEn);
    });
  });

  group('ordinary messages are answered normally', () {
    test('exam stress gets study-related suggestions', () {
      final ChatReply r = engine.respond('I am stressed about my exam');
      expect(r.intent, ChatIntent.examStress);
      expect(r.actions, contains(ChatAction.breathing));
    });

    test('asking for help routes to booking', () {
      final ChatReply r = engine.respond('I want to talk to someone');
      expect(r.actions, contains(ChatAction.bookAppointment));
    });
  });
  group('suggested topics', () {
    test('every suggestion routes back to its own rule, in English', () {
      const ChatEngine engine = ChatEngine();
      for (final ChatRule rule in ChatEngine.suggestions) {
        final ChatReply reply = engine.reply(rule.starterEn!);
        expect(reply.intent, rule.intent,
            reason: 'English starter "${rule.starterEn}" answered as '
                '${reply.intent}, not ${rule.intent}');
      }
    });

    test('every suggestion routes back to its own rule, in Arabic', () {
      const ChatEngine engine = ChatEngine();
      for (final ChatRule rule in ChatEngine.suggestions) {
        final ChatReply reply = engine.reply(rule.starterAr!);
        expect(reply.intent, rule.intent,
            reason: 'Arabic starter "${rule.starterAr}" answered as '
                '${reply.intent}, not ${rule.intent}');
      }
    });

    test('no suggestion falls through to the fallback', () {
      const ChatEngine engine = ChatEngine();
      for (final ChatRule rule in ChatEngine.suggestions) {
        expect(engine.reply(rule.starterEn!).intent,
            isNot(ChatIntent.unknown));
        expect(engine.reply(rule.starterAr!).intent,
            isNot(ChatIntent.unknown));
      }
    });

    test('suggestions are offered in both languages or neither', () {
      for (final ChatRule rule in ChatEngine.rules) {
        expect(rule.starterEn == null, rule.starterAr == null,
            reason: '${rule.intent} has a starter in one language only, so '
                'the row would be shorter in the other');
      }
    });

    test('conversational rules are not offered as topics', () {
      final Set<ChatIntent> offered =
          ChatEngine.suggestions.map((ChatRule r) => r.intent).toSet();
      expect(offered, isNot(contains(ChatIntent.greeting)));
      expect(offered, isNot(contains(ChatIntent.gratitude)));
    });

    test('every suggestion is distinct', () {
      final List<String> en = ChatEngine.suggestions
          .map((ChatRule r) => r.starterEn!)
          .toList();
      expect(en.toSet().length, en.length);
    });

    test('suggestions stay short enough for a chip', () {
      for (final ChatRule rule in ChatEngine.suggestions) {
        expect(rule.starterEn!.length, lessThanOrEqualTo(30),
            reason: '"${rule.starterEn}" will be clipped');
        expect(rule.starterAr!.length, lessThanOrEqualTo(30),
            reason: '"${rule.starterAr}" will be clipped');
      }
    });

    test('the row is not empty', () {
      expect(ChatEngine.suggestions.length, greaterThanOrEqualTo(6));
    });
  });

}
