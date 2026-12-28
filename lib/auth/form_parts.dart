import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../l10n/texts.dart';

/// The white card the website puts its forms in, with the logo at the top.
class FormCard extends StatelessWidget {
  const FormCard({
    required this.title,
    required this.message,
    required this.children,
    this.isNews = false,
    super.key,
  });

  final String title;
  final String message;
  final List<Widget> children;

  /// Whether the card replaced another one, so a screen reader should say so.
  final bool isNews;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const corners = BorderRadius.all(Radius.circular(20));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A5A280A),
            offset: Offset(0, 8),
            blurRadius: 48,
          ),
        ],
      ),
      // Shows the ripples of what is pressed on the card.
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: corners,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 72,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 24),
                Semantics(
                  header: true,
                  child: isNews
                      ? AnnouncedText(
                          title,
                          style: theme.textTheme.headlineMedium,
                        )
                      : Text(title, style: theme.textTheme.headlineMedium),
                ),
                const SizedBox(height: 4),
                Text(message, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 24),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A field with its [label] above it. Inside the field, Flutter gives a label one
/// line and cuts off the rest, which happens in large text and long languages.
class Labelled extends StatelessWidget {
  const Labelled(this.label, {required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // A screen reader says it as the name of the field instead.
      ExcludeSemantics(
        child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ),
      const SizedBox(height: 6),
      Semantics(container: true, label: label, child: child),
    ],
  );
}

/// A field whose letters stay hidden until someone asks to see them.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.enabled,
    required this.decoration,
    this.isNew = false,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;
  final InputDecoration decoration;

  /// Whether someone chooses a password here, instead of giving the one they
  /// have.
  final bool isNew;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return TextField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: !_visible,
      // While it can be seen, the keyboard would otherwise correct it.
      autocorrect: false,
      enableSuggestions: false,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      autofillHints: [
        // For a new password beside a username, an iPhone offers a strong one.
        // It then clears the field before each letter someone types instead.
        widget.isNew && Theme.of(context).platform != TargetPlatform.iOS
            ? AutofillHints.newPassword
            : AutofillHints.password,
      ],
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: widget.decoration.copyWith(
        suffixIcon: IconButton(
          tooltip: _visible
              ? texts.authorizationSignInHidePassword
              : texts.coreAccessibilityShowPassword,
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
    );
  }
}

/// Says why sending a form didn't work.
class ProblemText extends StatelessWidget {
  const ProblemText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: AnnouncedText(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

/// Sends a form. While the app is [busy] it can't be pressed again, nor without
/// [onPressed].
class SendButton extends StatelessWidget {
  const SendButton({
    required this.label,
    required this.busy,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    child: busy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: Texts.of(context).coreAccessibilityPleaseWait,
            ),
          )
        : Text(label),
  );
}
