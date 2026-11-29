import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/logo_mark.dart';
import '../../../core/config/google_config.dart';
import '../viewmodels/auth_view_model.dart';

/// Sign-in screen for customers and the owner (same screen, the role decides what they see next).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // After a successful sign-in the router automatically opens the right home screen.
    final result = await context.read<AuthViewModel>().signIn(_email.text, _password.text);
    if (!result.ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message ?? 'Sign-in failed')));
    }
  }

  Future<void> _google() async {
    final result = await context.read<AuthViewModel>().signInWithGoogle();
    if (mounted && !result.ok) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message ?? 'Google sign-in failed')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final loading = context.watch<AuthViewModel>().isLoading;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const LogoMark(size: 56),
                    const SizedBox(width: 10),
                    Text(
                      'Moments Salon',
                      style: text.titleSmall?.copyWith(
                        color: AppColors.deepRose,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Text(
                  'Welcome back',
                  style: text.headlineMedium?.copyWith(
                    color: AppColors.deepRose,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Sign in to book appointments, see your deals and chat with the salon.',
                  style: text.bodyMedium?.copyWith(color: AppColors.muted, height: 1.5),
                ),
                const SizedBox(height: 28),
                AppTextField(
                  label: 'Email',
                  hint: 'you@example.com',
                  icon: Icons.mail_outline,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) =>
                      (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Password',
                  hint: 'Enter your password',
                  icon: Icons.lock_outline,
                  controller: _password,
                  obscureText: true,
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'At least 6 characters' : null,
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Forgot password?',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.rose,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(label: 'Sign in', onPressed: _submit, loading: loading),
                if (googleSignInEnabled) ...[
                  const SizedBox(height: 14),
                  Row(children: [const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('or', style: text.bodySmall?.copyWith(color: AppColors.muted))), const Expanded(child: Divider())]),
                  const SizedBox(height: 14),
                  AppButton(label: 'Continue with Google', icon: Icons.g_mobiledata, kind: AppButtonKind.secondary, onPressed: loading ? null : _google),
                ],
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('New to Moments Salon? ',
                        style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                    GestureDetector(
                      onTap: () => context.push('/register'),
                      child: Text(
                        'Create account',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.rose,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
