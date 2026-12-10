import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/domain/entities/chat_message.dart';
import 'package:mindcare/domain/services/chat_engine.dart';

void main() {
  const ChatEngine engine = ChatEngine();

  ChatIntent intentOf(String message) => engine.respond(message).intent;

  group('a keyword must not match inside an unrelated word', () {
    const List<String> notGreetings = <String>[
      'this is hard',
      'I am thinking about dropping out',
      'everything is a machine',
      'while I study I lose focus',
      'what is this app',
    ];

    for (final String message in notGreetings) {
      test('"$message" is not read as a greeting', () {
        expect(intentOf(message), isNot(ChatIntent.greeting));
      });
    }

    test('an actual greeting still matches', () {
      expect(intentOf('hi'), ChatIntent.greeting);
      expect(intentOf('hello there'), ChatIntent.greeting);
    });
  });

  group('Arabic particles attached to a word still match', () {
    const Map<String, ChatIntent> cases = <String, ChatIntent>{
      'احس بقلق شديد': ChatIntent.anxiety,
      'ما عندي دافع للمذاكرة': ChatIntent.motivation,
      'ما اقدر انام': ChatIntent.sleep,
      'عندي اختبار بكرة': ChatIntent.examStress,
      'احس اني لحالي': ChatIntent.loneliness,
    };

    cases.forEach((String message, ChatIntent expected) {
      test('"$message" -> ${expected.name}', () {
        expect(intentOf(message), expected);
      });
    });
  });

  group('plain English topics still land', () {
    const Map<String, ChatIntent> cases = <String, ChatIntent>{
      'my exam is tomorrow and I have not started': ChatIntent.examStress,
      'I cannot sleep at night': ChatIntent.sleep,
      'I have no motivation to study': ChatIntent.motivation,
      'I feel alone here': ChatIntent.loneliness,
      'thank you so much': ChatIntent.gratitude,
      'I am behind on everything': ChatIntent.academicPressure,
    };

    cases.forEach((String message, ChatIntent expected) {
      test('"$message" -> ${expected.name}', () {
        expect(intentOf(message), expected);
      });
    });
  });

  test('a suffix still counts, so plurals and inflections match', () {
    expect(intentOf('my exams are next week'), ChatIntent.examStress);
  });
}
