enum ArticleCategory {
  academicStress,
  anxiety,
  exams,
  sleep,
  timeManagement,
  emotional;

  static ArticleCategory fromName(String value) =>
      ArticleCategory.values.firstWhere(
        (ArticleCategory c) => c.name == value,
        orElse: () => ArticleCategory.emotional,
      );
}

class Article {
  const Article({
    required this.id,
    required this.category,
    required this.titleEn,
    required this.titleAr,
    required this.summaryEn,
    required this.summaryAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.publishedAt,
  });

  final String id;
  final ArticleCategory category;
  final String titleEn;
  final String titleAr;
  final String summaryEn;
  final String summaryAr;

  final List<String> bodyEn;
  final List<String> bodyAr;
  final DateTime publishedAt;

  int readMinutes(bool arabic) {
    final List<String> body = arabic ? bodyAr : bodyEn;
    final int words = body
        .join(' ')
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .length;
    final int minutes = (words / 180).ceil();
    return minutes < 1 ? 1 : minutes;
  }
}
