import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/analytics/analytics_events.dart';
import 'package:upfler_mobile/features/habits/providers/suggested_habits_provider.dart';
import 'package:upfler_mobile/features/habits/widgets/suggested_habit_list.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_failure.dart';
import 'package:upfler_mobile/shared/widgets/ui_skeletons.dart';

class FirstHabitList extends ConsumerWidget {
  const FirstHabitList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(suggestedHabitsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s2,
      children: [
        const SuggestedHabitsHeader(title: 'Pick your first habit'),
        if (habits.hasError)
          UiFailureInline(
            error: habits.error,
            onRetry: () => ref.invalidate(suggestedHabitsProvider),
          )
        else if (habits.isLoading && !habits.hasValue)
          const UiSkeletonBlock(rows: 4, rowHeight: 56)
        else
          SuggestedHabitTiles(
            habits: habits.value ?? const [],
            source: HabitAdoptSources.first,
          ),
      ],
    );
  }
}
