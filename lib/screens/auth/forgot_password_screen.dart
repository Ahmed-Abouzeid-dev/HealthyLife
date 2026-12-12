import 'package:flutter/material.dart';

import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../app/app_palette.dart';
import '../common/app_format.dart';
import '../../services/auth_service.dart';
import '../../services/api/api_action_result.dart';

/// Password reset, in the three steps the backend asks for: the email, the
/// code it sends, then the new password. All three stay on this one screen so
/// the flow never needs a new page.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const int _codeLength = 6;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  int _step = 0;
  bool _busy = false;
  String? _error;
  String? _notice;
  String _email = '';
  String? _token;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final String email = (value ?? '').trim();
    if (email.isEmpty) return tr(context, 'required');
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return tr(context, 'invalidEmail');
    }
    return null;
  }

  String? _validateCode(String? value) {
    final String code = appLatinDigits(value ?? '').trim();
    if (code.isEmpty) return tr(context, 'required');
    if (code.length != _codeLength) return tr(context, 'codeRejected');
    return null;
  }

  String? _validatePassword(String? value) {
    final String password = value ?? '';
    if (password.isEmpty) return tr(context, 'required');
    if (password.length < 8) return tr(context, 'passwordTooShort');
    return null;
  }

  Future<void> _requestCode() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    final String email = _emailController.text.trim();
    final ApiActionResult result = await AuthService.instance
        .requestPasswordReset(email: email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result.ok) {
        _email = email;
        _step = 1;
        _notice = result.message;
      } else {
        _error = result.message ?? tr(context, 'resetNotConnected');
      }
    });
  }

  Future<void> _verifyCode() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ApiActionResult result = await AuthService.instance
        .verifyPasswordResetOtp(
          email: _email,
          otp: appLatinDigits(_codeController.text).trim(),
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result.ok) {
        _token = result.token;
        if (_token == null || _token!.isEmpty) {
          _error = tr(context, 'codeRejected');
        } else {
          _step = 2;
          _notice = result.message;
        }
      } else {
        _error = result.message ?? tr(context, 'codeRejected');
      }
    });
  }

  Future<void> _savePassword() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmController.text) {
      setState(() => _error = tr(context, 'passwordsDoNotMatch'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ApiActionResult result = await AuthService.instance.resetPassword(
      email: _email,
      token: _token ?? '',
      newPassword: _passwordController.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result.ok) {
        _step = 3;
        _notice = result.message ?? tr(context, 'passwordUpdated');
      } else {
        _error = result.message ?? tr(context, 'resetNotConnected');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return AppPageLayout(
      showBrand: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'forgotPassword'),
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 24),
            ),
            const SizedBox(height: 9),
            Text(
              tr(context, 'resetDescription'),
              style: TextStyle(color: AppColors.mutedText, height: 1.45),
            ),
            const SizedBox(height: 27),
            if (_step == 0) ...<Widget>[
              FormInput(
                label: tr(context, 'email'),
                hint: tr(context, 'emailHint'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: _validateEmail,
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: tr(context, 'resetPassword'),
                onPressed: _busy ? null : _requestCode,
              ),
            ] else if (_step == 1) ...<Widget>[
              FormInput(
                label: tr(context, 'verificationCode'),
                hint: tr(context, 'verificationCodeHint'),
                controller: _codeController,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                validator: _validateCode,
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: tr(context, 'verifyCode'),
                onPressed: _busy ? null : _verifyCode,
              ),
            ] else if (_step == 2) ...<Widget>[
              FormInput(
                label: tr(context, 'newPassword'),
                hint: tr(context, 'passwordHint'),
                controller: _passwordController,
                obscureText: true,
                validator: _validatePassword,
              ),
              const SizedBox(height: 14),
              FormInput(
                label: tr(context, 'confirmPassword'),
                hint: tr(context, 'passwordHint'),
                controller: _confirmController,
                obscureText: true,
                validator: _validatePassword,
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: tr(context, 'saveNewPassword'),
                onPressed: _busy ? null : _savePassword,
              ),
            ],
            if (_notice != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(
                _notice!,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(
                _error!,
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                tr(context, 'backToLogin'),
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
