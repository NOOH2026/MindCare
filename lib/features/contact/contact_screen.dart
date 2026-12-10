import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/features.dart';
import '../../core/config/app_config.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  static Future<void> open(
    BuildContext context,
    Uri uri,
    String copyValue,
  ) async {
    final AppL10n l10n = AppL10n.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    bool ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      ok = false;
    } on MissingPluginException {
      ok = false;
    }
    if (ok) return;

    await Clipboard.setData(ClipboardData(text: copyValue));
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.contactCannotOpen)),
    );
  }

  static Future<void> _copy(BuildContext context, String value) async {
    final AppL10n l10n = AppL10n.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: value));
    messenger.showSnackBar(SnackBar(content: Text(l10n.contactCopied)));
  }

  static IconData iconFor(ContactMethod method) => switch (method) {
        ContactMethod.phone => Icons.call_outlined,
        ContactMethod.email => Icons.mail_outline,
        ContactMethod.website => Icons.language_outlined,
        ContactMethod.office => Icons.place_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final List<ContactChannel> channels = AppConfig.contactChannels;
    final String feedback = AppConfig.feedbackEmail;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.contactTitle)),
      body: PageBody(
        children: <Widget>[
          Text(l10n.contactIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.xl),

          if (Features.counselling) ...<Widget>[
            SectionHeader(title: l10n.contactBookSection),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.contactBookBody, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => context.push(AppRoutes.bookAppointment),
                    icon: const Icon(Icons.event_available_outlined),
                    label: Text(l10n.contactBookAction),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],

          SectionHeader(title: l10n.contactCentreSection),
          if (channels.isEmpty)
            DisclaimerNote(
              text: Features.counselling
                  ? l10n.contactNotConfigured
                  : l10n.contactNotConfiguredNoBooking,
              icon: Icons.info_outline,
            )
          else
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < channels.length; i++) ...<Widget>[
                    if (i > 0) const Divider(height: 1),
                    _ChannelTile(
                      channel: channels[i],
                      arabic: arabic,
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.xl),

          SectionHeader(title: l10n.contactFeedbackSection),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.contactFeedbackBody,
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.lg),
                if (feedback.isEmpty)
                  Text(
                    l10n.contactFeedbackNotSet,
                    style: theme.textTheme.bodySmall,
                  )
                else
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => open(
                      context,
                      Uri(
                        scheme: 'mailto',
                        path: feedback,
                        queryParameters: <String, String>{
                          'subject':
                              '${AppConfig.appName} ${AppConfig.appVersion}',
                        },
                      ),
                      feedback,
                    ),
                    icon: const Icon(Icons.mail_outline),
                    label: Text(l10n.contactFeedbackAction),
                  ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          SectionHeader(title: l10n.contactUrgentSection),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.contactUrgentBody,
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: AppColors.crisis,
                    side: const BorderSide(color: AppColors.crisis),
                  ),
                  onPressed: () => context.push(AppRoutes.safety),
                  icon: const Icon(Icons.favorite_outline),
                  label: Text(l10n.contactUrgentAction),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),
          DisclaimerNote(
            text: l10n.contactResponseNote,
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }
}

class _ChannelTile extends StatelessWidget {
  const _ChannelTile({required this.channel, required this.arabic});

  final ContactChannel channel;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final String? hours = arabic ? channel.hoursAr : channel.hoursEn;
    final Uri? uri = channel.uri;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: Icon(
        ContactScreen.iconFor(channel.method),
        color: theme.colorScheme.primary,
      ),
      title: Text(arabic ? channel.labelAr : channel.labelEn),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(channel.value),
          if (hours != null && hours.isNotEmpty)
            Text(hours, style: theme.textTheme.bodySmall),
        ],
      ),
      trailing: IconButton(
        tooltip: l10n.contactCopyHint,
        icon: const Icon(Icons.copy_outlined),
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        onPressed: () => ContactScreen._copy(context, channel.value),
      ),
      onTap: uri == null
          ? () => ContactScreen._copy(context, channel.value)
          : () => ContactScreen.open(context, uri, channel.value),
    );
  }
}
