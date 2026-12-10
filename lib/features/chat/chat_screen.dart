import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/features.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../core/widgets/mood_visuals.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/mood_entry.dart';
import '../../domain/entities/student_life.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/services/chat_engine.dart';
import '../../l10n/generated/app_localizations.dart';

final FutureProvider<List<ChatMessage>> chatHistoryProvider =
    FutureProvider<List<ChatMessage>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <ChatMessage>[];
  return ref.watch(chatRepositoryProvider).history(user.id);
});

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  static const Uuid _uuid = Uuid();

  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() => _sendText(_input.text);

  Future<void> _sendText(String raw) async {
    final String text = raw.trim();
    final AppUser? user = ref.read(currentUserProvider);
    if (text.isEmpty || user == null || _sending) return;

    setState(() => _sending = true);
    _input.clear();

    final bool arabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final ChatRepository repo = ref.read(chatRepositoryProvider);
    final ChatEngine engine = ref.read(chatEngineProvider);
    final DateTime now = DateTime.now();

    final ChatReply reply = engine.respond(text);

    await repo.add(ChatMessage(
      id: _uuid.v4(),
      userId: user.id,
      sender: ChatSender.user,
      text: text,
      createdAt: now,
      riskFlagged: reply.isCrisis,
    ));

    await repo.add(ChatMessage(
      id: _uuid.v4(),
      userId: user.id,
      sender: ChatSender.assistant,
      text: reply.text(arabic),
      createdAt: now.add(const Duration(milliseconds: 1)),
      intent: reply.intent,
      actions: reply.actions,
      riskFlagged: reply.isCrisis,
    ));

    ref.read(dataRevisionProvider.notifier).state++;

    if (!mounted) return;
    setState(() => _sending = false);
    _scrollToEnd();

    if (reply.isCrisis) context.push(AppRoutes.safety);
  }

  void _runAction(ChatAction action) {
    switch (action) {
      case ChatAction.breathing:
        context.push('/relax/box_breathing');
      case ChatAction.article:
        context.push(AppRoutes.library);
      case ChatAction.assessment:
        context.push(AppRoutes.assessments);
      case ChatAction.bookAppointment:
        context.push(AppRoutes.bookAppointment);
      case ChatAction.safety:
        context.push(AppRoutes.safety);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<ChatMessage>> history =
        ref.watch(chatHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.chatClear,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () async {
              final AppUser? user = ref.read(currentUserProvider);
              if (user == null) return;
              await ref.read(chatRepositoryProvider).clear(user.id);
              ref.read(dataRevisionProvider.notifier).state++;
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
              child: DisclaimerNote(
                text: l10n.chatDisclaimer,
                icon: Icons.smart_toy_outlined,
              ),
            ),
            Expanded(
              child: history.when(
                loading: () => const LoadingView(),
                error: (Object e, _) =>
                    ErrorView(message: l10n.commonSomethingWrong),
                data: (List<ChatMessage> messages) {
                  if (messages.isEmpty) {
                    return _Greeting(onAction: _runAction);
                  }
                  return ListView.builder(
                    controller: _scroll,
                    padding: AppSpacing.screen,
                    itemCount: messages.length,
                    itemBuilder: (BuildContext context, int i) => _Bubble(
                      message: messages[i],
                      onAction: _runAction,
                    ),
                  );
                },
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                      color: theme.colorScheme.outline.withValues(alpha: 0.6)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _TopicBar(onPick: _sendText),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0,
                        AppSpacing.md, AppSpacing.md),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _input,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(),
                            maxLines: 3,
                            minLines: 1,
                            decoration: InputDecoration(
                              hintText: l10n.chatHint,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.md,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        IconButton.filled(
                          onPressed: _sending ? null : _send,
                          icon: const Icon(Icons.send_rounded),
                          tooltip: l10n.commonSend,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

bool chatActionEnabled(ChatAction a) => switch (a) {
      ChatAction.assessment => Features.assessments,
      ChatAction.bookAppointment => Features.counselling,
      ChatAction.article => Features.tips,
      ChatAction.breathing || ChatAction.safety => true,
    };

class _TopicBar extends StatelessWidget {
  const _TopicBar({required this.onPick});

  final void Function(String) onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final List<ChatRule> topics = ChatEngine.suggestions;
    if (topics.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: topics.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int i) {
          final ChatRule rule = topics[i];
          return Center(
            child: ActionChip(
              label: Text(rule.starter(arabic)),
              side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.8),
              ),
              onPressed: () => onPick(rule.starter(arabic)),
            ),
          );
        },
      ),
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting({required this.onAction});

  final void Function(ChatAction) onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final MoodEntry? today =
        ref.watch(todayMoodProvider).maybeWhen(
              data: (MoodEntry? m) => m,
              orElse: () => null,
            );

    final Deadline? next = ref.watch(deadlinesProvider).maybeWhen(
          data: (List<Deadline> list) {
            final List<Deadline> open =
                list.where((Deadline d) => !d.done && !d.isPast).toList()
                  ..sort((Deadline a, Deadline b) =>
                      a.dueAt.compareTo(b.dueAt));
            return open.isEmpty ? null : open.first;
          },
          orElse: () => null,
        );

    final List<String> context_ = <String>[
      if (today != null)
        l10n.chatContextMood(MoodVisuals.label(l10n, today.mood)),
      if (next != null)
        l10n.chatContextDeadline(next.title, '${next.daysLeft()}'),
    ];

    return ListView(
      padding: AppSpacing.screen,
      children: <Widget>[
        const SizedBox(height: AppSpacing.xxl),
        Center(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.chat_bubble_outline,
                size: 32, color: theme.colorScheme.primary),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.chatGreeting,
            style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),

        if (context_.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              children: <Widget>[
                for (final String line in context_) ...<Widget>[
                  Text(
                    line.replaceAll('**', ''),
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.chatContextStartThere,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ],

        const SizedBox(height: AppSpacing.xxl),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            ActionChip(
              avatar: const Icon(Icons.air_outlined, size: 17),
              label: Text(l10n.chatSuggestExercise),
              onPressed: () => onAction(ChatAction.breathing),
            ),
            ActionChip(
              avatar: const Icon(Icons.menu_book_outlined, size: 17),
              label: Text(l10n.chatSuggestArticle),
              onPressed: () => onAction(ChatAction.article),
            ),
            ActionChip(
              avatar: const Icon(Icons.event_available_outlined, size: 17),
              label: Text(l10n.chatSuggestBook),
              onPressed: () => onAction(ChatAction.bookAppointment),
            ),
          ],
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.onAction});

  final ChatMessage message;
  final void Function(ChatAction) onAction;

  String _actionLabel(AppL10n l10n, ChatAction a) => switch (a) {
        ChatAction.breathing => l10n.chatSuggestExercise,
        ChatAction.article => l10n.chatSuggestArticle,
        ChatAction.assessment => l10n.assessTitle,
        ChatAction.bookAppointment => l10n.chatSuggestBook,
        ChatAction.safety => l10n.safetyTalkToCounsellor,
      };

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool isUser = message.sender == ChatSender.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: <Widget>[
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: isUser
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(AppSpacing.radiusMd),
                  topRight: const Radius.circular(AppSpacing.radiusMd),
                  bottomLeft: Radius.circular(isUser ? AppSpacing.radiusMd : 4),
                  bottomRight:
                      Radius.circular(isUser ? 4 : AppSpacing.radiusMd),
                ),
                border: isUser
                    ? null
                    : Border.all(color: theme.colorScheme.outline),
              ),
              child: Text(
                message.text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isUser ? theme.colorScheme.onPrimary : null,
                  height: 1.55,
                ),
              ),
            ),
          ),
          if (!isUser && message.actions.any(chatActionEnabled)) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: message.actions
                  .where(chatActionEnabled)
                  .map((ChatAction a) => ActionChip(
                        label: Text(_actionLabel(l10n, a)),
                        onPressed: () => onAction(a),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}
