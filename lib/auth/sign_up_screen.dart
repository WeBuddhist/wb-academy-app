import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/choose.dart';
import '../core/open_page.dart';
import '../core/settings/app_settings.dart';
import '../l10n/texts.dart';
import 'account_problem_text.dart';
import 'form_parts.dart';
import 'sign_in_screen.dart';
import 'sign_up_cubit.dart';
import 'sign_up_form.dart';
import 'signed_out_page.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen._();

  static Route<void> route() => MaterialPageRoute<void>(
    builder: (_) => BlocProvider(
      create: (context) => SignUpCubit(context.read(), context.read())..open(),
      child: const SignUpScreen._(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final state = context.watch<SignUpCubit>().state;
    return SignedOutPage(
      child: FormCard(
        title: texts.authorizationSignUpCreateAccountBtn,
        message: texts.authorizationSignUpSubtitle,
        children: [
          if (state.fields case final fields?)
            _Form(fields: fields)
          else if (state.problem case final problem?) ...[
            AccountProblemText(
              problem,
              tooManyTries: texts.authorizationSignUpTooManyTries,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: context.read<SignUpCubit>().open,
              child: Text(texts.coreViewSnackbarTryAgainBtn),
            ),
          ] else
            Center(
              child: CircularProgressIndicator(
                semanticsLabel: texts.coreAccessibilityPleaseWait,
              ),
            ),
        ],
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.fields});

  final List<SignUpField> fields;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _answers = {
    for (final field in widget.fields)
      field.name: TextEditingController(text: field.initial),
  };
  late final _places = {
    for (final field in widget.fields) field.name: GlobalKey(),
  };
  late final _required = widget.fields.where((field) => field.isRequired);
  late final _optional = widget.fields.where((field) => !field.isRequired);
  bool _showsOptional = false;

  @override
  void dispose() {
    for (final answer in _answers.values) {
      answer.dispose();
    }
    super.dispose();
  }

  void _create() => context.read<SignUpCubit>().create({
    for (final MapEntry(:key, :value) in _answers.entries) key: value.text,
  });

  void _signIn({bool accountReady = false}) =>
      Navigator.of(context).pushReplacement(
        SignInScreen.route(
          reason: accountReady ? SignInReason.accountReady : null,
          username: accountReady ? _answers['email']?.text.trim() ?? '' : '',
        ),
      );

  void _onChange(BuildContext context, SignUpState state) {
    if (state.accountReady) {
      _signIn(accountReady: true);
      return;
    }
    bool isWrong(SignUpField field) => state.mistakes.containsKey(field.name);
    if (_optional.any(isWrong)) setState(() => _showsOptional = true);
    final first = [..._required, ..._optional].where(isWrong).firstOrNull;
    if (first == null) return;
    final explanation = _explain(
      state.mistakes[first.name]!,
      Texts.of(context),
    );
    announce(context, '${first.label}. $explanation');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place = _places[first.name]?.currentContext;
      if (place == null) return;
      Scrollable.ensureVisible(
        place,
        alignment: 0.1,
        duration: const Duration(milliseconds: 300),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return BlocConsumer<SignUpCubit, SignUpState>(
      listener: _onChange,
      builder: (context, state) {
        Widget question(SignUpField field) => Padding(
          key: _places[field.name],
          padding: const EdgeInsets.only(bottom: 18),
          child: _Question(
            field: field,
            answer: _answers[field.name]!,
            enabled: !state.busy,
            mistake: switch (state.mistakes[field.name]) {
              final mistake? => _explain(mistake, texts),
              null => null,
            },
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in _required) question(field),
            if (_optional.isNotEmpty) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _showsOptional = !_showsOptional),
                  icon: Icon(
                    _showsOptional ? Icons.expand_less : Icons.expand_more,
                  ),
                  label: Text(
                    _showsOptional
                        ? texts.authorizationSignUpHideFields
                        : texts.authorizationSignUpShowFields,
                  ),
                ),
              ),
              if (_showsOptional) ...[
                const SizedBox(height: 12),
                for (final field in _optional) question(field),
              ],
            ],
            for (final MapEntry(key: name, value: mistake)
                in state.mistakes.entries)
              if (!_answers.containsKey(name))
                ProblemText(_explain(mistake, texts)),
            if (state.problem case final problem?)
              AccountProblemText(
                problem,
                tooManyTries: texts.authorizationSignUpTooManyTries,
              ),
            const SizedBox(height: 12),
            SendButton(
              label: texts.authorizationSignUpCreateAccountBtn,
              busy: state.busy,
              onPressed: _create,
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: state.busy ? null : _signIn,
                  child: Text(texts.coreSignInLogInBtn),
                ),
                TextButton(
                  onPressed: () => openPage(
                    context,
                    context.read<AppSettings>().privacyPage,
                  ),
                  child: Text(texts.profilePrivacy),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// A field of the form, of the kind the server asks for.
class _Question extends StatefulWidget {
  const _Question({
    required this.field,
    required this.answer,
    required this.enabled,
    required this.mistake,
  });

  final SignUpField field;
  final TextEditingController answer;
  final bool enabled;
  final String? mistake;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  Future<void> _choose() async {
    final field = widget.field;
    final chosen = await choose(
      context,
      title: field.label,
      options: field.options.map((value, name) => MapEntry(value, Text(name))),
      current: widget.answer.text,
    );
    if (chosen != null && mounted) {
      setState(() => widget.answer.text = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final answer = widget.answer;
    // These questions can be long, and a label inside the box is cut off.
    final asksAbove =
        field.kind == SignUpFieldKind.longText ||
        field.kind == SignUpFieldKind.choice;
    final decoration = InputDecoration(
      labelText: asksAbove ? null : field.label,
      helperText: field.help.isEmpty ? null : field.help,
      errorText: widget.mistake,
      enabled: widget.enabled,
    );
    switch (field.kind) {
      case SignUpFieldKind.text || SignUpFieldKind.email:
        return TextField(
          controller: answer,
          enabled: widget.enabled,
          autocorrect: false,
          autofillHints: [?_autofillHints[field.name]],
          keyboardType: field.kind == SignUpFieldKind.email
              ? TextInputType.emailAddress
              : TextInputType.text,
          textCapitalization: field.name == 'name'
              ? TextCapitalization.words
              : TextCapitalization.none,
          textInputAction: TextInputAction.next,
          decoration: decoration,
        );
      case SignUpFieldKind.password:
        return PasswordField(
          controller: answer,
          enabled: widget.enabled,
          autofillHint: AutofillHints.newPassword,
          decoration: decoration,
        );
      case SignUpFieldKind.longText:
        return MergeSemantics(
          child: _Asked(
            field.label,
            child: TextField(
              controller: answer,
              enabled: widget.enabled,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 6,
              decoration: decoration,
            ),
          ),
        );
      case SignUpFieldKind.choice:
        final name = answer.text.isEmpty ? null : field.options[answer.text];
        return MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: widget.enabled ? _choose : null,
              borderRadius: const BorderRadius.all(Radius.circular(10)),
              child: _Asked(
                field.label,
                child: InputDecorator(
                  decoration: decoration.copyWith(
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                  ),
                  child: Text(name ?? ''),
                ),
              ),
            ),
          ),
        );
      case SignUpFieldKind.statement:
        return Text(field.label);
      case SignUpFieldKind.checkbox:
        final mistake = widget.mistake;
        return CheckboxListTile(
          value: answer.text == 'true',
          enabled: widget.enabled,
          isError: mistake != null,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(field.label),
          subtitle: mistake == null
              ? null
              : Text(
                  mistake,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
          onChanged: (checked) =>
              setState(() => answer.text = checked ?? false ? 'true' : ''),
        );
    }
  }
}

/// A question with the place for its answer below it.
class _Asked extends StatelessWidget {
  const _Asked(this.question, {required this.child});

  final String question;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(question, style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 6),
      child,
    ],
  );
}

/// What the phone may fill in by itself, by the server's name for the field.
const _autofillHints = {
  'name': AutofillHints.name,
  'username': AutofillHints.newUsername,
  'email': AutofillHints.email,
};

String _explain(SignUpMistake mistake, Texts texts) => switch (mistake) {
  Missing() => texts.authorizationSignUpMissing,
  TooShort(:final least) => texts.authorizationSignUpTooShort(least),
  TooLong(:final most) => texts.authorizationSignUpTooLong(most),
  NotAnEmail() => texts.authorizationErrorInvalidEmailAddress,
  Refused(:final explanation) => explanation,
};
