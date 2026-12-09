import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'shell.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidden = true;
  bool _signUp = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _enter() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const Shell()),
      (route) => false,
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final email = _email.text.trim();
      if (_signUp) {
        await AuthService.signUp(_name.text.trim(), email, _password.text);
      } else {
        await AuthService.signIn(email, _password.text);
      }
      if (mounted) _enter();
    } catch (e) {
      if (mounted) showMessage(context, AuthService.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      await AuthService.signInWithGoogle();
      if (mounted) _enter();
    } catch (e) {
      if (mounted) showMessage(context, AuthService.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      showMessage(context, 'Enter your email first.');
      return;
    }
    try {
      await AuthService.resetPassword(email);
      if (mounted) showMessage(context, 'Password reset email sent.');
    } catch (e) {
      if (mounted) showMessage(context, AuthService.message(e));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back, color: C.ink),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(_signUp ? 'Create account' : 'Sign In',
                              style: serif(28)),
                        ),
                        const SizedBox(height: 40),
                        if (_signUp) ...[
                          Labeled(
                            'Full name',
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              style: sans(15),
                              decoration: fieldDecoration(
                                hint: 'Alex Morgan',
                                suffix: const Icon(Icons.person_outline,
                                    color: C.muted, size: 20),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Enter your name'
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        Labeled(
                          'Email address',
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            style: sans(15),
                            decoration: fieldDecoration(
                              hint: 'you@email.com',
                              suffix: const Icon(Icons.mail_outline,
                                  color: C.muted, size: 20),
                            ),
                            validator: (v) => (v == null || !v.contains('@'))
                                ? 'Enter a valid email'
                                : null,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Labeled(
                          'Password',
                          TextFormField(
                            controller: _password,
                            obscureText: _hidden,
                            style: sans(15),
                            decoration: fieldDecoration(
                              hint: 'Password',
                              suffix: IconButton(
                                onPressed: () =>
                                    setState(() => _hidden = !_hidden),
                                icon: Icon(
                                  _hidden
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: C.muted,
                                  size: 20,
                                ),
                              ),
                            ),
                            validator: (v) => (v == null || v.length < 6)
                                ? 'Use at least 6 characters'
                                : null,
                          ),
                        ),
                        if (_signUp) ...[
                          const SizedBox(height: 20),
                          Labeled(
                            'Confirm password',
                            TextFormField(
                              controller: _confirm,
                              obscureText: _hidden,
                              style: sans(15),
                              decoration: fieldDecoration(
                                hint: 'Repeat the password',
                                suffix: const Icon(Icons.lock_outline,
                                    color: C.muted, size: 20),
                              ),
                              validator: (v) => v != _password.text
                                  ? 'Passwords do not match'
                                  : null,
                            ),
                          ),
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgotPassword,
                            child: Text('Forgot password?',
                                style: sans(12.5,
                                    weight: FontWeight.w600, color: C.primary)),
                          ),
                        ),
                        const SizedBox(height: 14),
                        PrimaryButton(
                          label: _busy
                              ? 'Please wait…'
                              : _signUp
                                  ? 'Create account'
                                  : 'Sign in',
                          onPressed: _busy ? null : _submit,
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: C.border)),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child:
                                  Text('or', style: sans(13, color: C.muted)),
                            ),
                            const Expanded(child: Divider(color: C.border)),
                          ],
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 54,
                          child: OutlinedButton(
                            onPressed: _busy ? null : _google,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: C.ink,
                              side: const BorderSide(color: C.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('G',
                                    style: sans(22,
                                        weight: FontWeight.w700,
                                        color: const Color(0xFF4285F4))),
                                const SizedBox(width: 12),
                                Text('Continue with Google',
                                    style: sans(15, weight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 20, top: 8),
                child: GestureDetector(
                  onTap: () => setState(() {
                    _signUp = !_signUp;
                    _confirm.clear();
                  }),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text.rich(
                      TextSpan(
                        style: sans(13, color: C.muted),
                        children: [
                          TextSpan(
                              text: _signUp
                                  ? 'Have an account? '
                                  : 'New to ReFind? '),
                          TextSpan(
                            text: _signUp ? 'Sign in' : 'Create an account',
                            style: sans(13,
                                weight: FontWeight.w600, color: C.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
