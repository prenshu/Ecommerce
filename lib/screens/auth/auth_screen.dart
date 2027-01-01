import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.initialIsSeller = false,
    this.initialIsRegister = false,
  });

  final bool initialIsSeller;
  final bool initialIsRegister;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _sellerStep1Key = GlobalKey<FormState>();
  final _sellerStep2Key = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pickupCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late final AnimationController _shakeController;

  late bool _isSeller;
  late bool _isRegister;
  int _sellerStep = 0; // 0 = Account, 1 = Shop & Payout
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  bool _acceptedTerms = true;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _isSeller = widget.initialIsSeller;
    _isRegister = widget.initialIsRegister;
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
    _shopNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _pickupCtrl.dispose();
    _upiCtrl.dispose();
    _gstCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _triggerShake() {
    _shakeController.forward(from: 0);
  }

  void _switchRole(bool isSeller) {
    if (_isSeller == isSeller) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSeller = isSeller;
      _sellerStep = 0;
      _authError = null;
    });
  }

  void _switchMode(bool isRegister) {
    if (_isRegister == isRegister) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isRegister = isRegister;
      _sellerStep = 0;
      _authError = null;
    });
  }

  void _advanceSellerStep() {
    FocusScope.of(context).unfocus();
    setState(() => _authError = null);
    if (!(_sellerStep1Key.currentState?.validate() ?? false)) {
      _triggerShake();
      return;
    }
    setState(() => _sellerStep = 1);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _authError = null);

    if (_isSeller && _isRegister) {
      if (_sellerStep == 0) {
        _advanceSellerStep();
        return;
      }
      if (!(_sellerStep2Key.currentState?.validate() ?? false)) {
        _triggerShake();
        return;
      }
      setState(() => _isLoading = true);
      final err = await context.read<AppState>().registerSellerWithEmail(
            name: _nameCtrl.text,
            shopName: _shopNameCtrl.text,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
            password: _passwordCtrl.text,
            pickupAddress: _pickupCtrl.text,
            upiOrBank: _upiCtrl.text,
            gstNumber: _gstCtrl.text,
          );
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (err != null) {
        setState(() => _authError = err);
        _triggerShake();
        return;
      }
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      _triggerShake();
      return;
    }
    if (!_isSeller && _isRegister && !_acceptedTerms) {
      setState(() => _authError = 'Please accept the Terms & Privacy Policy.');
      _triggerShake();
      return;
    }

    setState(() => _isLoading = true);
    final state = context.read<AppState>();
    String? error;
    if (!_isSeller && _isRegister) {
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
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((r) => r.isFirst);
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
    resetCtrl.dispose();
  }

  Widget _buildPasswordStrengthBar(StoreThemeTokens tokens, double strength) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: strength,
              minHeight: 6,
              backgroundColor: tokens.surfaceSubtle,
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
          Validators.passwordStrengthLabel(strength),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: tokens.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    if (_authError == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFEF4444)),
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
    );
  }

  Widget _buildShopperOrSignInForm(
    StoreThemeTokens tokens,
    double strength,
  ) {
    final isShopperRegister = !_isSeller && _isRegister;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isSeller && !_isRegister) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: tokens.buyActionColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 17,
                    color: tokens.buyActionColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sign in to manage listings, orders & payouts.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (isShopperRegister) ...[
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
            decoration: InputDecoration(
              labelText: _isSeller ? 'Seller Email Address' : 'Email Address',
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            validator: Validators.email,
          ),
          const SizedBox(height: 12),
          if (isShopperRegister) ...[
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                hintText: '+91 98204 51729',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) => Validators.phone(v, required: true),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            textInputAction:
                isShopperRegister ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!isShopperRegister) _submit();
            },
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: isShopperRegister
                  ? '8+ chars with uppercase, lowercase, number & symbol'
                  : null,
              helperMaxLines: 2,
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: isShopperRegister
                ? Validators.strongPassword
                : Validators.loginPassword,
          ),
          if (isShopperRegister && _passwordCtrl.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildPasswordStrengthBar(tokens, strength),
          ],
          if (isShopperRegister) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmCtrl,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: const Icon(Icons.verified_user_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              validator: (v) =>
                  Validators.confirmPassword(v, _passwordCtrl.text),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _acceptedTerms,
              onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                'I agree to the Terms & Privacy Policy',
                style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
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
          _buildErrorBanner(),
          const SizedBox(height: 14),
          BuyPrimaryButton(
            label: _isSeller
                ? 'Sign In to Seller Hub'
                : (_isRegister ? 'Create Account' : 'Sign In'),
            icon: _isSeller
                ? Icons.storefront_rounded
                : (_isRegister
                    ? Icons.person_add_alt_1_rounded
                    : Icons.login_rounded),
            isLoading: _isLoading,
            onPressed: _submit,
          ),
          if (!_isSeller) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Divider(color: tokens.borderColor)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'OR',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.textMuted,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: tokens.borderColor)),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _handleGoogleSignIn,
              style: OutlinedButton.styleFrom(
                backgroundColor: tokens.surfaceCard,
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: BorderSide(
                  color: tokens.textPrimary.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.30
                        : 0.24,
                  ),
                  width: tokens.isBrutalist ? 2.0 : 1.4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.buttonRadius),
                ),
              ),
              icon: Container(
                width: 24,
                height: 24,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.08),
                    width: 0.7,
                  ),
                ),
                child: const CustomPaint(painter: _GoogleLogoPainter()),
              ),
              label: Text(
                'Continue with Google',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSellerRegisterWizard(
    StoreThemeTokens tokens,
    double strength,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SellerStepIndicator(
          currentStep: _sellerStep,
          onTapStep: (step) {
            if (step == 0) {
              setState(() {
                _sellerStep = 0;
                _authError = null;
              });
            } else {
              _advanceSellerStep();
            }
          },
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _sellerStep == 0
              ? Form(
                  key: _sellerStep1Key,
                  child: Column(
                    key: const ValueKey('seller-step-1'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Owner Full Name',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: Validators.fullName,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Seller Email Address',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Business Phone',
                          hintText: '+91 98204 51729',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (v) => Validators.phone(v, required: true),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText:
                              '8+ chars with uppercase, lowercase, number & symbol',
                          helperMaxLines: 2,
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: Validators.strongPassword,
                      ),
                      if (_passwordCtrl.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildPasswordStrengthBar(tokens, strength),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmCtrl,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) => _advanceSellerStep(),
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          prefixIcon:
                              const Icon(Icons.verified_user_outlined),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                        ),
                        validator: (v) =>
                            Validators.confirmPassword(v, _passwordCtrl.text),
                      ),
                      _buildErrorBanner(),
                      const SizedBox(height: 16),
                      BuyPrimaryButton(
                        label: 'Continue to Shop Details',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _advanceSellerStep,
                      ),
                    ],
                  ),
                )
              : Form(
                  key: _sellerStep2Key,
                  child: Column(
                    key: const ValueKey('seller-step-2'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _shopNameCtrl,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Business / Shop Name',
                          prefixIcon: Icon(Icons.storefront_outlined),
                        ),
                        validator: (v) =>
                            Validators.requiredField(v, 'Shop name'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pickupCtrl,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Pickup / Warehouse Address',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (v) =>
                            Validators.requiredField(v, 'Pickup address'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _upiCtrl,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Payout UPI ID or Bank Account',
                          hintText: 'myshop@okaxis',
                          prefixIcon:
                              Icon(Icons.account_balance_wallet_outlined),
                        ),
                        validator: (v) =>
                            Validators.requiredField(v, 'UPI or bank detail'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _gstCtrl,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'GSTIN (optional)',
                          prefixIcon: Icon(Icons.receipt_long_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: tokens.buyActionColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.verified_outlined,
                              size: 16,
                              color: tokens.buyActionColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'New seller accounts and listed products are reviewed before going live.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildErrorBanner(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () => setState(() {
                                      _sellerStep = 0;
                                      _authError = null;
                                    }),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 17,
                            ),
                            label: const Text('Back'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BuyPrimaryButton(
                              label: 'Submit Application',
                              icon: Icons.check_circle_outline_rounded,
                              isLoading: _isLoading,
                              onPressed: _submit,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ],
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
                                  _isSeller
                                      ? 'Seller Hub • ${(state.defaultCommissionRate * 100).toStringAsFixed(0)}% platform fee'
                                      : 'Fast & Curated Shopping',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted,
                                    fontWeight: _isSeller
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Builder(
                            builder: (btnCtx) => IconButton(
                              tooltip: 'Toggle Light/Dark Mode',
                              onPressed: () =>
                                  ThemeRevealScope.toggleWithReveal(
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
                      const SizedBox(height: 18),

                      // Clean Role Switcher: Shopper | Seller
                      GlassContainer(
                        padding: const EdgeInsets.all(5),
                        borderRadius: 18,
                        child: Row(
                          children: [
                            _RoleSwitchTab(
                              icon: Icons.shopping_bag_outlined,
                              label: 'Shopper',
                              selected: !_isSeller,
                              onTap: () => _switchRole(false),
                            ),
                            _RoleSwitchTab(
                              icon: Icons.storefront_outlined,
                              label: 'Seller',
                              selected: _isSeller,
                              onTap: () => _switchRole(true),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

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
                                        label: _isSeller
                                            ? 'Seller Sign In'
                                            : 'Sign In',
                                        selected: !_isRegister,
                                        onTap: () => _switchMode(false),
                                      ),
                                      _AuthModeTab(
                                        label: _isSeller
                                            ? 'Register Shop'
                                            : 'Create Account',
                                        selected: _isRegister,
                                        onTap: () => _switchMode(true),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                (_isSeller && _isRegister)
                                    ? _buildSellerRegisterWizard(
                                        tokens,
                                        strength,
                                      )
                                    : _buildShopperOrSignInForm(
                                        tokens,
                                        strength,
                                      ),
                              ],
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

class _RoleSwitchTab extends StatelessWidget {
  const _RoleSwitchTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Expanded(
      child: LiquidTouchSurface(
        mode: LiquidTouchMode.pill,
        borderRadius: 14,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? tokens.buyActionColor : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: selected && tokens.isBrutalist
                ? Border.all(color: tokens.borderColor, width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? tokens.buyActionForeground : tokens.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color:
                      selected ? tokens.buyActionForeground : tokens.textMuted,
                ),
              ),
            ],
          ),
        ),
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
      child: LiquidTouchSurface(
        mode: LiquidTouchMode.pill,
        borderRadius: 10,
        enableHaptic: false,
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
              fontSize: 13,
              color: selected ? tokens.textPrimary : tokens.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SellerStepIndicator extends StatelessWidget {
  const _SellerStepIndicator({
    required this.currentStep,
    required this.onTapStep,
  });

  final int currentStep;
  final ValueChanged<int> onTapStep;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final step1Done = currentStep > 0;

    return Row(
      children: [
        _StepBadge(
          index: 1,
          label: 'Account',
          active: currentStep == 0,
          done: step1Done,
          onTap: () => onTapStep(0),
        ),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            height: 2.5,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: step1Done ? tokens.buyActionColor : tokens.borderColor,
            ),
          ),
        ),
        _StepBadge(
          index: 2,
          label: 'Shop & Payout',
          active: currentStep == 1,
          done: false,
          onTap: () => onTapStep(1),
        ),
      ],
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({
    required this.index,
    required this.label,
    required this.active,
    required this.done,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool active;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final highlighted = active || done;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: highlighted ? tokens.buyActionColor : tokens.surfaceSubtle,
            ),
            child: done
                ? Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: tokens.buyActionForeground,
                  )
                : Text(
                    '$index',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: highlighted
                          ? tokens.buyActionForeground
                          : tokens.textMuted,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
              color: highlighted ? tokens.textPrimary : tokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = side * 0.22;
    final outerRadius = side / 2;
    final arcRect = Rect.fromCircle(
      center: center,
      radius: (side - stroke) / 2,
    );

    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: outerRadius)),
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    const deg = math.pi / 180.0;
    // Official Google 4-color "G"
    canvas.drawArc(
      arcRect,
      -152 * deg,
      110 * deg,
      false,
      arcPaint(const Color(0xFFEA4335)), // Red (top)
    );
    canvas.drawArc(
      arcRect,
      142 * deg,
      66 * deg,
      false,
      arcPaint(const Color(0xFFFBBC05)), // Yellow (left)
    );
    canvas.drawArc(
      arcRect,
      40 * deg,
      102 * deg,
      false,
      arcPaint(const Color(0xFF34A853)), // Green (bottom)
    );
    canvas.drawArc(
      arcRect,
      -12 * deg,
      52 * deg,
      false,
      arcPaint(const Color(0xFF4285F4)), // Blue (right)
    );

    // Blue horizontal crossbar
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - stroke / 2,
        outerRadius,
        stroke,
      ),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
