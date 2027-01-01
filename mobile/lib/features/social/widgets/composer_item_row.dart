import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:upfler_mobile/core/analytics/replay_mask.dart';
import 'package:upfler_mobile/core/models/publishing_type.dart';
import 'package:upfler_mobile/features/social/models/attachment_type.dart';
import 'package:upfler_mobile/features/social/models/composer_item.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_pressable.dart';
import 'package:upfler_mobile/shared/widgets/ui_streak_badge.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';

FaIconData _icon(AttachmentType type) => switch (type) {
  AttachmentType.habitLog => FontAwesomeIcons.leaf,
  AttachmentType.learning => FontAwesomeIcons.lightbulb,
  AttachmentType.goal => FontAwesomeIcons.bullseye,
  AttachmentType.task => FontAwesomeIcons.squareCheck,
};

class ComposerItemContent extends StatelessWidget {
  const ComposerItemContent({
    super.key,
    required this.item,
    required this.audience,
    this.strong = false,
  });

  final ComposerItem item;
  final PublishingType audience;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Row(
      spacing: UiSpace.s2_5,
      children: [
        FaIcon(_icon(item.type), size: UiIconSize.sm, color: ui.accent),
        Expanded(
          child: Row(
            spacing: UiSpace.s2,
            children: [
              Flexible(
                child: ReplayMask(
                  child: UiText(
                    item.label,
                    weight: strong ? UiWeight.semibold : UiWeight.normal,
                    color: ui.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if ((item.streak ?? 0) > 0)
                UiStreakBadge(streak: item.streak, size: UiStreakBadgeSize.xs),
              if (item.isNarrowerThan(audience))
                FaIcon(
                  FontAwesomeIcons.lock,
                  size: UiIconSize.xs,
                  color: ui.textMuted,
                  semanticLabel: 'Not public',
                ),
            ],
          ),
        ),
        if (item.detail.isNotEmpty)
          UiText(
            item.detail,
            size: UiTextSize.xs,
            color: ui.textMuted,
            tabular: true,
          ),
      ],
    );
  }
}

class ComposerItemRow extends StatelessWidget {
  const ComposerItemRow({
    super.key,
    required this.item,
    required this.audience,
    required this.selected,
    required this.onTap,
  });

  final ComposerItem item;
  final PublishingType audience;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        enabled: onTap != null,
        child: UiPressable(
          onTap: onTap,
          builder: (context, pressed) => Opacity(
            opacity: onTap == null ? 0.5 : 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(
                horizontal: UiSpace.s3_5,
                vertical: UiSpace.s2,
              ),
              decoration: BoxDecoration(
                color: selected || pressed ? ui.surfaceRaised : null,
                borderRadius: UiRadius.brXl,
                border: Border.all(color: selected ? ui.borderBold : ui.border),
              ),
              child: Row(
                spacing: UiSpace.s2_5,
                children: [
                  Expanded(
                    child: ComposerItemContent(
                      item: item,
                      audience: audience,
                      strong: true,
                    ),
                  ),
                  Container(
                    width: UiSpace.s5,
                    height: UiSpace.s5,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? ui.bold : null,
                      border: selected
                          ? null
                          : Border.all(color: ui.borderBold),
                    ),
                    child: FaIcon(
                      selected ? FontAwesomeIcons.check : FontAwesomeIcons.plus,
                      size: UiIconSize.micro,
                      color: selected ? ui.textInverse : ui.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
