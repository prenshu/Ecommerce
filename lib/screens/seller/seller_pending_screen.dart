import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class SellerPendingScreen extends StatelessWidget {
  const SellerPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final tokens = context.storeTokens;
    final rejected = user?.sellerStatus == SellerApprovalStatus.rejected;

    return Scaffold(
      body: Stack(
        children: [
          const FloatingAmbientBackdrop(),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: GlassContainer(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: (rejected
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFFF59E0B))
                                .withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            rejected
                                ? Icons.block_rounded
                                : Icons.hourglass_top_rounded,
                            size: 40,
                            color: rejected
                                ? const Color(0xFFEF4444)
                                : const Color(0xFFD97706),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          rejected
                              ? 'Seller Application Rejected'
                              : 'Application Under Review',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          rejected
                              ? 'Reason: ${user?.sellerRejectionReason.isNotEmpty == true ? user!.sellerRejectionReason : 'Did not meet verification criteria.'}'
                              : 'Thanks for registering "${user?.shopName.isNotEmpty == true ? user!.shopName : 'your shop'}"! An Admin is verifying your details. Once approved, you’ll automatically unlock the Seller Hub.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: tokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (user != null)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tokens.surfaceSubtle,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shop: ${user.shopName.isNotEmpty ? user.shopName : user.name}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Text(
                                  'Email: ${user.email}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted,
                                  ),
                                ),
                                if (user.sellerUpiOrBank.isNotEmpty)
                                  Text(
                                    'Payout: ${user.sellerUpiOrBank}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: state.signOut,
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text('Sign Out'),
                          ),
                        ),
                      ],
                    ),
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
