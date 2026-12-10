import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/article.dart';
import '../../l10n/generated/app_localizations.dart';

final FutureProvider<List<Article>> articlesProvider =
    FutureProvider<List<Article>>(
  (Ref ref) => ref.watch(libraryRepositoryProvider).listArticles(),
);

String categoryLabel(AppL10n l10n, ArticleCategory c) => switch (c) {
      ArticleCategory.academicStress => l10n.catAcademicStress,
      ArticleCategory.anxiety => l10n.catAnxiety,
      ArticleCategory.exams => l10n.catExams,
      ArticleCategory.sleep => l10n.catSleep,
      ArticleCategory.timeManagement => l10n.catTimeManagement,
      ArticleCategory.emotional => l10n.catEmotional,
    };

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  ArticleCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';

    final AsyncValue<List<Article>> articles = ref.watch(articlesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.libraryTitle)),
      body: articles.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<Article> all) {
          final List<Article> list = _filter == null
              ? all
              : all.where((Article a) => a.category == _filter).toList();

          return Column(
            children: <Widget>[
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                  children: <Widget>[
                    Padding(
                      padding:
                          const EdgeInsets.only(right: AppSpacing.sm),
                      child: FilterChip(
                        label: Text(l10n.libraryAll),
                        selected: _filter == null,
                        onSelected: (_) => setState(() => _filter = null),
                      ),
                    ),
                    ...ArticleCategory.values.map(
                      (ArticleCategory c) => Padding(
                        padding:
                            const EdgeInsets.only(right: AppSpacing.sm),
                        child: FilterChip(
                          label: Text(categoryLabel(l10n, c)),
                          selected: _filter == c,
                          onSelected: (_) => setState(() => _filter = c),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(
                        icon: Icons.menu_book_outlined,
                        title: l10n.libraryEmpty,
                      )
                    : ListView.separated(
                        padding: AppSpacing.screen,
                        itemCount: list.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (BuildContext context, int i) {
                          final Article a = list[i];
                          return SectionCard(
                            onTap: () => context.push('/library/${a.id}'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  categoryLabel(l10n, a.category),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(arabic ? a.titleAr : a.titleEn,
                                    style: theme.textTheme.titleMedium),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  arabic ? a.summaryAr : a.summaryEn,
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  children: <Widget>[
                                    Icon(Icons.schedule,
                                        size: 14,
                                        color: theme.colorScheme.outline),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      l10n.libraryReadTime(
                                          a.readMinutes(arabic)),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
