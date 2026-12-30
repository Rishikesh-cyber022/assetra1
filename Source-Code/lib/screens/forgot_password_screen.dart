import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

/// Dedicated Forgot Password page wired to Firebase Authentication password reset.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.authService,
    this.initialEmail = '',
  });

  final AuthService authService;
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _sending = false;
  String? _errorMessage;
  String? _sentEmail;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _sendReset() async {
    if (_sending) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _sending = true;
      _errorMessage = null;
    });

    final email = _emailController.text.trim();
    try {
      await widget.authService.sendPasswordResetEmail(email);
      if (!mounted) return;
      setState(() => _sentEmail = email);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('forgot-password-screen'),
      appBar: AppBar(
        leading: IconButton(
          key: const Key('forgot-back'),
          tooltip: 'Back to login',
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 4,
        title: const Row(
          children: [
            AssetraLogo(size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Forgot Password',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SmoothEntrance(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AtelierCard(
                      padding: const EdgeInsets.all(22),
                      borderColor: AppColors.goldBorder,
                      shadows: AppShadows.hero,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: _sentEmail != null
                            ? _ResetSentState(
                                key: const Key('forgot-success-card'),
                                email: _sentEmail!,
                                sending: _sending,
                                onResend: _sendReset,
                                onBackToLogin: () =>
                                    Navigator.of(context).pop(),
                              )
                            : Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: AppColors.sageTint,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: AppColors.goldBorder,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.lock_reset_rounded,
                                          color: AppColors.forestDeep,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Reset your password',
                                      style: theme.textTheme.headlineSmall,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Enter the email linked to your Assetra account and we will send you a password reset link.',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      child: _errorMessage == null
                                          ? const SizedBox.shrink()
                                          : Padding(
                                              padding: const EdgeInsets.only(
                                                top: 14,
                                              ),
                                              child: Container(
                                                key: const Key(
                                                  'forgot-error-banner',
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 10,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFFFBECE9),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    AppRadii.input,
                                                  ),
                                                  border: Border.all(
                                                    color: AppColors.roseHeart
                                                        .withValues(alpha: 0.45),
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .error_outline_rounded,
                                                      color:
                                                          AppColors.roseHeart,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        _errorMessage!,
                                                        style: theme
                                                            .textTheme.bodySmall
                                                            ?.copyWith(
                                                          color: AppColors
                                                              .roseHeart,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                    ),
                                    const SizedBox(height: 18),
                                    TextFormField(
                                      key: const Key('forgot-email-input'),
                                      controller: _emailController,
                                      enabled: !_sending,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.done,
                                      onChanged: (_) => _clearError(),
                                      onFieldSubmitted: (_) => _sendReset(),
                                      decoration: const InputDecoration(
                                        labelText: 'Email address',
                                        hintText: 'studio@assetra.app',
                                        prefixIcon:
                                            Icon(Icons.mail_outline_rounded),
                                      ),
                                      validator: (value) {
                                        final text = value?.trim() ?? '';
                                        if (!_emailRegex.hasMatch(text)) {
                                          return 'Enter a valid email address';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 20),
                                    FilledButton.icon(
                                      key: const Key('forgot-submit'),
                                      onPressed: _sending ? null : _sendReset,
                                      icon: _sending
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: AppColors.goldBright,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.send_rounded,
                                              color: AppColors.goldBright,
                                              size: 18,
                                            ),
                                      label: Text(
                                        _sending
                                            ? 'Sending reset link...'
                                            : 'Reset Password',
                                      ),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size.fromHeight(52),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.input,
                                          ),
                                          side: const BorderSide(
                                            color: AppColors.goldBorder,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                    if (_sentEmail == null) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            'Remembered your password?',
                            style: theme.textTheme.bodySmall,
                          ),
                          TextButton(
                            key: const Key('forgot-remembered-login'),
                            onPressed: _sending
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Log In'),
                          ),
                        ],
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

class _ResetSentState extends StatelessWidget {
  const _ResetSentState({
    super.key,
    required this.email,
    required this.sending,
    required this.onResend,
    required this.onBackToLogin,
  });

  final String email;
  final bool sending;
  final VoidCallback onResend;
  final VoidCallback onBackToLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.forestDeep,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.goldBright, width: 1.5),
            ),
            child: const Icon(
              Icons.mark_email_read_rounded,
              color: AppColors.goldBright,
              size: 28,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Check your inbox',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'We sent a password reset link to $email. Follow the link to set a new password.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          key: const Key('forgot-back-to-login'),
          onPressed: onBackToLogin,
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.goldBright,
            size: 18,
          ),
          label: const Text('Back to Login'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
              side: const BorderSide(color: AppColors.goldBorder),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          key: const Key('forgot-resend'),
          onPressed: sending ? null : onResend,
          child: Text(sending ? 'Resending...' : 'Resend reset email'),
        ),
      ],
    );
  }
}
