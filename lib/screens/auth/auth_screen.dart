import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import '../seller/seller_auth_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late final AnimationController _shakeController;

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  bool _acceptedTerms = true;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _passwordCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _triggerShake() {
    _shakeController.forward(from: 0);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _authError = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      _triggerShake();
      return;
    }
    if (_isRegister && !_acceptedTerms) {
      setState(() => _authError = 'Please accept the Terms & Privacy Policy.');
      _triggerShake();
      return;
    }

    setState(() => _isLoading = true);
    final state = context.read<AppState>();
    String? error;
    if (_isRegister) {
      error = await state.registerWithEmail(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        password: _passwordCtrl.text,
      );
    } else {
      error = await state.signInWithEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
    if (error != null) {
      setState(() => _authError = error);
      _triggerShake();
    }
  }

  Future<void> _handleGoogleSignIn() async {
    FocusScope.of(context).unfocus();
    setState(() => _authError = null);

    setState(() => _isLoading = true);
    final state = context.read<AppState>();
    final err = await state.signInWithGoogle();

    if (!mounted) return;
    setState(() => _isLoading = false);
    if (err != null) {
      setState(() => _authError = err);
      _triggerShake();
    }
  }

  Future<void> _showForgotPasswordModal() async {
    final resetCtrl = TextEditingController(text: _emailCtrl.text);
    final key = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password'),
        content: Form(
          key: key,
          child: TextFormField(
            controller: resetCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Account Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: Validators.email,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!(key.currentState?.validate() ?? false)) return;
              final messenger = ScaffoldMessenger.of(context);
              final err = await context.read<AppState>().sendPasswordReset(
                    resetCtrl.text,
                  );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    err ??
                        'Password reset instructions sent to ${resetCtrl.text.trim()}',
                  ),
                ),
              );
            },
            child: const Text('Send Link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final state = context.watch<AppState>();
    final strength = Validators.passwordStrength(_passwordCtrl.text);

    return Scaffold(
      body: Stack(
        children: [
          const FloatingAmbientBackdrop(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      // Top Bar: SnapMart Brand + Light/Dark toggle
                      Row(
                        children: [
                          const SnapMartLogo(size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.storeName,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Fast & Curated Shopping',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Builder(
                            builder: (btnCtx) => IconButton(
                              tooltip: 'Toggle Light/Dark Mode',
                              onPressed: () => ThemeRevealScope.toggleWithReveal(
                                originContext: btnCtx,
                                toggleTheme: () => state.toggleDarkMode(),
                              ),
                              icon: Icon(
                                state.isDarkMode
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Main Glassmorphic Auth Card with Shake Animation
                      AnimatedBuilder(
                        animation: _shakeController,
                        builder: (_, child) {
                          final offset = math.sin(
                                _shakeController.value * math.pi * 6,
                              ) *
                              (1 - _shakeController.value) *
                              10;
                          return Transform.translate(
                            offset: Offset(offset, 0),
                            child: child,
                          );
                        },
                        child: GlassContainer(
                          padding: const EdgeInsets.all(22),
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Sign In / Register Switcher
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: tokens.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        _AuthModeTab(
                                          label: 'Sign In',
                                          selected: !_isRegister,
                                          onTap: () => setState(() {
                                            _isRegister = false;
                                            _authError = null;
                                          }),
                                        ),
                                        _AuthModeTab(
                                          label: 'Create Account',
                                          selected: _isRegister,
                                          onTap: () => setState(() {
                                            _isRegister = true;
                                            _authError = null;
                                          }),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  if (_isRegister) ...[
                                    TextFormField(
                                      controller: _nameCtrl,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Full Name',
                                        prefixIcon: Icon(Icons.badge_outlined),
                                      ),
                                      validator: Validators.fullName,
                                    ),
                                    const SizedBox(height: 12),
                                  ],

                                  TextFormField(
                                    controller: _emailCtrl,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Email Address',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                    validator: Validators.email,
                                  ),
                                  const SizedBox(height: 12),

                                  if (_isRegister) ...[
                                    TextFormField(
                                      controller: _phoneCtrl,
                                      keyboardType: TextInputType.phone,
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Phone Number',
                                        hintText: '+1 415 555 0192',
                                        prefixIcon: Icon(Icons.phone_outlined),
                                      ),
                                      validator: (v) =>
                                          Validators.phone(v, required: true),
                                    ),
                                    const SizedBox(height: 12),
                                  ],

                                  TextFormField(
                                    controller: _passwordCtrl,
                                    obscureText: _obscurePassword,
                                    textInputAction: _isRegister
                                        ? TextInputAction.next
                                        : TextInputAction.done,
                                    onFieldSubmitted: (_) {
                                      if (!_isRegister) _submit();
                                    },
                                    decoration: InputDecoration(
                                      labelText: 'Password',
                                      helperText: _isRegister
                                          ? '8+ chars with uppercase, lowercase, number & symbol'
                                          : null,
                                      helperMaxLines: 2,
                                      prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                      ),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                      ),
                                    ),
                                    validator: _isRegister
                                        ? Validators.strongPassword
                                        : Validators.loginPassword,
                                  ),

                                  if (_isRegister &&
                                      _passwordCtrl.text.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: strength,
                                              minHeight: 6,
                                              backgroundColor:
                                                  tokens.surfaceSubtle,
                                              color: strength < 0.45
                                                  ? const Color(0xFFEF4444)
                                                  : strength < 0.8
                                                      ? const Color(0xFFF59E0B)
                                                      : const Color(0xFF10B981),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          Validators.passwordStrengthLabel(
                                            strength,
                                          ),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: tokens.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  if (_isRegister) ...[
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _confirmCtrl,
                                      obscureText: _obscureConfirm,
                                      decoration: InputDecoration(
                                        labelText: 'Confirm Password',
                                        prefixIcon: const Icon(
                                          Icons.verified_user_outlined,
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscureConfirm
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                          onPressed: () => setState(
                                            () => _obscureConfirm =
                                                !_obscureConfirm,
                                          ),
                                        ),
                                      ),
                                      validator: (v) =>
                                          Validators.confirmPassword(
                                            v,
                                            _passwordCtrl.text,
                                          ),
                                    ),
                                    const SizedBox(height: 8),
                                    CheckboxListTile(
                                      value: _acceptedTerms,
                                      onChanged: (v) => setState(
                                        () => _acceptedTerms = v ?? false,
                                      ),
                                      contentPadding: EdgeInsets.zero,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      title: Text(
                                        'I agree to the Terms & Privacy Policy',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: tokens.textMuted,
                                        ),
                                      ),
                                    ),
                                  ] else ...[
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _showForgotPasswordModal,
                                        child: const Text('Forgot Password?'),
                                      ),
                                    ),
                                  ],

                                  if (_authError != null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444)
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFFEF4444),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            color: Color(0xFFEF4444),
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _authError!,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: Color(0xFFEF4444),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 14),
                                  BuyPrimaryButton(
                                    label: _isRegister
                                        ? 'Create Account'
                                        : 'Sign In',
                                    icon: _isRegister
                                        ? Icons.person_add_alt_1_rounded
                                        : Icons.login_rounded,
                                    isLoading: _isLoading,
                                    onPressed: _submit,
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Divider(
                                          color: tokens.borderColor,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Text(
                                          'OR',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: tokens.textMuted,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Divider(
                                          color: tokens.borderColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),

                                  // Original Google Sign-In button
                                  OutlinedButton.icon(
                                    onPressed: _isLoading
                                        ? null
                                        : _handleGoogleSignIn,
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 13,
                                      ),
                                      side: BorderSide(
                                        color: tokens.borderColor,
                                        width: tokens.borderWidth,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          tokens.buttonRadius,
                                        ),
                                      ),
                                    ),
                                    icon: Container(
                                      width: 22,
                                      height: 22,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: const Text(
                                        'G',
                                        style: TextStyle(
                                          color: Color(0xFF4285F4),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    label: Text(
                                      'Continue with Google',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MotionRoute.slideFade(
                                          const SellerAuthScreen(),
                                        ),
                                      );
                                    },
                                    icon: Icon(
                                      Icons.storefront_outlined,
                                      size: 18,
                                      color: tokens.buyActionColor,
                                    ),
                                    label: Text(
                                      'Sell on SnapMart → Seller Login / Register',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                        color: tokens.buyActionColor,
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthModeTab extends StatelessWidget {
  const _AuthModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? tokens.surfaceCard : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: selected && tokens.isBrutalist
                ? Border.all(color: tokens.borderColor, width: 1.5)
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: selected ? tokens.textPrimary : tokens.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
