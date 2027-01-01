import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key, this.onOpenSupport});

  final VoidCallback? onOpenSupport;

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  Future<void> _pickAvatar(AppState state, AppUser user) async {
    final picker = ImagePicker();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      await state.updateUserProfile(user.copyWith(photoUrl: dataUrl));
      messenger.showSnackBar(
        const SnackBar(content: Text('Profile photo updated!')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not pick profile image.')),
      );
    }
  }

  Future<void> _editProfileModal(AppState state, AppUser user) async {
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final bioCtrl = TextEditingController(text: user.bio);
    final key = GlobalKey<FormState>();
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            6,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Edit Profile Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: Validators.fullName,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    hintText: '+1 415 555 0192',
                  ),
                  validator: (v) => Validators.phone(v, required: false),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: bioCtrl,
                  decoration: const InputDecoration(labelText: 'Role / Bio'),
                ),
                const SizedBox(height: 14),
                BuyPrimaryButton(
                  label: 'Save Profile',
                  isLoading: isSaving,
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!(key.currentState?.validate() ?? false)) return;
                          setModalState(() => isSaving = true);
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            await state.updateUserProfile(
                              user.copyWith(
                                name: nameCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                bio: bioCtrl.text.trim(),
                              ),
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            messenger.showSnackBar(
                              const SnackBar(content: Text('Profile updated!')),
                            );
                          } catch (_) {
                            if (ctx.mounted) {
                              setModalState(() => isSaving = false);
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _changePasswordModal(AppState state) async {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    final key = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              if (!(state.currentUser?.isGoogleAccount ?? false)) ...[
                TextFormField(
                  controller: curCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                  ),
                  validator: Validators.loginPassword,
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password'),
                validator: Validators.strongPassword,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: confCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                ),
                validator: (v) => Validators.confirmPassword(v, newCtrl.text),
              ),
            ],
          ),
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
              final err = await state.changePassword(
                currentPassword: curCtrl.text,
                newPassword: newCtrl.text,
              );
              if (!ctx.mounted) return;
              if (err != null) {
                messenger.showSnackBar(
                  SnackBar(content: Text(err)),
                );
                return;
              }
              Navigator.pop(ctx);
              messenger.showSnackBar(
                const SnackBar(content: Text('Password changed securely.')),
              );
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _addOrEditAddressModal(
    AppState state,
    AppUser user, {
    ShippingAddress? existing,
  }) async {
    final labelCtrl = TextEditingController(text: existing?.label ?? 'Home');
    final phoneCtrl = TextEditingController(
      text: existing?.phone ?? user.phone,
    );
    final streetCtrl = TextEditingController(text: existing?.street ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? '');
    final zipCtrl = TextEditingController(text: existing?.zipCode ?? '');
    final key = GlobalKey<FormState>();
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Add Shipping Address' : 'Edit Shipping Address',
          ),
          content: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: labelCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Label (Home/Office)'),
                    validator: (v) => Validators.requiredField(v, 'Label'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      hintText: '+1 415 555 0192',
                    ),
                    validator: (v) => Validators.phone(v, required: true),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: streetCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Street Address'),
                    validator: (v) => Validators.requiredField(v, 'Street'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: cityCtrl,
                    decoration: const InputDecoration(labelText: 'City, State'),
                    validator: (v) => Validators.requiredField(v, 'City'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: zipCtrl,
                    decoration:
                        const InputDecoration(labelText: 'ZIP / Postal Code'),
                    validator: Validators.zipCode,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!(key.currentState?.validate() ?? false)) return;
                      setDialogState(() => isSaving = true);
                      try {
                        if (existing == null) {
                          await state.addAddress(
                            ShippingAddress(
                              id: 'addr-${DateTime.now().millisecondsSinceEpoch}',
                              label: labelCtrl.text.trim(),
                              fullName: user.name,
                              phone: phoneCtrl.text.trim(),
                              street: streetCtrl.text.trim(),
                              city: cityCtrl.text.trim(),
                              zipCode: zipCtrl.text.trim(),
                            ),
                          );
                        } else {
                          await state.updateAddress(
                            existing.copyWith(
                              label: labelCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              street: streetCtrl.text.trim(),
                              city: cityCtrl.text.trim(),
                              zipCode: zipCtrl.text.trim(),
                            ),
                          );
                        }
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                      } catch (_) {
                        if (ctx.mounted) {
                          setDialogState(() => isSaving = false);
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editStoreConfigModal(AppState state) async {
    final storeCtrl = TextEditingController(text: state.storeName);
    final shipCtrl = TextEditingController(
      text: state.freeShippingThreshold.toStringAsFixed(0),
    );
    final sellerShipCtrl = TextEditingController(
      text: state.sellerShippingCharge.toStringAsFixed(0),
    );
    final returnWinCtrl = TextEditingController(
      text: '${state.returnWindowDays}',
    );
    final lowStockCtrl = TextEditingController(
      text: '${state.lowStockThreshold}',
    );
    final downloadUrlCtrl = TextEditingController(
      text: state.androidDownloadUrl,
    );
    int payoutDay = state.payoutWeekday;
    final key = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Storefront Settings'),
          content: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: storeCtrl,
                    decoration: const InputDecoration(labelText: 'Store Name'),
                    validator: (v) => Validators.requiredField(v, 'Store Name'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: shipCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Free Shipping Threshold (₹)',
                    ),
                    validator: (v) =>
                        Validators.positivePrice(v, label: 'Threshold'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: sellerShipCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Seller Shipping Charge (₹)',
                      helperText: 'Deducted per seller order (e.g. ₹50)',
                    ),
                    validator: (v) =>
                        Validators.nonNegativeInt(v, label: 'Shipping'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: returnWinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Return Window (days)',
                      helperText: 'Days after delivery before payout unlocks',
                    ),
                    validator: (v) =>
                        Validators.nonNegativeInt(v, label: 'Return window'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: payoutDay,
                    decoration: const InputDecoration(
                      labelText: 'Weekly Payout Day',
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Monday')),
                      DropdownMenuItem(value: 2, child: Text('Tuesday')),
                      DropdownMenuItem(value: 3, child: Text('Wednesday')),
                      DropdownMenuItem(value: 4, child: Text('Thursday')),
                      DropdownMenuItem(value: 5, child: Text('Friday')),
                      DropdownMenuItem(value: 6, child: Text('Saturday')),
                      DropdownMenuItem(value: 7, child: Text('Sunday')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => payoutDay = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: lowStockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Low Stock Alert Threshold',
                    ),
                    validator: (v) =>
                        Validators.nonNegativeInt(v, label: 'Threshold'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: downloadUrlCtrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Android Download URL (Optional)',
                      hintText: 'https://github.com/.../snapmart.apk',
                      helperText: 'Updates the website Download button live',
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return null;
                      final uri = Uri.tryParse(trimmed);
                      if (uri == null ||
                          (uri.scheme != 'https' && uri.scheme != 'http') ||
                          uri.host.isEmpty) {
                        return 'Enter a valid http/https URL or leave blank';
                      }
                      return null;
                    },
                  ),
                ],
              ),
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
                await state.updateStoreSettings(
                  storeName: storeCtrl.text,
                  freeShippingThreshold: double.parse(shipCtrl.text),
                  sellerShippingCharge: double.parse(sellerShipCtrl.text),
                  returnWindowDays: int.parse(returnWinCtrl.text),
                  payoutWeekday: payoutDay,
                  lowStockThreshold: int.parse(lowStockCtrl.text),
                  androidDownloadUrl: downloadUrlCtrl.text.trim(),
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                messenger.showSnackBar(
                  const SnackBar(content: Text('Store settings applied live!')),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editPushWorkerModal(AppState state) async {
    final urlCtrl = TextEditingController(text: state.pushWorkerUrl);
    final secretCtrl = TextEditingController(text: state.pushSharedSecret);
    bool saving = false;
    bool testing = false;
    String? statusMsg;
    bool statusOk = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Real Push Notifications (FCM)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Connect your free Cloudflare Worker URL (see push_worker/README.md) to deliver background & killed-app notifications on Firebase Spark plan:',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: urlCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Cloudflare Worker URL',
                    hintText: 'https://snapmart-push-worker.you.workers.dev',
                    prefixIcon: Icon(Icons.cloud_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: secretCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Shared Secret (X-SnapMart-Secret)',
                    prefixIcon: Icon(Icons.key_outlined),
                  ),
                ),
                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    statusMsg!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: statusOk
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: (saving || testing) ? null : () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            OutlinedButton(
              onPressed: (saving || testing)
                  ? null
                  : () async {
                      setDialogState(() {
                        testing = true;
                        statusMsg = null;
                      });
                      await state.updatePushWorkerSettings(
                        workerUrl: urlCtrl.text,
                        sharedSecret: secretCtrl.text,
                      );
                      final err = await state.sendTestPushNotification();
                      if (!ctx.mounted) return;
                      setDialogState(() {
                        testing = false;
                        statusOk = err == null;
                        statusMsg = err ??
                            'Test push dispatched to snapmart_admin!';
                      });
                    },
              child: Text(testing ? 'Sending...' : 'Send Test Push'),
            ),
            ElevatedButton(
              onPressed: (saving || testing)
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        statusMsg = null;
                      });
                      final err = await state.updatePushWorkerSettings(
                        workerUrl: urlCtrl.text,
                        sharedSecret: secretCtrl.text,
                      );
                      if (!ctx.mounted) return;
                      setDialogState(() {
                        saving = false;
                        statusOk = err == null;
                        statusMsg = err ?? 'Push Worker settings saved!';
                      });
                    },
              child: Text(saving ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
    urlCtrl.dispose();
    secretCtrl.dispose();
  }

  Future<void> _editEmailOtpModal(AppState state) async {
    final webhookCtrl = TextEditingController(text: state.emailOtpWebhookUrl);
    final serviceCtrl = TextEditingController(text: state.emailJsServiceId);
    final templateCtrl = TextEditingController(text: state.emailJsTemplateId);
    final publicKeyCtrl = TextEditingController(text: state.emailJsPublicKey);
    bool saving = false;
    bool testing = false;
    String? statusMsg;
    bool statusOk = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Email OTP Delivery (2FA)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Connect a free sender (works on Firebase Spark plan) so 6-digit 2FA codes arrive in shoppers\' mail:',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: webhookCtrl,
                  decoration: InputDecoration(
                    labelText: 'Option 1: Google Apps Script Web App URL',
                    hintText: 'https://script.google.com/macros/s/.../exec',
                    suffixIcon: IconButton(
                      tooltip: 'Clear URL',
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () => webhookCtrl.clear(),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        const ClipboardData(
                          text: AppState.appsScriptOtpTemplate,
                        ),
                      );
                      setDialogState(() {
                        statusOk = true;
                        statusMsg =
                            'Apps Script code copied! Paste at script.google.com → Deploy as Web App (Anyone).';
                      });
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('Copy 10-line Apps Script Code'),
                  ),
                ),
                const Divider(),
                const Text(
                  'Option 2: EmailJS (200 free emails/month)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: serviceCtrl,
                  decoration: const InputDecoration(
                    labelText: 'EmailJS Service ID',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: templateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'EmailJS Template ID',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: publicKeyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'EmailJS Public Key',
                  ),
                ),
                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    statusMsg!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: statusOk ? Colors.green : const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: (saving || testing) ? null : () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            OutlinedButton(
              onPressed: (saving || testing)
                  ? null
                  : () async {
                      setDialogState(() {
                        testing = true;
                        statusMsg = null;
                      });
                      final syncErr = await state.updateEmailOtpSettings(
                        webhookUrl: webhookCtrl.text,
                        emailJsServiceId: serviceCtrl.text,
                        emailJsTemplateId: templateCtrl.text,
                        emailJsPublicKey: publicKeyCtrl.text,
                      );
                      final target = state.currentUser?.email ?? '';
                      webhookCtrl.text = state.emailOtpWebhookUrl;
                      final res = await state.sendTestEmailOtp(target);
                      if (!ctx.mounted) return;
                      setDialogState(() {
                        testing = false;
                        statusOk = res.sent && syncErr == null;
                        statusMsg = res.sent
                            ? (syncErr ??
                                'Test OTP sent to $target! Check your inbox/spam.')
                            : (res.error ?? syncErr ?? 'Failed to send test email.');
                      });
                    },
              child: Text(testing ? 'Testing...' : 'Save & Test'),
            ),
            ElevatedButton(
              onPressed: (saving || testing)
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      setDialogState(() => saving = true);
                      final syncErr = await state.updateEmailOtpSettings(
                        webhookUrl: webhookCtrl.text,
                        emailJsServiceId: serviceCtrl.text,
                        emailJsTemplateId: templateCtrl.text,
                        emailJsPublicKey: publicKeyCtrl.text,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            syncErr ?? 'Email OTP delivery settings saved!',
                          ),
                        ),
                      );
                    },
              child: Text(saving ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCsvExport(BuildContext context, AppState state) {
    String selectedType = 'Orders';
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final csv = selectedType == 'Orders'
              ? state.generateOrdersCsv()
              : state.generateInventoryCsv();
          return AlertDialog(
            title: const Text('Export Store Report (CSV)'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    children: ['Orders', 'Inventory']
                        .map(
                          (t) => ChoiceChip(
                            label: Text('$t CSV'),
                            selected: selectedType == t,
                            onSelected: (_) =>
                                setModalState(() => selectedType = t),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 180,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.storeTokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        csv,
                        style: const TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: csv));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$selectedType CSV copied!')),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Copy CSV'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openWalletHistorySheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer<AppState>(
        builder: (ctx, s, _) {
          final tokens = ctx.storeTokens;
          final txList = s.userWalletTransactions;
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.62,
            minChildSize: 0.4,
            maxChildSize: 0.88,
            builder: (ctx, scrollCtrl) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'SnapMart Wallet',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          s.formatPrice(s.userWalletBalance),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Refunds from returns & cancellations credit here instantly. Use up to 100% at checkout.',
                    style: TextStyle(fontSize: 12, color: tokens.textMuted),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Transaction History',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: txList.isEmpty
                        ? Center(
                            child: Text(
                              'No wallet transactions yet.',
                              style: TextStyle(color: tokens.textMuted),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            itemCount: txList.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final tx = txList[i];
                              final color = tx.isCredit
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFEF4444);
                              return ListTile(
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                leading: CircleAvatar(
                                  backgroundColor: color.withValues(alpha: 0.14),
                                  child: Icon(
                                    tx.isCredit
                                        ? Icons.arrow_downward_rounded
                                        : Icons.arrow_upward_rounded,
                                    color: color,
                                    size: 18,
                                  ),
                                ),
                                title: Text(
                                  tx.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  DateFormat('MMM d, yyyy • h:mm a')
                                      .format(tx.createdAt),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: tokens.textMuted,
                                  ),
                                ),
                                trailing: Text(
                                  '${tx.isCredit ? '+' : '-'}${s.formatPrice(tx.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13.5,
                                    color: color,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final tokens = context.storeTokens;

    if (user == null) return const SizedBox.shrink();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          // Profile Hero Card (keep blur off inside scrolling ListView so
          // Android Impeller never collides with floating nav bar glass).
          GlassContainer(
            enableBlur: false,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _pickAvatar(state, user),
                  child: Stack(
                    children: [
                      _UserAvatarCircle(user: user, tokens: tokens),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: tokens.surfaceCard,
                            shape: BoxShape.circle,
                            border: Border.all(color: tokens.borderColor),
                          ),
                          child: const Icon(Icons.camera_alt_rounded, size: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.secondaryAccent.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              user.isAdmin ? 'ADMIN' : 'SHOPPER',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: tokens.secondaryAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        user.email,
                        style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                      ),
                      if (user.phone.isNotEmpty)
                        Text(
                          user.phone,
                          style: TextStyle(fontSize: 12, color: tokens.textMuted),
                        ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Edit Profile',
                  onPressed: () => _editProfileModal(state, user),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!user.isAdmin) ...[
            ThemeSurfaceCard(
              padding: const EdgeInsets.all(14),
              onTap: () => _openWalletHistorySheet(context, state),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Color(0xFF10B981),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SnapMart Wallet • ${state.formatPrice(user.walletBalance)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.walletTransactions.isEmpty
                              ? 'Instant refunds on returns • Tap to view history'
                              : '${user.walletTransactions.length} transaction(s) • Tap to view history',
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ThemeSurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tokens.ratingBadgeColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.stars_rounded,
                      color: tokens.ratingBadgeColor,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SnapMart Rewards • ${user.rewardPoints} pts',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Worth ${state.formatPrice(user.rewardPoints * AppState.rewardPointValueInr)} • Earn 1 pt per ₹100 on delivered orders',
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Working Appearance & Theme Settings
          const _SectionTitle('Appearance & Theme Studio'),
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (toggleCtx) {
                    final visualDark =
                        Theme.of(toggleCtx).brightness == Brightness.dark;
                    return SquashSwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          visualDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          key: ValueKey(visualDark),
                        ),
                      ),
                      title: const Text(
                        'Dark Mode',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.centerLeft,
                          children: [...previous, ?current],
                        ),
                        child: Text(
                          visualDark
                              ? 'Sleek dark surface active'
                              : 'Clean light mode active',
                          key: ValueKey(visualDark),
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                      value: state.isDarkMode,
                      onChanged: (v) => ThemeRevealScope.toggleWithReveal(
                        originContext: toggleCtx,
                        toggleTheme: () => state.toggleDarkMode(v),
                      ),
                    );
                  },
                ),
                const Divider(),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.blur_on_rounded, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Glass Effect (Liquid Glass)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    Text(
                      state.glassLevel.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: tokens.buyActionColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  state.glassLevel.subtitle,
                  style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: GlassLevel.values
                      .map(
                        (level) => ChoiceChip(
                          label: Text(level.label),
                          selected: state.glassLevel == level,
                          onSelected: (_) => state.setGlassLevel(level),
                        ),
                      )
                      .toList(),
                ),
                const Divider(height: 24),
                const SizedBox(height: 2),
                const Text(
                  'Active Store Theme',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 8),
                RadioGroup<StoreThemeStyle>(
                  groupValue: state.themeStyle,
                  onChanged: (s) {
                    if (s != null) state.setThemeStyle(s);
                  },
                  child: Column(
                    children: StoreThemeStyle.values
                        .map(
                          (style) => RadioListTile<StoreThemeStyle>(
                            contentPadding: EdgeInsets.zero,
                            value: style,
                            title: Text(
                              style.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: Text(
                              style.subtitle,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            secondary: style.previewGradient != null
                                ? Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: style.previewGradient,
                                      border: Border.all(
                                        color: context.storeTokens.borderColor,
                                        width: 1,
                                      ),
                                    ),
                                  )
                                : CircleAvatar(
                                    radius: 13,
                                    backgroundColor: style.previewPrimary,
                                  ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Notifications & Preferences
          const _SectionTitle('Notifications & Preferences'),
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SquashSwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Live Order Push Notifications'),
                  subtitle: const Text(
                    'Notify when packed, shipped, or delivered',
                  ),
                  value: user.pushOrderUpdates,
                  onChanged: (v) => state.updateUserProfile(
                    user.copyWith(pushOrderUpdates: v),
                  ),
                ),
                SquashSwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.local_offer_outlined),
                  title: const Text('Flash Drop & Promo Alerts'),
                  value: user.promoAlerts,
                  onChanged: (v) => state.updateUserProfile(
                    user.copyWith(promoAlerts: v),
                  ),
                ),
                SquashSwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.receipt_long_outlined),
                  title: const Text('Email Order Receipts'),
                  value: user.emailReceipts,
                  onChanged: (v) => state.updateUserProfile(
                    user.copyWith(emailReceipts: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Admin-specific Storefront Config OR User Saved Addresses
          if (user.isAdmin) ...[
            const _SectionTitle('Admin Store Operations'),
            ThemeSurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text('Store Name: ${state.storeName}'),
                    subtitle: Text(
                      '${state.returnWindowDays}d returns • Payouts: ${state.payoutDayName} • Free ship over ${state.formatPrice(state.freeShippingThreshold)}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _editStoreConfigModal(state),
                  ),
                  const Divider(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.mark_email_read_outlined),
                    title: const Text('Email OTP Delivery (2FA)'),
                    subtitle: Text(
                      state.isEmailOtpConfigured
                          ? (state.emailOtpWebhookUrl.isNotEmpty
                              ? 'Connected via Google Apps Script'
                              : 'Connected via EmailJS')
                          : 'Not configured • Tap to connect free Gmail / EmailJS',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _editEmailOtpModal(state),
                  ),
                  const Divider(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Real Push Notifications (FCM)'),
                    subtitle: Text(
                      state.isPushWorkerConfigured
                          ? 'Connected • ${state.pushWorkerUrl}'
                          : 'Not configured • Tap to connect free Cloudflare Worker',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _editPushWorkerModal(state),
                  ),
                  const Divider(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.download_rounded),
                    title: const Text('Export Store Report (CSV)'),
                    subtitle: const Text(
                      'Copy Orders or Inventory report as CSV',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openCsvExport(context, state),
                  ),
                  if (!state.isNativeInrMigrated) ...[
                    const Divider(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.currency_rupee_rounded,
                        color: Color(0xFF10B981),
                      ),
                      title: const Text('Convert Legacy USD → INR (×84)'),
                      subtitle: const Text(
                        'One-time tool to multiply existing Firestore prices to ₹',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Convert Existing Data to INR?'),
                            content: const Text(
                              'This multiplies existing products, promos, orders, wallet balances & shipping threshold by 84 once, and marks your store as native INR.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Convert Now'),
                              ),
                            ],
                          ),
                        );
                        if (confirm != true || !context.mounted) return;
                        final messenger = ScaffoldMessenger.of(context);
                        final err = await state.migrateLegacyUsdToInr();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              err ??
                                  'All store prices converted to native INR (₹)!',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ] else ...[
            Row(
              children: [
                const Expanded(
                  child: _SectionTitle('Saved Delivery Addresses'),
                ),
                TextButton.icon(
                  onPressed: () => _addOrEditAddressModal(state, user),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            ThemeSurfaceCard(
              padding: const EdgeInsets.all(14),
              child: user.addresses.isEmpty
                  ? const Text('No saved addresses yet.')
                  : Column(
                      children: user.addresses
                          .map(
                            (a) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                a.isDefault
                                    ? Icons.check_circle_rounded
                                    : Icons.location_on_outlined,
                                color: a.isDefault
                                    ? const Color(0xFF10B981)
                                    : tokens.textMuted,
                              ),
                              title: Text(
                                '${a.label}${a.isDefault ? ' (Default)' : ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(a.formatted),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!a.isDefault)
                                    TextButton(
                                      onPressed: () =>
                                          state.setDefaultAddress(a.id),
                                      child: const Text('Default'),
                                    ),
                                  IconButton(
                                    tooltip: 'Edit Address',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    onPressed: () => _addOrEditAddressModal(
                                      state,
                                      user,
                                      existing: a,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 19,
                                    ),
                                    onPressed: () => state.removeAddress(a.id),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            const SizedBox(height: 16),
          ],

          // Security & Account Actions
          const _SectionTitle('Security & Account'),
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SquashSwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.security_rounded),
                  title: const Text('Two-Factor Authentication (2FA)'),
                  subtitle: const Text('Extra verification at checkout & login'),
                  value: user.twoFactorEnabled,
                  onChanged: (v) => state.updateUserProfile(
                    user.copyWith(twoFactorEnabled: v),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_reset_rounded),
                  title: const Text('Change Password'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _changePasswordModal(state),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.share_rounded),
                  title: Text('Share ${state.storeName} App'),
                  subtitle: const Text(
                    'Send the download website link to friends',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final shareUrl = state.appShareUrl;
                    final shareText =
                        'Download ${state.storeName} to shop, place orders with 2FA checkout, and track deliveries live!\n$shareUrl';
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await SharePlus.instance.share(
                        ShareParams(
                          text: shareText,
                          subject: 'Download ${state.storeName}',
                        ),
                      );
                    } catch (_) {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('App download link copied!'),
                        ),
                      );
                    }
                  },
                ),
                if (widget.onOpenSupport != null) ...[
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.support_agent_rounded),
                    title: const Text('24/7 Customer Support'),
                    subtitle: const Text('AI Assistant & Live Specialist Chat'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: widget.onOpenSupport,
                  ),
                ],
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: Color(0xFFEF4444),
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Sign Out?'),
                        content: const Text(
                          'Are you sure you want to sign out of your SnapMart account?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEF4444),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Sign Out'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await state.signOut();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
          color: context.storeTokens.textMuted,
        ),
      ),
    );
  }
}

class _UserAvatarCircle extends StatelessWidget {
  const _UserAvatarCircle({required this.user, required this.tokens});

  final AppUser user;
  final StoreThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final photo = user.photoUrl.trim();
    if (photo.startsWith('data:image')) {
      try {
        final b64 = photo.split(',').last;
        return CircleAvatar(
          radius: 30,
          backgroundImage: MemoryImage(base64Decode(b64)),
        );
      } catch (_) {}
    } else if (photo.startsWith('http')) {
      return CircleAvatar(
        radius: 30,
        backgroundImage: NetworkImage(photo),
      );
    }

    return CircleAvatar(
      radius: 30,
      backgroundColor: tokens.buyActionColor,
      child: Text(
        user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: tokens.buyActionForeground,
        ),
      ),
    );
  }
}
