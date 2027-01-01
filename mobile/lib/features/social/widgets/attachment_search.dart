import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:upfler_mobile/core/models/publishing_type.dart';
import 'package:upfler_mobile/features/social/models/composer_item.dart';
import 'package:upfler_mobile/features/social/providers/composer_sources_provider.dart';
import 'package:upfler_mobile/features/social/widgets/composer_item_row.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_input.dart';
import 'package:upfler_mobile/shared/widgets/ui_pressable.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';

const _maxResults = 20;

class AttachmentSearch extends ConsumerStatefulWidget {
  const AttachmentSearch({
    super.key,
    required this.audience,
    required this.exclude,
    required this.onPick,
  });

  final PublishingType audience;
  final Set<String> exclude;
  final ValueChanged<ComposerItem> onPick;

  @override
  ConsumerState<AttachmentSearch> createState() => _AttachmentSearchState();
}

class _AttachmentSearchState extends ConsumerState<AttachmentSearch> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final text = _query.text.trim();
    final all = [
      for (final provider in [
        composerLogsProvider,
        composerTasksProvider,
        composerLearningsProvider,
        composerGoalsProvider,
      ])
        ...ref.watch(provider).value ?? const <ComposerItem>[],
    ];
    final results = shareableFirst(
      all.where(
        (item) =>
            !widget.exclude.contains(item.key) &&
            item.label.toLowerCase().contains(text.toLowerCase()),
      ),
      widget.audience,
    ).take(_maxResults);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s1,
      children: [
        UiInput(
          controller: _query,
          hint: 'Search, or type something you learned',
          maxLength: 200,
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              for (final item in results)
                _SearchRow(
                  onTap: () => widget.onPick(item),
                  child: ComposerItemContent(
                    item: item,
                    audience: widget.audience,
                  ),
                ),
              if (text.isNotEmpty)
                _SearchRow(
                  onTap: () => widget.onPick(ComposerItem.newLearning(text)),
                  child: Row(
                    spacing: UiSpace.s2_5,
                    children: [
                      FaIcon(
                        FontAwesomeIcons.plus,
                        size: UiIconSize.sm,
                        color: ui.textMuted,
                      ),
                      Expanded(
                        child: UiText(
                          'New learning: $text',
                          color: ui.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: UiPressable(
        onTap: onTap,
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: UiSpace.s3_5),
          decoration: BoxDecoration(
            color: pressed ? context.ui.hover : null,
            borderRadius: UiRadius.brXl,
          ),
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ),
    );
  }
}
