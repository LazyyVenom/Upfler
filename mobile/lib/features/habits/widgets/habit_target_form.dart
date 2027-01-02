import 'package:flutter/material.dart';
import 'package:upfler_mobile/core/models/publishing_type.dart';
import 'package:upfler_mobile/features/habits/models/habit_enums.dart';
import 'package:upfler_mobile/features/habits/utils/habit_format.dart';
import 'package:upfler_mobile/features/habits/widgets/habit_field_label.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';
import 'package:upfler_mobile/shared/widgets/ui_dropdown.dart';
import 'package:upfler_mobile/shared/widgets/ui_input.dart';
import 'package:upfler_mobile/shared/widgets/ui_visibility_toggle.dart';

class HabitTargetValues {
  const HabitTargetValues({
    required this.targetValue,
    required this.targetType,
    required this.publishingType,
  });

  final double targetValue;
  final TargetType targetType;
  final PublishingType publishingType;
}

class HabitTargetForm extends StatefulWidget {
  const HabitTargetForm({
    super.key,
    this.initial,
    required this.unitSuffix,
    required this.submitLabel,
    required this.onSubmit,
  });

  final HabitTargetValues? initial;
  final String unitSuffix;
  final String submitLabel;
  final ValueChanged<HabitTargetValues> onSubmit;

  @override
  State<HabitTargetForm> createState() => _HabitTargetFormState();
}

class _HabitTargetFormState extends State<HabitTargetForm> {
  late final TextEditingController _target = TextEditingController(
    text: widget.initial == null
        ? ''
        : plainAmount(widget.initial!.targetValue),
  );
  late TargetType _targetType = widget.initial?.targetType ?? TargetType.daily;
  late PublishingType _publishingType =
      widget.initial?.publishingType ?? PublishingType.public;

  @override
  void initState() {
    super.initState();
    _target.addListener(_onTargetChanged);
  }

  @override
  void dispose() {
    _target
      ..removeListener(_onTargetChanged)
      ..dispose();
    super.dispose();
  }

  void _onTargetChanged() => setState(() {});

  double? get _parsed => double.tryParse(_target.text.trim());

  bool get _canSubmit => (_parsed ?? 0) > 0;

  void _submit() {
    final value = _parsed;
    if (value == null || !(value > 0)) return;
    widget.onSubmit(
      HabitTargetValues(
        targetValue: value,
        targetType: _targetType,
        publishingType: _publishingType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s4,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: UiSpace.s3,
          children: [
            Expanded(
              child: UiInput(
                controller: _target,
                autofocus: true,
                label: 'Target${widget.unitSuffix}',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
            Expanded(
              child: HabitFieldLabel(
                label: 'Repeats',
                child: UiDropdown<TargetType>(
                  options: const [
                    UiDropdownOption(value: TargetType.daily, label: 'Daily'),
                    UiDropdownOption(value: TargetType.weekly, label: 'Weekly'),
                    UiDropdownOption(
                      value: TargetType.monthly,
                      label: 'Monthly',
                    ),
                  ],
                  value: _targetType,
                  onChanged: (value) => setState(() => _targetType = value),
                ),
              ),
            ),
          ],
        ),
        HabitFieldLabel(
          label: 'Visibility',
          child: UiVisibilityToggle(
            value: _publishingType,
            onChanged: (value) => setState(() => _publishingType = value),
          ),
        ),
        UiButton(
          label: widget.submitLabel,
          fullWidth: true,
          onPressed: _canSubmit ? _submit : null,
        ),
      ],
    );
  }
}
