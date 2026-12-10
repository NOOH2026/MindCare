import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities/article.dart';
import '../../l10n/generated/app_localizations.dart';
import 'library_screen.dart';

class ArticleScreen extends ConsumerWidget {
  const ArticleScreen({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';

    final AsyncValue<List<Article>> articles = ref.watch(articlesProvider);

    return Scaffold(
      appBar: AppBar(),
      body: articles.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<Article> list) {
          final Article? a =
              list.where((Article x) => x.id == articleId).firstOrNull;

          if (a == null) {
            return ErrorView(message: l10n.commonSomethingWrong);
          }

          final List<String> body = arabic ? a.bodyAr : a.bodyEn;

          return PageBody(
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
                  style: theme.textTheme.displaySmall),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  Icon(Icons.schedule,
                      size: 14, color: theme.colorScheme.outline),
                  const SizedBox(width: AppSpacing.xs),
                  Text(l10n.libraryReadTime(a.readMinutes(arabic)),
                      style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              const Divider(),
              const SizedBox(height: AppSpacing.xl),

              ...body.map((String p) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: Text(
                      p,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.75),
                    ),
                  )),

              const SizedBox(height: AppSpacing.lg),
              DisclaimerNote(text: l10n.settingsDisclaimerBody),
            ],
          );
        },
      ),
    );
  }
}
