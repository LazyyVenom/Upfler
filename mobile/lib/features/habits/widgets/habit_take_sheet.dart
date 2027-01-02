import 'dart:async';

import 'package:flutter/material.dart';
import 'package:upfler_mobile/features/habits/models/habit_template.dart';
import 'package:upfler_mobile/features/habits/models/take_habit_request.dart';
import 'package:upfler_mobile/features/habits/utils/habit_actions.dart';
import 'package:upfler_mobile/features/habits/utils/habit_format.dart';
import 'package:upfler_mobile/features/habits/widgets/habit_target_form.dart';
import 'package:upfler_mobile/shared/widgets/ui_sheet.dart';

Future<void> showHabitTakeSheet(
  BuildContext context,
  HabitTemplate template, {
  String? source,
}) {
  return showHabitAddSheet(
    context,
    templateId: template.id,
    name: template.name,
    unitAbbreviation: template.unitAbbreviation,
    source: source,
  );
}

Future<void> showHabitAddSheet(
  BuildContext context, {
  required String templateId,
  required String name,
  String? unitAbbreviation,
  HabitTargetValues? initial,
  String? source,
}) {
  return showUiSheet<void>(
    context,
    title: name,
    builder: (sheetContext) => HabitTargetForm(
      initial: initial,
      unitSuffix: unitSuffix(unitAbbreviation),
      submitLabel: 'Add',
      onSubmit: (values) {
        unawaited(
          saveHabitNow(
            sheetContext,
            TakeHabitRequest(
              templateId: templateId,
              targetValue: values.targetValue,
              targetType: values.targetType,
              publishingType: values.publishingType,
            ),
            name: name,
            unitAbbreviation: unitAbbreviation,
            source: source,
          ),
        );
        Navigator.of(sheetContext).pop();
      },
    ),
  );
}
