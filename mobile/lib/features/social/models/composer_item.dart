import 'package:intl/intl.dart';
import 'package:upfler_mobile/core/models/publishing_type.dart';
import 'package:upfler_mobile/features/goals/models/goal.dart';
import 'package:upfler_mobile/features/habits/models/habit_log.dart';
import 'package:upfler_mobile/features/habits/models/user_habit.dart';
import 'package:upfler_mobile/features/learnings/models/learning.dart';
import 'package:upfler_mobile/features/social/models/attachment_type.dart';
import 'package:upfler_mobile/features/social/models/create_post_request.dart';
import 'package:upfler_mobile/features/social/models/post_snapshot.dart';
import 'package:upfler_mobile/features/tasks/models/task.dart';
import 'package:upfler_mobile/shared/utils/dates.dart';
import 'package:upfler_mobile/shared/utils/number_format.dart';

const maxPostAttachments = 10;

int _rank(PublishingType type) => switch (type) {
  PublishingType.private => 0,
  PublishingType.friends => 1,
  PublishingType.public => 2,
};

class ComposerItem {
  const ComposerItem({
    required this.key,
    required this.request,
    required this.publishingType,
    required this.label,
    required this.snapshot,
    this.detail = '',
    this.streak,
    this.automatic = false,
    this.today = false,
  });

  factory ComposerItem.suggestion(Map<String, dynamic> json) {
    final type = AttachmentType.values.firstWhere(
      (type) => _wireNames[type] == json['attachment_type'],
    );
    final snapshot = PostSnapshot.fromJson(
      json['snapshot_data'] as Map<String, dynamic>,
    );
    final isLog = type == AttachmentType.habitLog;
    return ComposerItem._saved(
      type,
      json['id'] as String,
      publishingType: PublishingType.values.byName(
        (json['publishing_type'] as String).toLowerCase(),
      ),
      snapshot: snapshot,
      label: (isLog ? snapshot.habitName : snapshot.title) ?? '',
      detail: isLog
          ? _amount(
              snapshot.loggedValue ?? 0,
              snapshot.targetValue ?? 0,
              snapshot.unit,
            )
          : '',
      streak: snapshot.streakDays,
      automatic: isLog && json['already_posted'] != true,
      today: true,
    );
  }

  factory ComposerItem.log(HabitLogListItem log, UserHabit habit) {
    final day = DateFormat('d MMM').format(parseDateKey(log.date));
    final amount = _amount(
      log.value,
      habit.targetValue,
      habit.unitAbbreviation,
    );
    return ComposerItem._saved(
      AttachmentType.habitLog,
      log.id,
      publishingType: habit.publishingType ?? PublishingType.private,
      snapshot: PostSnapshot(
        habitId: habit.templateId,
        habitName: habit.name,
        loggedValue: log.value,
        targetValue: habit.targetValue,
        unit: habit.unitAbbreviation,
      ),
      label: habit.name,
      detail: '$amount · $day',
    );
  }

  factory ComposerItem.task(Task task) => ComposerItem._saved(
    AttachmentType.task,
    task.id,
    publishingType: task.publishingType,
    snapshot: PostSnapshot(
      taskId: task.id,
      title: task.title,
      completed: task.completed,
    ),
    label: task.title,
    detail: task.completed ? 'Done' : '',
  );

  factory ComposerItem.learning(Learning learning) => ComposerItem._saved(
    AttachmentType.learning,
    learning.id,
    publishingType: learning.publishingType ?? PublishingType.private,
    snapshot: PostSnapshot(title: learning.title, takeaway: learning.takeaway),
    label: learning.title,
  );

  factory ComposerItem.goal(Goal goal) => ComposerItem._saved(
    AttachmentType.goal,
    goal.id,
    publishingType: goal.publishingType,
    snapshot: PostSnapshot(goalId: goal.id, title: goal.title),
    label: goal.title,
  );

  factory ComposerItem.newLearning(String title) => ComposerItem(
    key: 'new:$title',
    request: CreateAttachmentRequest(
      attachmentType: AttachmentType.learning,
      newLearning: NewLearningRequest(title: title),
    ),
    publishingType: PublishingType.public,
    snapshot: PostSnapshot(title: title),
    label: title,
  );

  factory ComposerItem._saved(
    AttachmentType type,
    String id, {
    required PublishingType publishingType,
    required String label,
    required PostSnapshot snapshot,
    String detail = '',
    int? streak,
    bool automatic = false,
    bool today = false,
  }) => ComposerItem(
    key: '${type.name}:$id',
    request: CreateAttachmentRequest(
      attachmentType: type,
      habitLogId: type == AttachmentType.habitLog ? id : null,
      learningId: type == AttachmentType.learning ? id : null,
      goalId: type == AttachmentType.goal ? id : null,
      taskId: type == AttachmentType.task ? id : null,
    ),
    publishingType: publishingType,
    label: label,
    snapshot: snapshot,
    detail: detail,
    streak: streak,
    automatic: automatic,
    today: today,
  );

  final String key;
  final CreateAttachmentRequest request;
  final PublishingType publishingType;
  final String label;
  final PostSnapshot snapshot;
  final String detail;
  final int? streak;
  final bool automatic;
  final bool today;

  AttachmentType get type => request.attachmentType;

  bool isNarrowerThan(PublishingType audience) =>
      _rank(publishingType) < _rank(audience);

  bool canAttachTo(PublishingType audience) =>
      type != AttachmentType.learning || !isNarrowerThan(audience);
}

const _wireNames = {
  AttachmentType.habitLog: 'HABIT_LOG',
  AttachmentType.learning: 'LEARNING',
  AttachmentType.goal: 'GOAL',
  AttachmentType.task: 'TASK',
};

String _amount(double value, double target, String? unit) {
  final amount = target > 0
      ? '${formatAmount(value)}/${formatAmount(target)}'
      : formatAmount(value);
  return '$amount ${unit ?? ''}'.trim();
}

List<ComposerItem> shareableFirst(
  Iterable<ComposerItem> items,
  PublishingType audience,
) {
  final allowed = items.where((item) => item.canAttachTo(audience)).toList();
  return [
    ...allowed.where((item) => !item.isNarrowerThan(audience)),
    ...allowed.where((item) => item.isNarrowerThan(audience)),
  ];
}

List<ComposerItem> selectedItems(
  Iterable<ComposerItem> items,
  Map<String, bool> choices,
  PublishingType audience,
) => shareableFirst(items, audience)
    .where(
      (item) =>
          choices[item.key] ??
          (item.automatic && !item.isNarrowerThan(audience)),
    )
    .take(maxPostAttachments)
    .toList();

Map<String, bool> choicesForAudience(
  Iterable<ComposerItem> items,
  Map<String, bool> choices,
  PublishingType audience,
) {
  final hidden = {
    for (final item in items)
      if (item.isNarrowerThan(audience)) item.key,
  };
  return {
    for (final MapEntry(:key, :value) in choices.entries)
      if (!value || !hidden.contains(key)) key: value,
  };
}
