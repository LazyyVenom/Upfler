import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/shared/widgets/ui_divider.dart';
import 'package:upfler_mobile/shared/widgets/ui_failure.dart';
import 'package:upfler_mobile/core/api/api_error.dart';
import 'package:upfler_mobile/features/habits/providers/habit_logs_provider.dart';
import 'package:upfler_mobile/features/habits/widgets/habit_log_row.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_skeleton.dart';
import 'package:upfler_mobile/shared/widgets/ui_toast.dart';

class HabitHistoryLogList extends ConsumerWidget {
  const HabitHistoryLogList({
    super.key,
    required this.templateId,
    this.unitAbbreviation,
  });

  final String templateId;
  final String? unitAbbreviation;

  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final toast = UiToast.of(context);
    try {
      await ref.read(habitLogsProvider(templateId).notifier).remove(id);
    } on Object catch (error) {
      if (isCancelled(error)) return;
      toast.push(text: apiErrorMessage(error, 'Failed to delete log'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = habitLogsProvider(templateId);
    final logs = ref.watch(provider);
    final unit = unitAbbreviation ?? '';
    return logs.when(
      loading: () => const UiSkeleton(height: UiSpace.s12),
      error: (error, _) => UiFailureInline(
        error: error,
        onRetry: () => ref.invalidate(provider),
      ),
      data: (items) => Column(
        children: [
          for (final (index, log) in items.indexed) ...[
            if (index > 0) const UiDivider(),
            HabitLogRow(
              key: ValueKey(log.id),
              log: log,
              unit: unit,
              onDelete: () => _delete(context, ref, log.id),
            ),
          ],
        ],
      ),
    );
  }
}
