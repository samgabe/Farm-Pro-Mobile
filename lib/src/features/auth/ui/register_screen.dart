import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> with SingleTickerProviderStateMixin {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  String? _error;
  String? _notice;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _notice = null;
    });

    if (_password.text.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    if (_password.text != _confirmPassword.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() => _busy = true);
    try {
      final message = await ref.read(authControllerProvider.notifier).register(
            name: _name.text.trim(),
            email: _email.text.trim().toLowerCase(),
            password: _password.text,
          );
      setState(() => _notice = message);
      if (mounted) {
        Future<void>.delayed(const Duration(milliseconds: 1200), () {
          if (mounted) context.go('/login');
        });
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      // Header with back button
                      Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.shadow,
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              onPressed: () => context.go('/login'),
                              icon: const Icon(Icons.arrow_back_ios_new_rounded),
                              tooltip: 'Back to login',
                            ),
                          )
                              .animate()
                              .scale(duration: 300.ms, curve: Curves.elasticOut),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Logo and title section
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.shadow,
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Logo
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: AppTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.green.withValues(alpha: 0.3),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.agriculture,
                                size: 40,
                                color: Colors.white,
                              ),
                            )
                                .animate()
                                .scale(duration: 600.ms, curve: Curves.elasticOut)
                                .then()
                                .shimmer(duration: 1500.ms, delay: 2000.ms),
                            
                            const SizedBox(height: 24),
                            
                            // Title
                            Text(
                              'Create Account',
                              style: AppTheme.heading1,
                              textAlign: TextAlign.center,
                            )
                                .animate()
                                .slideY(begin: 0.3, duration: 400.ms, delay: 200.ms)
                                .fadeIn(duration: 400.ms, delay: 200.ms),
                            
                            const SizedBox(height: 8),
                            
                            Text(
                              'Join FarmPro to manage your farm efficiently',
                              style: AppTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            )
                                .animate()
                                .slideY(begin: 0.3, duration: 400.ms, delay: 400.ms)
                                .fadeIn(duration: 400.ms, delay: 400.ms),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      
                      // Registration form
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.shadow,
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Name field
                            TextField(
                              controller: _name,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                hintText: 'Enter your full name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            )
                                .animate()
                                .slideY(begin: 0.3, duration: 400.ms, delay: 600.ms)
                                .fadeIn(duration: 400.ms, delay: 600.ms),
                            
                            const SizedBox(height: 16),
                            
                            // Email field
                            TextField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email Address',
                                hintText: 'Enter your email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            )
                                .animate()
                                .slideY(begin: 0.3, duration: 400.ms, delay: 800.ms)
                                .fadeIn(duration: 400.ms, delay: 800.ms),
                            
                            const SizedBox(height: 16),
                            
                            // Password field
                            TextField(
                              controller: _password,
                              obscureText: !_showPassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                hintText: 'Create a password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _showPassword = !_showPassword),
                                  icon: Icon(
                                    _showPassword ? Icons.visibility_off : Icons.visibility,
                                  ),
                                ),
                              ),
                            )
                                .animate()
                                .slideY(begin: 0.3, duration: 400.ms, delay: 1000.ms)
                                .fadeIn(duration: 400.ms, delay: 1000.ms),
                            
                            const SizedBox(height: 16),
                            
                            // Confirm password field
                            TextField(
                              controller: _confirmPassword,
                              obscureText: !_showConfirmPassword,
                              decoration: InputDecoration(
                                labelText: 'Confirm Password',
                                hintText: 'Confirm your password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _showConfirmPassword = !_showConfirmPassword),
                                  icon: Icon(
                                    _showConfirmPassword ? Icons.visibility_off : Icons.visibility,
                                  ),
                                ),
                              ),
                            )
                                .animate()
                                .slideY(begin: 0.3, duration: 400.ms, delay: 1200.ms)
                                .fadeIn(duration: 400.ms, delay: 1200.ms),
                            
                            const SizedBox(height: 24),
                            
                            // Error message
                            if (_error != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.danger.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      color: AppTheme.danger,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: AppTheme.bodyMedium.copyWith(
                                          color: AppTheme.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                                  .animate()
                                  .shake(duration: 300.ms, hz: 4)
                                  .fadeIn(duration: 300.ms),
                            
                            // Success message
                            if (_notice != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.green.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.green.withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      color: AppTheme.green,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _notice!,
                                        style: AppTheme.bodyMedium.copyWith(
                                          color: AppTheme.green,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                                  .animate()
                                  .fadeIn(duration: 300.ms),
                            
                            if (_error != null || _notice != null) const SizedBox(height: 16),
                            
                            // Register button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: FilledButton(
                                onPressed: _busy ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.green,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                                child: _busy
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        'Create Account',
                                        style: AppTheme.button.copyWith(color: Colors.white),
                                      ),
                              ),
                            )
                                .animate()
                                .slideY(begin: 0.3, duration: 400.ms, delay: 1400.ms)
                                .fadeIn(duration: 400.ms, delay: 1400.ms),
                            
                            const SizedBox(height: 16),
                            
                            // Sign in link
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Already have an account? ',
                                  style: AppTheme.bodyMedium,
                                ),
                                TextButton(
                                  onPressed: () => context.go('/login'),
                                  child: Text(
                                    'Sign In',
                                    style: AppTheme.bodyMedium.copyWith(
                                      color: AppTheme.green,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 1600.ms),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
