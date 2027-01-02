import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:upfler_mobile/features/habits/models/habit_template.dart';
import 'package:upfler_mobile/shared/layout/tab_paths.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_card.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';

class HabitPeopleLink extends StatelessWidget {
  const HabitPeopleLink({super.key, required this.template});

  final HabitTemplate template;

  @override
  Widget build(BuildContext context) {
    final count = template.peopleCount;
    if (count == 0) return const SizedBox.shrink();
    final ui = context.ui;
    return Padding(
      padding: const EdgeInsets.only(top: UiSpace.s4),
      child: Semantics(
        button: true,
        child: UiCard(
          size: UiCardSize.lg,
          onTap: () =>
              context.push(tabPath(context, 'habits/${template.id}/people')),
          child: Row(
            spacing: UiSpace.s3,
            children: [
              FaIcon(
                FontAwesomeIcons.userGroup,
                size: UiIconSize.md,
                color: ui.accent,
              ),
              Expanded(
                child: UiText(
                  count == 1 ? '1 person does this' : '$count people do this',
                  size: UiTextSize.sm,
                  weight: UiWeight.semibold,
                  color: ui.text,
                ),
              ),
              FaIcon(
                FontAwesomeIcons.chevronRight,
                size: UiIconSize.sm,
                color: ui.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
