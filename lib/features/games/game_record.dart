import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/mind_game.dart';

Future<void> saveGameRun(
  WidgetRef ref, {
  required MindGameKind kind,
  required DateTime startedAt,
  required int score,
  required int total,
}) async {
  try {
    final AppUser? user = ref.read(currentUserProvider);
    if (user == null) return;

    await ref.read(mindGameRepositoryProvider).saveSession(MindGameSession(
          id: const Uuid().v4(),
          userId: user.id,
          kind: kind,
          startedAt: startedAt,
          durationSeconds: DateTime.now().difference(startedAt).inSeconds,
          score: score,
          total: total,
        ));
    ref.read(dataRevisionProvider.notifier).state++;
  } catch (_) {
  }
}
