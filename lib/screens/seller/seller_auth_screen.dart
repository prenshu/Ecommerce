import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class SellerAuthScreen extends StatefulWidget {
  const SellerAuthScreen({super.key});

  @override
  State<SellerAuthScreen> createState() => _SellerAuthScreenState();
}

class _SellerAuthScreenState extends State<SellerAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pickupCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _isRegister = true;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _passwordCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    final state = context.read<AppState>();
    String? err;
    if (_isRegister) {
      err = await state.registerSellerWithEmail(
        name: _nameCtrl.text,
        shopName: _shopNameCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        password: _passwordCtrl.text,
        pickupAddress: _pickupCtrl.text,
        upiOrBank: _upiCtrl.text,
        gstNumber: _gstCtrl.text,
      );
    } else {
      err = await state.signInWithEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    // Pop back to root so main.dart AnimatedSwitcher routes to SellerShell / SellerPendingScreen
    Navigator.of(context).popUntil((r) => r.isFirst);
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Back to Shopper Sign In'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const SnapMartLogo(size: 48),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SnapMart Seller Hub',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                Text(
                                  'List products • Earn directly • ${(state.defaultCommissionRate * 100).toStringAsFixed(0)}% platform commission',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      GlassContainer(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: tokens.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    _ModePill(
                                      label: 'Seller Sign In',
                                      selected: !_isRegister,
                                      onTap: () => setState(() {
                                        _isRegister = false;
                                        _error = null;
                                      }),
                                    ),
                                    _ModePill(
                                      label: 'Register Shop',
                                      selected: _isRegister,
                                      onTap: () => setState(() {
                                        _isRegister = true;
                                        _error = null;
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (_isRegister) ...[
                                TextFormField(
                                  controller: _shopNameCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Business / Shop Name',
                                    prefixIcon: Icon(Icons.storefront_outlined),
                                  ),
                                  validator: (v) =>
                                      Validators.requiredField(v, 'Shop name'),
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _nameCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Owner Full Name',
                                    prefixIcon: Icon(Icons.person_outline),
                                  ),
                                  validator: Validators.fullName,
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'Business Phone',
                                    hintText: '+91 98765 43210',
                                    prefixIcon: Icon(Icons.phone_outlined),
                                  ),
                                  validator: (v) =>
                                      Validators.phone(v, required: true),
                                ),
                                const SizedBox(height: 10),
                              ],
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Seller Email Address',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: Validators.email,
                              ),
                              const SizedBox(height: 10),
                              if (_isRegister) ...[
                                TextFormField(
                                  controller: _pickupCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Pickup / Warehouse Address',
                                    prefixIcon: Icon(Icons.location_on_outlined),
                                  ),
                                  validator: (v) => Validators.requiredField(
                                    v,
                                    'Pickup address',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _upiCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Payout UPI ID or Bank Account',
                                    hintText: 'myshop@okaxis',
                                    prefixIcon: Icon(
                                      Icons.account_balance_wallet_outlined,
                                    ),
                                  ),
                                  validator: (v) => Validators.requiredField(
                                    v,
                                    'UPI or bank detail',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _gstCtrl,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'GSTIN (optional)',
                                    prefixIcon: Icon(Icons.receipt_long_outlined),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              TextFormField(
                                controller: _passwordCtrl,
                                obscureText: _obscurePassword,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                                validator: _isRegister
                                    ? Validators.strongPassword
                                    : Validators.loginPassword,
                              ),
                              if (_isRegister &&
                                  _passwordCtrl.text.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                LinearProgressIndicator(
                                  value: strength,
                                  minHeight: 5,
                                  backgroundColor: tokens.surfaceSubtle,
                                  color: strength >= 0.8
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFF59E0B),
                                ),
                              ],
                              if (_isRegister) ...[
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _confirmCtrl,
                                  obscureText: _obscureConfirm,
                                  decoration: InputDecoration(
                                    labelText: 'Confirm Password',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureConfirm
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                      onPressed: () => setState(
                                        () =>
                                            _obscureConfirm = !_obscureConfirm,
                                      ),
                                    ),
                                  ),
                                  validator: (v) => Validators.confirmPassword(
                                    v,
                                    _passwordCtrl.text,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: tokens.buyActionColor
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'New seller accounts are reviewed by Admin before listing products. Every submitted product is also approved by Admin before going live.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: tokens.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                              if (_error != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: Color(0xFFEF4444),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              BuyPrimaryButton(
                                label: _isRegister
                                    ? 'Submit Seller Application'
                                    : 'Sign In to Seller Hub',
                                isLoading: _isLoading,
                                onPressed: _submit,
                              ),
                            ],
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

class _ModePill extends StatelessWidget {
  const _ModePill({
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
