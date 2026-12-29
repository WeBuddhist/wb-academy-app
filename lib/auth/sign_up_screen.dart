import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/parts/choose.dart';
import '../core/open_page.dart';
import '../core/problem_text.dart';
import '../core/replace_screen.dart';
import '../core/settings/app_settings.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'form_parts.dart';
import 'phone_accounts.dart';
import 'provider_account.dart';
import 'provider_buttons.dart';
import 'provider_sign_in_cubit.dart';
import 'sign_in_screen.dart';
import 'sign_up_cubit.dart';
import 'sign_up_form.dart';
import 'signed_out_page.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen._();

  /// Opens the screen for someone who will sign in with [account], or else with
  /// a password they choose there.
  static Route<void> route({ProviderAccount? account}) =>
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) =>
                  SignUpCubit(context.read(), context.read(), account: account)
                    ..open(),
            ),
            BlocProvider(
              create: (context) =>
                  ProviderSignInCubit(context.read(), context.read()),
            ),
          ],
          child: const SignUpScreen._(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final state = context.watch<SignUpCubit>().state;
    final account = context.read<SignUpCubit>().account;
    return SignedOutPage(
      child: FormCard(
        title: texts.authorizationSignUpCreateAccountBtn,
        message: switch (account) {
          final account? => texts.authorizationErrorAccountNotRegistered(
            account.provider.title,
            context.read<AppSettings>().appName,
          ),
          null => texts.authorizationSignUpSubtitle,
        },
        children: [
          if (account == null &&
              context.read<PhoneAccounts>().providers.isNotEmpty) ...[
            ProviderButtons(enabled: !state.busy || state.fields == null),
            const OrDivider(),
          ],
          if (state.fields case final fields?)
            _Form(fields: fields)
          else if (state.problem case final problem?) ...[
            ProblemText(problem.explain(texts)),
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
  late final _account = context.read<SignUpCubit>().account;
  late final _answers = {
    for (final field in widget.fields)
      field.name: TextEditingController(
        text:
            switch (field.name) {
              'name' => _account?.name,
              'email' => _account?.email,
              _ => null,
            } ??
            field.initial,
      ),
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

  Future<void> _create() async {
    final signUp = context.read<SignUpCubit>();
    await signUp.create({
      for (final MapEntry(:key, :value) in _answers.entries) key: value.text,
    });
    if (mounted) _show(signUp.state);
  }

  void _signIn({bool accountReady = false}) => replaceScreen(
    context,
    SignInScreen.route(
      reason: accountReady ? SignInReason.accountReady : null,
      username: accountReady ? _answers['email']?.text.trim() ?? '' : '',
    ),
  );

  /// Leads the visitor to what came of it: sign in, or the first mistake.
  void _show(SignUpState state) {
    if (state.accountReady) return _signIn(accountReady: true);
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
    return BlocBuilder<SignUpCubit, SignUpState>(
      builder: (context, state) {
        final enabled =
            !state.busy && !context.watch<ProviderSignInCubit>().state.busy;
        Widget question(SignUpField field) => Padding(
          key: _places[field.name],
          padding: const EdgeInsets.only(bottom: 18),
          child: _Question(
            field: field,
            answer: _answers[field.name]!,
            enabled: enabled,
            onChange: () => context.read<SignUpCubit>().correct(field.name),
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
              ProblemText(problem.explain(texts)),
            if (_account case final account? when state.providerAccountRefused)
              ProblemText(
                texts.authorizationSignUpAccountRefused(account.provider.title),
              ),
            const SizedBox(height: 12),
            SendButton(
              label: texts.authorizationSignUpCreateAccountBtn,
              busy: state.busy,
              onPressed: enabled ? _create : null,
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: enabled ? _signIn : null,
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
    required this.onChange,
    required this.mistake,
  });

  final SignUpField field;
  final TextEditingController answer;
  final bool enabled;
  final VoidCallback onChange;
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
      widget.onChange();
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final answer = widget.answer;
    final decoration = InputDecoration(
      helperText: field.help.isEmpty ? null : field.help,
      errorText: widget.mistake,
      enabled: widget.enabled,
    );
    switch (field.kind) {
      case SignUpFieldKind.text || SignUpFieldKind.email:
        return Labelled(
          field.label,
          child: TextField(
            controller: answer,
            enabled: widget.enabled,
            style: fieldText,
            strutStyle: fieldLines,
            autocorrect: false,
            autofillHints: [?_autofillHints[field.name]],
            keyboardType: field.kind == SignUpFieldKind.email
                ? TextInputType.emailAddress
                : TextInputType.text,
            textCapitalization: field.name == 'name'
                ? TextCapitalization.words
                : TextCapitalization.none,
            textInputAction: TextInputAction.next,
            onChanged: (_) => widget.onChange(),
            decoration: decoration,
          ),
        );
      case SignUpFieldKind.password:
        return Labelled(
          field.label,
          child: PasswordField(
            controller: answer,
            enabled: widget.enabled,
            isNew: true,
            onChanged: widget.onChange,
            decoration: decoration,
          ),
        );
      case SignUpFieldKind.longText:
        return Labelled(
          field.label,
          child: TextField(
            controller: answer,
            enabled: widget.enabled,
            style: fieldText,
            strutStyle: fieldLines,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 6,
            onChanged: (_) => widget.onChange(),
            decoration: decoration,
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
              child: Labelled(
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
          onChanged: (checked) {
            setState(() => answer.text = checked ?? false ? 'true' : '');
            widget.onChange();
          },
        );
    }
  }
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
