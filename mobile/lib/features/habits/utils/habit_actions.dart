import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/analytics/analytics_events.dart';
import 'package:upfler_mobile/core/api/api_error.dart';
import 'package:upfler_mobile/features/gamification/providers/reward_refresh.dart';
import 'package:upfler_mobile/features/habits/models/habit_log.dart';
import 'package:upfler_mobile/features/habits/models/take_habit_request.dart';
import 'package:upfler_mobile/features/habits/models/user_habit.dart';
import 'package:upfler_mobile/features/habits/providers/my_habits_provider.dart';
import 'package:upfler_mobile/features/habits/utils/habit_log_undo.dart';
import 'package:upfler_mobile/shared/utils/reward_toasts.dart';
import 'package:upfler_mobile/shared/widgets/ui_toast.dart';
import 'package:uuid/uuid.dart';

Future<void> _withRetry(
  UiToast toast,
  Future<void> Function() action, {
  required String failure,
}) async {
  try {
    await action();
  } on Object catch (error) {
    if (isCancelled(error)) return;
    toast.pushRetry(
      text: apiErrorMessage(error, failure),
      onRetry: () => _withRetry(toast, action, failure: failure),
    );
  }
}

Future<void> logHabitNow(
  BuildContext context,
  UserHabit habit,
  HabitLogCreate request, {
  required HabitLogSource source,
  BuildContext? anchor,
  bool undoable = false,
}) {
  final toast = UiToast.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final overlay = Navigator.of(context, rootNavigator: true).overlay!;
  final saved = request.copyWith(clientRequestId: const Uuid().v4());
  return _withRetry(toast, () async {
    final notifier = container.read(myHabitsProvider.notifier);
    final response = await notifier.logProgress(saved, source: source);
    if (!overlay.mounted) return;
    if (anchor != null && anchor.mounted) {
      announceRewards(anchor, response.rewards);
    } else {
      announceRewards(
        overlay.context,
        response.rewards,
        anchored: false,
        into: overlay,
      );
    }
    refreshAfterRewardsIn(container, response.rewards);
    if (!undoable) return;
    undoHabitLogToast(
      toast,
      notifier,
      response.id,
      templateId: habit.templateId,
      previousValue: habit.value,
    );
  }, failure: 'Could not log habit');
}

Future<void> saveHabitNow(
  BuildContext context,
  TakeHabitRequest request, {
  required String name,
  String? unitAbbreviation,
  String? source,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  return _withRetry(
    UiToast.of(context),
    () => container
        .read(myHabitsProvider.notifier)
        .take(
          request,
          name: name,
          unitAbbreviation: unitAbbreviation,
          source: source,
        ),
    failure: 'Could not save habit',
  );
}

Future<void> removeHabitNow(BuildContext context, String templateId) {
  final container = ProviderScope.containerOf(context, listen: false);
  return _withRetry(
    UiToast.of(context),
    () => container.read(myHabitsProvider.notifier).remove(templateId),
    failure: 'Could not remove habit',
  );
}
