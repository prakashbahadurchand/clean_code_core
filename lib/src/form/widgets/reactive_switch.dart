import 'package:material_ui/material_ui.dart';

import '../field.dart';

/// A reactive switch that binds to a [Field<bool>].
///
/// Shows validation errors when the field is dirty, like `ReactiveCheckbox`.
/// Auto-infers [title] from [Field.labelText].
class ReactiveSwitch extends StatelessWidget {
  final Field<bool> field;
  final String? title;
  final ValueChanged<bool> onChanged;
  final String? subtitle;

  const ReactiveSwitch({
    super.key,
    required this.field,
    required this.onChanged,
    this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveTitle = title ?? field.labelText ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SwitchListTile(
          title: Text(effectiveTitle),
          subtitle: subtitle != null ? Text(subtitle!) : null,
          value: field.value,
          onChanged: onChanged,
          contentPadding: EdgeInsets.zero,
        ),
        if (field.hasError)
          Text(
            field.error!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}
