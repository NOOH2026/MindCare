import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/features.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../l10n/generated/app_localizations.dart';
import 'auth_form_fields.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  UserRole _role = UserRole.student;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppL10n l10n = AppL10n.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref.read(sessionProvider.notifier).signUp(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            role: _role,
          );
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e, l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.authSignUp)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      validator: (String? v) => AuthValidators.name(v, l10n),
                      decoration: InputDecoration(
                        labelText: l10n.authName,
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (String? v) => AuthValidators.email(v, l10n),
                      decoration: InputDecoration(
                        labelText: l10n.authEmail,
                        prefixIcon: const Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    PasswordField(
                      controller: _password,
                      label: l10n.authPassword,
                      textInputAction: TextInputAction.next,
                      validator: (String? v) =>
                          AuthValidators.password(v, l10n),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    PasswordField(
                      controller: _confirm,
                      label: l10n.authConfirmPassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: _busy ? null : _submit,
                      validator: (String? v) =>
                          AuthValidators.confirm(v, _password.text, l10n),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    if (Features.counselling) ...<Widget>[
                      Text(l10n.authRole, style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.md),
                      SegmentedButton<UserRole>(
                        segments: <ButtonSegment<UserRole>>[
                          ButtonSegment<UserRole>(
                            value: UserRole.student,
                            label: Text(l10n.authRoleStudent),
                            icon: const Icon(Icons.school_outlined),
                          ),
                          ButtonSegment<UserRole>(
                            value: UserRole.counsellor,
                            label: Text(l10n.authRoleCounsellor),
                            icon: const Icon(Icons.psychology_outlined),
                          ),
                        ],
                        selected: <UserRole>{_role},
                        onSelectionChanged: (Set<UserRole> s) =>
                            setState(() => _role = s.first),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],

                    DisclaimerNote(text: l10n.settingsDisclaimerBody),

                    if (_error != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        _error!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ],

                    const SizedBox(height: AppSpacing.xl),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2.2),
                            )
                          : Text(l10n.authSignUp),
                    ),

                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(l10n.authHaveAccount,
                            style: theme.textTheme.bodySmall),
                        TextButton(
                          onPressed: () => context.go(AppRoutes.signIn),
                          child: Text(l10n.authSignIn),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
