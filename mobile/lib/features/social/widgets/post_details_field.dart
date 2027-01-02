import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:upfler_mobile/core/analytics/replay_mask.dart';
import 'package:upfler_mobile/features/social/utils/list_editing.dart';
import 'package:upfler_mobile/features/social/widgets/mention_text_field.dart';
import 'package:upfler_mobile/features/social/widgets/post_markdown_body.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';

const _tools = [
  (FontAwesomeIcons.bold, 'Bold', '**', '**'),
  (FontAwesomeIcons.italic, 'Italic', '*', '*'),
  (FontAwesomeIcons.code, 'Code', '`', '`'),
  (FontAwesomeIcons.quoteRight, 'Quote', '> ', ''),
  (FontAwesomeIcons.listUl, 'List', '- ', ''),
  (FontAwesomeIcons.squareCheck, 'Checklist', '- [ ] ', ''),
];

class PostDetailsField extends StatefulWidget {
  const PostDetailsField({
    super.key,
    required this.controller,
    required this.focusNode,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  State<PostDetailsField> createState() => _PostDetailsFieldState();
}

class _PostDetailsFieldState extends State<PostDetailsField> {
  bool _preview = false;

  void _insert(String prefix, String suffix) {
    final TextEditingValue(:text, :selection) = widget.controller.value;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final selected = text.substring(start, end);
    widget.controller.value = TextEditingValue(
      text: text.replaceRange(start, end, '$prefix$selected$suffix'),
      selection: TextSelection(
        baseOffset: start + prefix.length,
        extentOffset: start + prefix.length + selected.length,
      ),
    );
    widget.focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s1,
      children: [
        if (_preview)
          Container(
            constraints: const BoxConstraints(minHeight: 112, maxHeight: 256),
            padding: const EdgeInsets.all(UiSpace.s3_5),
            decoration: BoxDecoration(
              color: ui.surfaceRaised,
              borderRadius: UiRadius.brXl,
              border: Border.all(color: ui.border),
            ),
            child: SingleChildScrollView(
              child: ReplayMask(
                child: PostMarkdownBody(data: widget.controller.text),
              ),
            ),
          )
        else
          MentionTextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            hint: 'Tell people more',
            maxLength: 10000,
            minLines: 4,
            maxLines: 10,
            inputFormatters: const [ListEditingFormatter()],
          ),
        Row(
          children: [
            if (!_preview)
              for (final (icon, label, prefix, suffix) in _tools)
                Tooltip(
                  message: label,
                  child: UiButton(
                    iconOnly: true,
                    variant: UiButtonVariant.ghost,
                    size: UiButtonSize.xs,
                    semanticLabel: label,
                    leftIcon: FaIcon(icon, size: UiIconSize.sm),
                    onPressed: () => _insert(prefix, suffix),
                  ),
                ),
            const Spacer(),
            ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) => widget.controller.text.trim().isEmpty
                  ? const SizedBox.shrink()
                  : UiButton(
                      label: _preview ? 'Edit' : 'Preview',
                      variant: UiButtonVariant.ghost,
                      size: UiButtonSize.xs,
                      onPressed: () => setState(() => _preview = !_preview),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}
