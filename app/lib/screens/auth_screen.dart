import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../core/validators.dart';
import '../services/app_state.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';

/// PID1: sign up and log in with email and password (AM-01, AM-03, AM-04).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final state = AppScope.of(context);
    try {
      if (_signUp) {
        await state.signUp(_email.text, _password.text);
      } else {
        await state.logIn(_email.text, _password.text);
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final msg = Validators.email(_email.text);
    if (msg != null) {
      setState(() => _error = 'Type your email above first, then tap "Forgot password?".');
      return;
    }
    try {
      await AppScope.of(context).auth.sendPasswordReset(_email.text);
      if (mounted) showSnack(context, 'If an account exists for ${_email.text.trim()}, a reset link is on its way.');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final demo = AppScope.of(context).auth.isDemoMode;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const LogoMark(),
                    const SizedBox(height: 24),
                    Text(_signUp ? 'Create your account' : 'Welcome back', style: t.headlineMedium),
                    const SizedBox(height: 6),
                    Text('Learn a language from the songs you love.', style: t.bodyLarge?.copyWith(color: LColors.muted)),
                    const SizedBox(height: 24),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Log in')),
                        ButtonSegment(value: true, label: Text('Sign up')),
                      ],
                      selected: {_signUp},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => setState(() {
                        _signUp = s.first;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: Validators.email,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('password'),
                      controller: _password,
                      obscureText: _hide,
                      autofillHints: [_signUp ? AutofillHints.newPassword : AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText: _signUp ? 'At least 8 characters with a letter and a number' : null,
                        suffixIcon: IconButton(
                          tooltip: _hide ? 'Show password' : 'Hide password',
                          icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: _signUp ? Validators.newPassword : Validators.loginPassword,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (!_signUp)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
                      ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      MessageBanner(key: const Key('authError'), text: _error!, tone: Tone.wrong),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      key: const Key('submit'),
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Text(_signUp ? 'Sign up' : 'Log in'),
                    ),
                    if (demo) ...[
                      const SizedBox(height: 18),
                      const MessageBanner(
                        text: 'Demo mode: accounts are kept on this device only. Connect Firebase to store them online.',
                        tone: Tone.info,
                      ),
                    ],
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
