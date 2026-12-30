import 'package:flutter/material.dart';

import '../auth/auth_screen.dart';

/// Delegates directly to the unified [AuthScreen] pre-selected in Seller mode
/// so Shopper and Seller authentication share one single organized flow.
class SellerAuthScreen extends StatelessWidget {
  const SellerAuthScreen({super.key, this.initialIsRegister = true});

  final bool initialIsRegister;

  @override
  Widget build(BuildContext context) {
    return AuthScreen(
      initialIsSeller: true,
      initialIsRegister: initialIsRegister,
    );
  }
}
