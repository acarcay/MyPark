import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/language_toggle_pill.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/auth_repository.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authControllerProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  Future<void> _openForgotPasswordDialog() async {
    final s = ref.read(stringsProvider);
    final emailCtrl = TextEditingController(text: _emailController.text.trim());
    final codeCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    int step = 1;
    bool busy = false;
    String? dialogError;

    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              title: Text(
                s.resetPasswordTitle,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (step == 1) ...[
                    Text(
                      s.resetStep1Hint,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: s.emailLabel,
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: codeCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: InputDecoration(
                        labelText: s.resetCodeLabel,
                        prefixIcon: const Icon(Icons.pin_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: newPassCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: s.newPasswordLabel,
                        prefixIcon: const Icon(Icons.lock_reset_rounded),
                      ),
                    ),
                  ],
                  if (dialogError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      dialogError!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(ctx).pop(false),
                  child: Text(
                    s.cancel,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(120, 42),
                  ),
                  onPressed: busy
                      ? null
                      : () async {
                          final email = emailCtrl.text.trim();
                          if (!email.contains('@')) {
                            setDialogState(
                              () => dialogError = 'Enter a valid email address',
                            );
                            return;
                          }
                          setDialogState(() {
                            busy = true;
                            dialogError = null;
                          });
                          try {
                            final repo = ref.read(authRepositoryProvider);
                            if (step == 1) {
                              final devCode = await repo.requestPasswordReset(
                                email: email,
                              );
                              if (devCode != null) {
                                codeCtrl.text = devCode;
                              }
                              setDialogState(() {
                                step = 2;
                                busy = false;
                              });
                            } else {
                              await repo.resetPassword(
                                email: email,
                                code: codeCtrl.text.trim(),
                                newPassword: newPassCtrl.text,
                              );
                              if (ctx.mounted) {
                                Navigator.of(ctx).pop(true);
                              }
                            }
                          } catch (e) {
                            setDialogState(() {
                              busy = false;
                              dialogError = extractApiErrorMessage(e);
                            });
                          }
                        },
                  child: Text(
                    busy
                        ? s.saving
                        : (step == 1 ? s.sendResetCode : s.updatePasswordBtn),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    emailCtrl.dispose();
    codeCtrl.dispose();
    newPassCtrl.dispose();

    if (done == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(s.passwordUpdatedMsg),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final s = ref.watch(stringsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Stack(
        children: [
          // Subtle Streetball Court Lines & Ambient Neon Glow Backdrop
          Positioned.fill(
            child: CustomPaint(
              painter: _StreetCourtBackdropPainter(),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.75),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(
                                'assets/icon/app_icon.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.sports_basketball,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MYPARKZONE',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.displayMedium,
                                ),
                                Text(
                                  s.slogan,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.secondary,
                                    letterSpacing: 1.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const LanguageTogglePill(),
                        ],
                      ),
                      const SizedBox(height: 36),
                      Text(s.signInTitle, style: textTheme.headlineLarge),
                      const SizedBox(height: 6),
                      Text(
                        s.signInSubtitle,
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 28),
                      if (authState.error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.error),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  authState.error!,
                                  style: textTheme.bodySmall
                                      ?.copyWith(color: AppColors.textPrimary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: s.emailLabel,
                          hintText: 'player@myparkzone.app',
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Email is required';
                          }
                          if (!value.contains('@')) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: s.passwordLabel,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setState(() => _obscurePassword = !_obscurePassword);
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password is required';
                          }
                          return null;
                        },
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _openForgotPasswordDialog,
                          child: Text(
                            s.forgotPasswordLink,
                            style: const TextStyle(
                              color: AppColors.secondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: authState.isLoading ? null : _submit,
                        child: authState.isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.textPrimary,
                                ),
                              )
                            : Text(s.stepOnCourt),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(s.newToApp, style: textTheme.bodyMedium),
                          TextButton(
                            onPressed: () {
                              ref.read(authControllerProvider.notifier).clearError();
                              context.go('/register');
                            },
                            child: Text(
                              s.createAccount,
                              style: const TextStyle(
                                color: AppColors.secondary,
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
          ),
        ],
      ),
    );
  }
}

class _StreetCourtBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top-right warm orange glow
    canvas.drawCircle(
      Offset(w * 0.85, h * 0.12),
      w * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.16),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.85, h * 0.12), radius: w * 0.55)),
    );

    // Bottom-left electric cyan glow
    canvas.drawCircle(
      Offset(w * 0.12, h * 0.88),
      w * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.secondary.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.12, h * 0.88), radius: w * 0.55)),
    );

    // Subtle half-court geometric lines
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Center court line & circle
    canvas.drawLine(Offset(0, h * 0.52), Offset(w, h * 0.52), linePaint);
    canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.22, linePaint);

    // Top 3-point arc
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, -h * 0.02), width: w * 0.9, height: h * 0.42),
      0.15,
      2.84,
      false,
      linePaint,
    );

    // Bottom 3-point arc
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 1.02), width: w * 0.9, height: h * 0.42),
      3.3,
      2.84,
      false,
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
