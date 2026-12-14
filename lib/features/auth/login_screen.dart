import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';

/// Email one-time-code sign in (no passwords).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(supabaseProvider).auth;
    try {
      if (!_codeSent) {
        await auth.signInWithOtp(email: _email.text.trim());
        if (!mounted) return;
        setState(() => _codeSent = true);
      } else {
        await auth.verifyOTP(
          email: _email.text.trim(),
          token: _code.text.trim(),
          type: OtpType.email,
        );
        if (!mounted) return;
        context.go('/home');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Object {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  tooltip: 'Back',
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/welcome'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Icon(Icons.mosque, color: Colors.white, size: 44),
            const SizedBox(height: 10),
            Text(AppConfig.appName, style: AppText.display(size: 26)),
            const SizedBox(height: 28),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Form(
                    key: _form,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _codeSent ? 'Enter your code' : 'Welcome back',
                          style: t.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _codeSent
                              ? 'We sent a 6-digit code to ${_email.text.trim()}.'
                              : 'Sign in with your email to follow mosques, '
                                    'RSVP to events and get reminders.',
                          style: t.bodySmall?.copyWith(height: 1.5),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _email,
                          enabled: !_codeSent,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            hintText: 'you@example.com',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: (v) {
                            final s = v?.trim() ?? '';
                            return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(s)
                                ? null
                                : 'Enter a valid email';
                          },
                        ),
                        if (_codeSent) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _code,
                            keyboardType: TextInputType.number,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            maxLength: 8,
                            decoration: const InputDecoration(
                              hintText: '6-digit code',
                              counterText: '',
                              prefixIcon: Icon(Icons.password),
                            ),
                            validator: (v) => (v?.trim().length ?? 0) >= 6
                                ? null
                                : 'Enter the code from your email',
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(color: AppColors.live),
                          ),
                        ],
                        const SizedBox(height: 24),
                        PillButton(
                          label: _codeSent ? 'Verify & continue' : 'Send code',
                          expand: true,
                          loading: _busy,
                          onPressed: _submit,
                        ),
                        if (_codeSent)
                          Center(
                            child: TextButton(
                              onPressed: () => setState(() {
                                _codeSent = false;
                                _code.clear();
                              }),
                              child: const Text('Use a different email'),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton(
                            onPressed: () => context.go('/home'),
                            child: const Text(
                              'Continue as guest',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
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
}
