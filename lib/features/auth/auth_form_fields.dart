import 'package:flutter/material.dart';

import '../../domain/repositories/repositories.dart';
import '../../l10n/generated/app_localizations.dart';

class AuthValidators {
  const AuthValidators._();

  static final RegExp _email = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  static const int minPasswordLength = 8;

  static String? email(String? value, AppL10n l10n) {
    final String v = (value ?? '').trim();
    if (!_email.hasMatch(v)) return l10n.authErrorEmail;
    return null;
  }

  static String? password(String? value, AppL10n l10n) {
    if ((value ?? '').length < minPasswordLength) {
      return l10n.authErrorPasswordShort;
    }
    return null;
  }

  static String? name(String? value, AppL10n l10n) {
    if ((value ?? '').trim().isEmpty) return l10n.authErrorNameEmpty;
    return null;
  }

  static String? confirm(String? value, String password, AppL10n l10n) {
    if (value != password) return l10n.authErrorPasswordMatch;
    return null;
  }
}

String authErrorMessage(Object error, AppL10n l10n) {
  if (error is AppException) {
    return switch (error.code) {
      'invalid_credentials' => l10n.authErrorInvalidCredentials,
      'email_taken' => l10n.authErrorEmailTaken,
      'account_disabled' => l10n.adminDisabled,
      _ => l10n.commonSomethingWrong,
    };
  }
  return l10n.commonSomethingWrong;
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscured,
      validator: widget.validator,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      autofillHints: const <String>[AutofillHints.password],
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(
            _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _obscured = !_obscured),
          tooltip: _obscured ? 'Show password' : 'Hide password',
        ),
      ),
    );
  }
}
