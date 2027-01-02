import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:upfler_mobile/features/habits/models/habit_template.dart';
import 'package:upfler_mobile/features/habits/models/user_habit.dart';
import 'package:upfler_mobile/features/habits/providers/my_habits_provider.dart';
import 'package:upfler_mobile/features/habits/widgets/habit_take_sheet.dart';
import 'package:upfler_mobile/features/habits/widgets/habit_template_tile.dart';
import 'package:upfler_mobile/features/habits/widgets/start_new_habit_row.dart';
import 'package:upfler_mobile/shared/layout/tab_paths.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';

class SuggestedHabitsHeader extends StatelessWidget {
  const SuggestedHabitsHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: UiText(
            title,
            size: UiTextSize.base,
            weight: UiWeight.bold,
            color: context.ui.textHeading,
          ),
        ),
        UiButton(
          label: 'See all',
          variant: UiButtonVariant.ghost,
          size: UiButtonSize.xs,
          onPressed: () => context.push(habitTemplatesPath),
        ),
      ],
    );
  }
}

class SuggestedHabitTiles extends ConsumerWidget {
  const SuggestedHabitTiles({
    super.key,
    required this.habits,
    required this.source,
  });

  final List<HabitTemplate> habits;
  final String source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final added = {
      for (final habit
          in ref.watch(myHabitsProvider).value ?? const <UserHabit>[])
        habit.templateId,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s2,
      children: [
        for (final habit in habits)
          HabitTemplateTile(
            key: ValueKey(habit.id),
            name: habit.name,
            category: habit.categoryName,
            note: habit.reason,
            people: habit.peopleCount,
            onTap: added.contains(habit.id)
                ? () => context.push(tabPath(context, 'habits/${habit.id}'))
                : () => showHabitTakeSheet(context, habit, source: source),
            trailing: FaIcon(
              added.contains(habit.id)
                  ? FontAwesomeIcons.check
                  : FontAwesomeIcons.plus,
              size: UiIconSize.sm,
              color: added.contains(habit.id) ? ui.accent : ui.textMuted,
            ),
          ),
      ],
    );
  }
}
