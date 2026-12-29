import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import '../theme.dart';
import 'app_icon.dart';
import 'look.dart';

/// A box someone types in, below its [label].
class TextBox extends StatelessWidget {
  const TextBox({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    this.onSubmitted,
    this.help,
    this.mistake,
    this.keyboard = TextInputType.text,
    this.action,
    this.capitals = TextCapitalization.none,
    this.autocorrect = false,
    this.autofillHints = const [],
    this.lines = (1, 1),
    this.isPassword = false,
    this.hidden = false,
    this.button,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback? onSubmitted;

  /// What to know before typing.
  final String? help;

  /// What is wrong with the text. It shows instead of [help].
  final String? mistake;
  final TextInputType keyboard;
  final TextInputAction? action;
  final TextCapitalization capitals;
  final bool autocorrect;
  final List<String> autofillHints;

  /// The lines it has at least and at most.
  final (int, int) lines;

  /// Whether the keyboard must leave the text as it is typed.
  final bool isPassword;

  /// Whether the letters show as dots.
  final bool hidden;

  /// At the end of the box.
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final cupertino = usesCupertino(context);
    return _Labelled(
      label,
      child: cupertino
          ? _WithNote(help: help, mistake: mistake, child: _cupertino(context))
          : _material(context),
    );
  }

  Widget _cupertino(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (least, most) = lines;
    return CupertinoTextField(
      controller: controller,
      enabled: enabled,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: _cupertinoBox(colors, wrong: mistake != null),
      style: fieldText.copyWith(color: enabled ? null : faded(context)),
      strutStyle: fieldLines,
      obscureText: hidden,
      autocorrect: autocorrect,
      enableSuggestions: !isPassword,
      smartDashesType: isPassword ? SmartDashesType.disabled : null,
      smartQuotesType: isPassword ? SmartQuotesType.disabled : null,
      autofillHints: autofillHints,
      keyboardType: keyboard,
      textCapitalization: capitals,
      textInputAction: action,
      minLines: least,
      maxLines: most,
      onChanged: (_) => onChanged(),
      onSubmitted: (_) => onSubmitted?.call(),
      suffix: button,
    );
  }

  Widget _material(BuildContext context) {
    final (least, most) = lines;
    return TextField(
      controller: controller,
      enabled: enabled,
      style: fieldText,
      strutStyle: fieldLines,
      obscureText: hidden,
      autocorrect: autocorrect,
      enableSuggestions: !isPassword,
      smartDashesType: isPassword ? SmartDashesType.disabled : null,
      smartQuotesType: isPassword ? SmartQuotesType.disabled : null,
      autofillHints: autofillHints,
      keyboardType: keyboard,
      textCapitalization: capitals,
      textInputAction: action,
      minLines: least,
      maxLines: most,
      onChanged: (_) => onChanged(),
      onSubmitted: (_) => onSubmitted?.call(),
      decoration: InputDecoration(
        helperText: help,
        errorText: mistake,
        suffixIcon: button,
      ),
    );
  }
}

/// A box that opens a list to choose from, below its [label].
class ChoiceBox extends StatelessWidget {
  const ChoiceBox({
    required this.label,
    required this.chosen,
    required this.onTap,
    this.help,
    this.mistake,
    super.key,
  });

  final String label;

  /// What is chosen now. Empty if nothing is.
  final String chosen;

  /// Null while it can't be changed.
  final VoidCallback? onTap;

  /// As in a [TextBox].
  final String? help;
  final String? mistake;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      enabled: onTap != null,
      child: usesCupertino(context) ? _cupertino(context) : _material(context),
    ),
  );

  Widget _cupertino(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = CupertinoTheme.of(context).textTheme.textStyle
        .merge(fieldText)
        .copyWith(color: onTap == null ? faded(context) : null);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: _Labelled(
        label,
        child: _WithNote(
          help: help,
          mistake: mistake,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: _cupertinoBox(colors, wrong: mistake != null),
            child: Row(
              spacing: 8,
              children: [
                Expanded(child: Text(chosen, style: style)),
                Icon(
                  AppIcon.choices.cupertino,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _material(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: Brand.controlCorners,
    child: _Labelled(
      label,
      child: InputDecorator(
        decoration: InputDecoration(
          helperText: help,
          errorText: mistake,
          enabled: onTap != null,
          suffixIcon: Icon(AppIcon.choices.material),
        ),
        child: Text(chosen),
      ),
    ),
  );
}

/// Something to agree to: a switch on an iPhone, a box to tick on Android.
class Agreement extends StatelessWidget {
  const Agreement({
    required this.label,
    required this.agreed,
    required this.enabled,
    required this.onChanged,
    this.mistake,
    super.key,
  });

  final String label;
  final bool agreed;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  /// What is wrong with the answer.
  final String? mistake;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (usesCupertino(context)) {
      return MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onChanged(!agreed) : null,
          child: _WithNote(
            mistake: mistake,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  CupertinoSwitch(
                    value: agreed,
                    activeTrackColor: colors.primary,
                    onChanged: enabled ? onChanged : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return CheckboxListTile(
      value: agreed,
      enabled: enabled,
      isError: mistake != null,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(label),
      subtitle: switch (mistake) {
        final mistake? => Semantics(
          liveRegion: true,
          child: Text(mistake, style: TextStyle(color: colors.error)),
        ),
        null => null,
      },
      onChanged: (agreed) => onChanged(agreed ?? false),
    );
  }
}

/// A box with its [label] above it. Inside the box, Flutter gives a label one
/// line and cuts off the rest, which happens in large text and long languages.
class _Labelled extends StatelessWidget {
  const _Labelled(this.label, {required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // A screen reader says it as the name of the box instead.
      ExcludeSemantics(
        child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ),
      const SizedBox(height: 6),
      Semantics(container: true, label: label, child: child),
    ],
  );
}

/// What a box of Cupertino's has no place for: what is wrong, or else some help.
class _WithNote extends StatelessWidget {
  const _WithNote({required this.child, this.help, this.mistake});

  final Widget child;
  final String? help;
  final String? mistake;

  @override
  Widget build(BuildContext context) {
    final ThemeData(:colorScheme, :textTheme) = Theme.of(context);
    final note = mistake ?? help;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        child,
        if (note != null)
          // Or a screen reader takes it for part of the name of the box.
          Semantics(
            container: true,
            child: Text(
              note,
              style: textTheme.bodySmall!.copyWith(
                color: mistake == null
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

BoxDecoration _cupertinoBox(ColorScheme colors, {required bool wrong}) =>
    BoxDecoration(
      color: colors.surfaceContainerHighest,
      borderRadius: Brand.controlCorners,
      border: Border.all(color: wrong ? colors.error : colors.outline),
    );
