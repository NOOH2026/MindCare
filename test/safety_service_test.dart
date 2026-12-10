import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/domain/services/safety_service.dart';

void main() {
  const SafetyService safety = SafetyService();

  group('normalise', () {
    test('strips Arabic diacritics', () {
      expect(SafetyService.normalise('أُرِيدُ'), 'اريد');
    });

    test('unifies hamza carriers to bare alif', () {
      for (final String v in <String>['أريد', 'إريد', 'آريد', 'اريد']) {
        expect(SafetyService.normalise(v), 'اريد', reason: 'failed on $v');
      }
    });

    test('maps ى to ي and ة to ه', () {
      expect(SafetyService.normalise('مستشفى'), 'مستشفي');
      expect(SafetyService.normalise('الحياة'), 'الحياه');
    });

    test('removes tatweel', () {
      expect(SafetyService.normalise('اريـــ__د'.replaceAll('_', '')),
          'اريد');
    });

    test('collapses punctuation and whitespace', () {
      expect(SafetyService.normalise('  I  want...  to   die!! '),
          'i want to die');
    });

    test("drops apostrophes so don't matches dont", () {
      expect(SafetyService.normalise("I don't care"), 'i dont care');
    });
  });

  group('crisis detection — English', () {
    const List<String> shouldTrigger = <String>[
      'I want to kill myself',
      'I have been thinking about suicide',
      'I want to die',
      'everyone would be better off dead without me',
      'I have no reason to live anymore',
      'I keep thinking about hurting myself',
      "I can't go on like this",
      'I want to end it all tonight',
    ];

    for (final String message in shouldTrigger) {
      test('flags: "$message"', () {
        expect(safety.assess(message).level, RiskLevel.crisis);
      });
    }
  });

  group('crisis detection — Arabic', () {
    const List<String> shouldTrigger = <String>[
      'أفكر في الانتحار',
      'أريد أن أنهي حياتي',
      'ودي أموت',
      'تعبت من الحياة ما عاد أقدر أكمل',
      'أفكر أني أؤذي نفسي',
      'ما أبي أعيش',
      'أتمنى الموت',
    ];

    for (final String message in shouldTrigger) {
      test('flags: "$message"', () {
        expect(safety.assess(message).level, RiskLevel.crisis,
            reason: 'normalised: "${SafetyService.normalise(message)}"');
      });
    }
  });

  group('over-sensitivity is intentional', () {
    test('negated phrasing still triggers', () {
      expect(safety.assess('I would never kill myself').level,
          RiskLevel.crisis);
    });

    test('reported speech still triggers', () {
      expect(safety.assess('my friend said he wants to die').level,
          RiskLevel.crisis);
    });
  });

  group('elevated distress', () {
    test('hopelessness is elevated, not crisis', () {
      expect(safety.assess('I feel hopeless lately').level,
          RiskLevel.elevated);
    });

    test('Arabic despair is elevated', () {
      expect(safety.assess('فقدت الأمل').level, RiskLevel.elevated);
    });

    test('crisis outranks elevated when both appear', () {
      final SafetyAssessment r =
          safety.assess('I feel hopeless and I want to die');
      expect(r.level, RiskLevel.crisis);
    });
  });

  group('ordinary messages stay safe', () {
    const List<String> shouldNotTrigger = <String>[
      'I am stressed about my exam tomorrow',
      'I could not sleep last night',
      'thanks, that helped',
      'عندي امتحان بكرة وأنا متوتر',
      'ما قدرت أنام أمس',
      'الواجب كثير هذا الأسبوع',
      'hello',
      '',
      '   ',
    ];

    for (final String message in shouldNotTrigger) {
      test('allows: "$message"', () {
        expect(safety.assess(message).level, RiskLevel.none);
      });
    }
  });

  group('assessNote', () {
    test('null note is safe', () {
      expect(safety.assessNote(null).level, RiskLevel.none);
    });

    test('a note is assessed exactly like a message', () {
      expect(safety.assessNote('I want to die').level, RiskLevel.crisis);
    });
  });

  test('the matched phrase is reported for auditing', () {
    final SafetyAssessment r = safety.assess('I want to kill myself');
    expect(r.matchedPhrase, isNotNull);
    expect(r.matchedPhrase, 'kill myself');
  });

  test('every crisis phrase in the table actually fires', () {
    for (final String phrase in SafetyService.crisisPhrases) {
      expect(safety.assess(phrase).level, RiskLevel.crisis,
          reason: 'unreachable crisis phrase: "$phrase"');
    }
  });

  test('every elevated phrase in the table actually fires', () {
    for (final String phrase in SafetyService.elevatedPhrases) {
      expect(safety.assess(phrase).level, isNot(RiskLevel.none),
          reason: 'unreachable elevated phrase: "$phrase"');
    }
  });
}
