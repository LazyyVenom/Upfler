import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/goals/data/goals_repository.dart';
import 'package:upfler_mobile/features/habits/data/habit_logs_repository.dart';
import 'package:upfler_mobile/features/habits/data/habits_repository.dart';
import 'package:upfler_mobile/features/learnings/data/learnings_repository.dart';
import 'package:upfler_mobile/features/social/data/social_repository.dart';
import 'package:upfler_mobile/features/social/models/composer_item.dart';
import 'package:upfler_mobile/features/tasks/data/tasks_repository.dart';
import 'package:upfler_mobile/shared/utils/dates.dart';

final composerSuggestionsProvider =
    FutureProvider.autoDispose<List<ComposerItem>>((ref) {
      ref.watch(currentUsernameProvider);
      return ref.read(socialRepositoryProvider).fetchPostSuggestions();
    });

final composerLogsProvider = FutureProvider.autoDispose<List<ComposerItem>>((
  ref,
) async {
  ref.watch(currentUsernameProvider);
  final today = todayKey(ref.watch(profileTimeZoneProvider));
  final habits = await ref.read(habitsRepositoryProvider).fetchMine();
  final logs = await ref
      .read(habitLogsRepositoryProvider)
      .fetch(fromDate: shiftDateKey(today, -6), toDate: today);
  final byId = {for (final habit in habits) habit.templateId: habit};
  return [
    for (final log in logs)
      if (byId[log.templateId] case final habit? when log.value > 0)
        ComposerItem.log(log, habit),
  ];
});

final composerTasksProvider = FutureProvider.autoDispose<List<ComposerItem>>((
  ref,
) async {
  ref.watch(currentUsernameProvider);
  final tasks = await ref.read(tasksRepositoryProvider).fetchMine();
  return [
    for (final done in [true, false])
      for (final task in tasks)
        if (task.completed == done) ComposerItem.task(task),
  ];
});

final composerLearningsProvider =
    FutureProvider.autoDispose<List<ComposerItem>>((ref) async {
      ref.watch(currentUsernameProvider);
      final learnings = await ref.read(learningsRepositoryProvider).list();
      return [for (final item in learnings) ComposerItem.learning(item)];
    });

final composerGoalsProvider = FutureProvider.autoDispose<List<ComposerItem>>((
  ref,
) async {
  ref.watch(currentUsernameProvider);
  final goals = await ref.read(goalsRepositoryProvider).fetchMine();
  return [for (final goal in goals) ComposerItem.goal(goal)];
});
