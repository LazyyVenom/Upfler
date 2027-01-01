import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:upfler_mobile/core/analytics/analytics.dart';
import 'package:upfler_mobile/core/analytics/analytics_events.dart';
import 'package:upfler_mobile/core/api/api_error.dart';
import 'package:upfler_mobile/core/models/publishing_type.dart';
import 'package:upfler_mobile/features/social/models/composer_item.dart';
import 'package:upfler_mobile/features/social/models/create_post_request.dart';
import 'package:upfler_mobile/features/social/models/post_text.dart';
import 'package:upfler_mobile/features/social/providers/composer_sources_provider.dart';
import 'package:upfler_mobile/features/social/providers/social_feed_provider.dart';
import 'package:upfler_mobile/features/social/widgets/attachment_search.dart';
import 'package:upfler_mobile/features/social/widgets/composer_item_row.dart';
import 'package:upfler_mobile/features/social/widgets/post_details_field.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';
import 'package:upfler_mobile/shared/widgets/ui_input.dart';
import 'package:upfler_mobile/shared/widgets/ui_segmented_toggle.dart';
import 'package:upfler_mobile/shared/widgets/ui_sheet.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';

Future<bool?> showCreatePostSheet(BuildContext context) {
  return showUiSheet<bool>(
    context,
    title: 'New post',
    scrolls: false,
    builder: (_) => const CreatePostForm(),
  );
}

class CreatePostForm extends ConsumerStatefulWidget {
  const CreatePostForm({super.key});

  @override
  ConsumerState<CreatePostForm> createState() => _CreatePostFormState();
}

class _CreatePostFormState extends ConsumerState<CreatePostForm> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  final _contentFocus = FocusNode();
  PublishingType _audience = PublishingType.public;
  Map<String, bool> _choices = {};
  final List<ComposerItem> _added = [];
  bool _detailsOpen = false;
  bool _searching = false;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    ref
        .read(composerSuggestionsProvider.future)
        .then((items) => items.length, onError: (_) => 0)
        .then((count) {
          if (!mounted) return;
          ref.track(AnalyticsEvents.postComposerOpened, {
            AnalyticsProps.suggestedCount: count,
          });
        });
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _pick(ComposerItem item, Set<String> known) {
    setState(() {
      if (!known.contains(item.key)) _added.add(item);
      _choices = {..._choices, item.key: true};
      _searching = false;
    });
  }

  void _toggleDetails() {
    setState(() => _detailsOpen = !_detailsOpen);
    if (_detailsOpen) _contentFocus.requestFocus();
  }

  Future<void> _submit(List<ComposerItem> selected) async {
    if (_submitting) return;
    final title = _title.text.trim();
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      await ref
          .read(socialFeedProvider.notifier)
          .addPost(
            CreatePostRequest(
              title: title.isEmpty ? null : title,
              content: _content.text.trim(),
              publishingType: _audience,
              attachments: [for (final item in selected) item.request],
            ),
            todayCount: selected.where((item) => item.today).length,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted || isCancelled(error)) return;
      setState(() {
        _submitting = false;
        _submitError = apiErrorMessage(error, 'Could not post. Try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      ...ref.watch(composerSuggestionsProvider).value ?? const <ComposerItem>[],
      ..._added,
    ];
    final known = {for (final item in items) item.key};
    final shown = shareableFirst(items, _audience);
    final selected = selectedItems(items, _choices, _audience);
    final selectedKeys = {for (final item in selected) item.key};
    final full = selected.length >= maxPostAttachments;
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s4,
      children: [
        UiInput(
          controller: _title,
          hint: 'What did you do today?',
          maxLength: 200,
          autofocus: true,
        ),
        if (_detailsOpen)
          PostDetailsField(controller: _content, focusNode: _contentFocus),
        if (shown.isNotEmpty)
          Column(
            spacing: UiSpace.s2,
            children: [
              for (final item in shown)
                ComposerItemRow(
                  key: ValueKey(item.key),
                  item: item,
                  audience: _audience,
                  selected: selectedKeys.contains(item.key),
                  onTap: full && !selectedKeys.contains(item.key)
                      ? null
                      : () => setState(
                          () => _choices = {
                            ..._choices,
                            item.key: !selectedKeys.contains(item.key),
                          },
                        ),
                ),
            ],
          ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s3,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: _searching
                ? AttachmentSearch(
                    audience: _audience,
                    exclude: known,
                    onPick: (item) => _pick(item, known),
                  )
                : fields,
          ),
        ),
        Wrap(
          spacing: UiSpace.s2,
          children: [
            UiButton(
              label: _searching
                  ? 'Back'
                  : shown.isEmpty
                  ? 'Add progress'
                  : 'Add more',
              variant: UiButtonVariant.ghost,
              size: UiButtonSize.sm,
              leftIcon: FaIcon(
                _searching
                    ? FontAwesomeIcons.chevronLeft
                    : FontAwesomeIcons.plus,
                size: UiIconSize.sm,
              ),
              onPressed: full && !_searching
                  ? null
                  : () => setState(() => _searching = !_searching),
            ),
            if (!_searching)
              UiButton(
                label: _detailsOpen
                    ? 'Hide details'
                    : _content.text.trim().isEmpty
                    ? 'Add details'
                    : 'Edit details',
                variant: UiButtonVariant.ghost,
                size: UiButtonSize.sm,
                leftIcon: FaIcon(
                  _detailsOpen
                      ? FontAwesomeIcons.chevronUp
                      : FontAwesomeIcons.chevronDown,
                  size: UiIconSize.sm,
                ),
                onPressed: _toggleDetails,
              ),
          ],
        ),
        if (_submitError case final error?)
          UiText(error, size: UiTextSize.xs, color: context.ui.danger),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: UiSpace.s2,
          children: [
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: 'Audience',
              child: UiSegmentedToggle<PublishingType>(
                size: UiSegmentedSize.sm,
                expand: false,
                activeValue: _audience,
                onChanged: (audience) => setState(() {
                  _choices = choicesForAudience(items, _choices, audience);
                  _audience = audience;
                }),
                options: const [
                  UiSegmentedOption(
                    value: PublishingType.public,
                    label: 'Public',
                    icon: FaIcon(
                      FontAwesomeIcons.earthAmericas,
                      size: UiIconSize.xs,
                    ),
                  ),
                  UiSegmentedOption(
                    value: PublishingType.friends,
                    label: 'Friends',
                    icon: FaIcon(
                      FontAwesomeIcons.userGroup,
                      size: UiIconSize.xs,
                    ),
                  ),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: Listenable.merge([_title, _content]),
              builder: (context, _) => UiButton(
                label: 'Post',
                size: UiButtonSize.sm,
                loading: _submitting,
                onPressed:
                    !_submitting &&
                        canPublishPost(
                          title: _title.text,
                          content: _content.text,
                          attachmentCount: selected.length,
                        )
                    ? () => _submit(selected)
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
