class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get hasRemoteBackend =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static const String forcedLocale = String.fromEnvironment('FORCE_LOCALE');

  static const String appName = 'MindCare';
  static const String appVersion = '0.1.0';

  static const String backend = 'Firebase';

  static const String studentName = 'Nooh Khalid';
  static const String studentId = '24s25215';
  static const String programme = 'Computer Science';
  static const String institution = 'Middle East College';
  static const String institutionShort = 'MEC';
  static const String supervisor = 'Dr. Vikas Rao Naidu';
  static const String academicYear = '2026';

  static const String demoPassword =
      String.fromEnvironment('DEMO_PASSWORD', defaultValue: 'Demo1234');

  static const List<EmergencyContact> emergencyContacts = <EmergencyContact>[];

  static const List<ContactChannel> contactChannels = <ContactChannel>[];

  static const String feedbackEmail =
      String.fromEnvironment('FEEDBACK_EMAIL');
}

enum ContactMethod {
  phone,

  email,

  website,

  office,
}

class ContactChannel {
  const ContactChannel({
    required this.method,
    required this.labelEn,
    required this.labelAr,
    required this.value,
    this.hoursEn,
    this.hoursAr,
  });

  final ContactMethod method;
  final String labelEn;
  final String labelAr;

  final String value;

  final String? hoursEn;
  final String? hoursAr;

  Uri? get uri => switch (method) {
        ContactMethod.phone => Uri(scheme: 'tel', path: value),
        ContactMethod.email => Uri(scheme: 'mailto', path: value),
        ContactMethod.website => Uri.parse(
            value.startsWith('http') ? value : 'https://$value',
          ),
        ContactMethod.office => null,
      };
}

class EmergencyContact {
  const EmergencyContact({
    required this.labelEn,
    required this.labelAr,
    required this.phone,
    this.availability,
  });

  final String labelEn;
  final String labelAr;
  final String phone;
  final String? availability;
}
