import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class AdminGrowthScreen extends StatefulWidget {
  const AdminGrowthScreen({super.key});

  @override
  State<AdminGrowthScreen> createState() => _AdminGrowthScreenState();
}

class _AdminGrowthScreenState extends State<AdminGrowthScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final openTickets =
        state.supportTickets.where((t) => t.status != 'Resolved').length;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Growth, CMS & Support',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
          ),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Promos (${state.promos.length})'),
              Tab(text: 'Banners (${state.banners.length})'),
              Tab(text: 'Support ($openTickets)'),
              Tab(text: 'Users (${state.allUsers.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: const [
                _PromosTab(),
                _BannersTab(),
                _SupportDeskTab(),
                _UsersAccessTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== 1. PROMOS & FLASH DEALS ====================

class _PromosTab extends StatelessWidget {
  const _PromosTab();

  Future<void> _openPromoEditor(
    BuildContext context,
    AppState state, {
    PromoCodeModel? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final titleCtrl = TextEditingController(
      text: existing?.title ?? 'Weekend Flash Sale',
    );
    final valueCtrl = TextEditingController(
      text: existing != null ? existing.value.toStringAsFixed(0) : '15',
    );
    final minOrderCtrl = TextEditingController(
      text: existing != null ? existing.minOrderAmount.toStringAsFixed(0) : '0',
    );
    final hoursCtrl = TextEditingController(
      text: existing != null
          ? existing.expiresAt
                .difference(DateTime.now())
                .inHours
                .clamp(1, 720)
                .toString()
          : '48',
    );
    var type = existing?.discountType ?? PromoDiscountType.percent;
    var isFlash = existing?.isFlashBanner ?? true;
    var isActive = existing?.isActive ?? true;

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
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Create Promo Code' : 'Edit Promo Code',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Promo Code (e.g. FLASH25)',
                    ),
                    validator: (v) {
                      final req = Validators.requiredField(v, 'Promo code');
                      if (req != null) return req;
                      if (v!.trim().length < 3) return 'At least 3 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Campaign Title',
                    ),
                    validator: (v) =>
                        Validators.requiredField(v, 'Campaign Title'),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Percentage (%)'),
                        selected: type == PromoDiscountType.percent,
                        onSelected: (_) {
                          setModalState(() => type = PromoDiscountType.percent);
                          if (valueCtrl.text.trim().isNotEmpty) {
                            formKey.currentState?.validate();
                          }
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Fixed Amount (USD base)'),
                        selected: type == PromoDiscountType.fixed,
                        onSelected: (_) {
                          setModalState(() => type = PromoDiscountType.fixed);
                          if (valueCtrl.text.trim().isNotEmpty) {
                            formKey.currentState?.validate();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: valueCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: type == PromoDiscountType.percent
                                ? 'Discount (%)'
                                : 'Discount (USD base)',
                            helperText: type == PromoDiscountType.percent
                                ? 'Max 100%'
                                : 'Auto-converted to ₹ (×84)',
                          ),
                          validator: (v) {
                            final base = Validators.positivePrice(
                              v,
                              label: 'Discount',
                            );
                            if (base != null) return base;
                            if (type == PromoDiscountType.percent) {
                              final parsed = double.tryParse(v!.trim()) ?? 0;
                              if (parsed > 100) {
                                return 'Max 100% allowed';
                              }
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: minOrderCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Min Order (USD base)',
                            helperText: 'Shown in ₹ (×84)',
                          ),
                          validator: (v) => Validators.nonNegativeInt(
                            v,
                            label: 'Min order',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: hoursCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Valid Duration (hours)',
                    ),
                    validator: (v) =>
                        Validators.positivePrice(v, label: 'Duration'),
                  ),
                  SquashSwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show in Shopper Home Flash Banner'),
                    value: isFlash,
                    onChanged: (v) => setModalState(() => isFlash = v),
                  ),
                  SquashSwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active Now'),
                    value: isActive,
                    onChanged: (v) => setModalState(() => isActive = v),
                  ),
                  const SizedBox(height: 10),
                  BuyPrimaryButton(
                    label: existing == null ? 'Publish Promo' : 'Save Promo',
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final hrs = int.tryParse(hoursCtrl.text.trim()) ?? 48;
                      final promo = PromoCodeModel(
                        id: existing?.id ??
                            'promo-${const Uuid().v4().substring(0, 6)}',
                        code: codeCtrl.text.trim().toUpperCase(),
                        title: titleCtrl.text.trim(),
                        discountType: type,
                        value: double.parse(valueCtrl.text.trim()),
                        minOrderAmount: double.parse(minOrderCtrl.text.trim()),
                        expiresAt: DateTime.now().add(Duration(hours: hrs)),
                        createdAt: existing?.createdAt ?? DateTime.now(),
                        isActive: isActive,
                        isFlashBanner: isFlash,
                        usageCount: existing?.usageCount ?? 0,
                      );
                      await state.upsertPromo(promo);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Live Promo Codes & Flash Deals',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
              ),
            ),
            BuyPrimaryButton(
              label: 'New Promo',
              icon: Icons.add_rounded,
              compact: true,
              onPressed: () => _openPromoEditor(context, state),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (state.promos.isEmpty)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(Icons.local_offer_outlined, size: 40, color: tokens.textMuted),
                const SizedBox(height: 8),
                const Text(
                  'No promo codes yet',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Create a promo code to enable discounts in Checkout and the Home Flash Banner.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: tokens.textMuted),
                ),
              ],
            ),
          )
        else
          ...state.promos.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ThemeSurfaceCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.buyActionColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            p.code,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: tokens.buyActionForeground,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            p.title,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        SquashSwitch(
                          value: p.isActive,
                          onChanged: (v) => state.togglePromoActive(p.id, v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${p.discountType == PromoDiscountType.percent ? '${p.value.toStringAsFixed(0)}% OFF' : '${state.formatPrice(p.value)} OFF'}'
                      ' • Min ${state.formatPrice(p.minOrderAmount)}'
                      ' • Used ${p.usageCount}x'
                      ' • Expires ${DateFormat.MMMd().add_jm().format(p.expiresAt)}',
                      style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (p.isFlashBanner)
                          const Chip(
                            label: Text('Flash Banner', style: TextStyle(fontSize: 11)),
                          ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          onPressed: () =>
                              _openPromoEditor(context, state, existing: p),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Color(0xFFEF4444),
                            size: 19,
                          ),
                          onPressed: () => state.deletePromo(p.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ==================== 2. HERO BANNERS CMS ====================

class _BannersTab extends StatelessWidget {
  const _BannersTab();

  Future<void> _openBannerEditor(
    BuildContext context,
    AppState state, {
    HeroBannerModel? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final badgeCtrl = TextEditingController(text: existing?.badge ?? 'NEW DROP');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final imgCtrl = TextEditingController(
      text: existing?.imageUrl ??
          'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=900&q=80',
    );
    String targetCat = existing?.targetCategory ?? 'All';
    String? targetProdId = existing?.targetProductId;
    bool isActive = existing?.isActive ?? true;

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
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Create Hero Banner' : 'Edit Hero Banner',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: badgeCtrl,
                    decoration: const InputDecoration(labelText: 'Badge Tag'),
                    validator: (v) => Validators.requiredField(v, 'Badge'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Headline'),
                    validator: (v) => Validators.requiredField(v, 'Headline'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: subCtrl,
                    decoration: const InputDecoration(labelText: 'Subtitle'),
                    validator: (v) => Validators.requiredField(v, 'Subtitle'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: imgCtrl,
                    decoration: const InputDecoration(labelText: 'Image URL'),
                    validator: (v) => Validators.requiredField(v, 'Image URL'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: state.categories.contains(targetCat)
                        ? targetCat
                        : 'All',
                    decoration: const InputDecoration(
                      labelText: 'Target Category',
                    ),
                    items: state.categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => targetCat = v);
                    },
                  ),
                  if (state.products.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: state.products.any((p) => p.id == targetProdId)
                          ? targetProdId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Optional Linked Product',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('None (Filter by Category)'),
                        ),
                        ...state.products.map(
                          (p) => DropdownMenuItem<String?>(
                            value: p.id,
                            child: Text(
                              p.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setModalState(() => targetProdId = v),
                    ),
                  ],
                  SquashSwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Visible on Shopper Home'),
                    value: isActive,
                    onChanged: (v) => setModalState(() => isActive = v),
                  ),
                  const SizedBox(height: 10),
                  BuyPrimaryButton(
                    label: existing == null ? 'Publish Banner' : 'Save Banner',
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final banner = HeroBannerModel(
                        id: existing?.id ??
                            'ban-${const Uuid().v4().substring(0, 6)}',
                        badge: badgeCtrl.text.trim(),
                        title: titleCtrl.text.trim(),
                        subtitle: subCtrl.text.trim(),
                        imageUrl: imgCtrl.text.trim(),
                        targetCategory: targetCat,
                        targetProductId: targetProdId,
                        orderIndex: existing?.orderIndex ?? state.banners.length,
                        isActive: isActive,
                      );
                      await state.upsertBanner(banner);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Home Hero Carousel CMS',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
              ),
            ),
            BuyPrimaryButton(
              label: 'Add Banner',
              icon: Icons.add_photo_alternate_outlined,
              compact: true,
              onPressed: () => _openBannerEditor(context, state),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (state.banners.isEmpty)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(20),
            child: Text(
              'No custom Hero Banners yet. Shopper Home uses featured products until you add custom banners here.',
              style: TextStyle(color: tokens.textMuted),
            ),
          )
        else
          ...state.banners.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ThemeSurfaceCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        b.imageUrl,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 64,
                          height: 64,
                          color: tokens.surfaceSubtle,
                          child: const Icon(Icons.image_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${b.badge} • ${b.title}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            b.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textMuted,
                            ),
                          ),
                          Text(
                            'Target: ${b.targetCategory} • ${b.isActive ? 'Active' : 'Hidden'}',
                            style: TextStyle(
                              fontSize: 11,
                              color: tokens.secondaryAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                          onPressed: () => state.moveBannerOrder(b.id, -1),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                          onPressed: () => state.moveBannerOrder(b.id, 1),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 19),
                      onPressed: () =>
                          _openBannerEditor(context, state, existing: b),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Color(0xFFEF4444),
                        size: 19,
                      ),
                      onPressed: () => state.deleteBanner(b.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ==================== 3. ADMIN SUPPORT DESK (TICKETS + LIVE CHAT) ====================

class _SupportDeskTab extends StatelessWidget {
  const _SupportDeskTab();

  Future<void> _openTicketReply(
    BuildContext context,
    AppState state,
    SupportTicket ticket,
  ) async {
    final replyCtrl = TextEditingController(text: ticket.adminReply);
    String status = ticket.status;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('${ticket.id} • ${ticket.channel}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ticket.userName} (${ticket.userEmail})',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  ticket.subject,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(ticket.message),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: ['Open', 'In Progress', 'Resolved'].contains(status)
                      ? status
                      : 'Open',
                  decoration: const InputDecoration(labelText: 'Ticket Status'),
                  items: const [
                    DropdownMenuItem(value: 'Open', child: Text('Open')),
                    DropdownMenuItem(
                      value: 'In Progress',
                      child: Text('In Progress'),
                    ),
                    DropdownMenuItem(value: 'Resolved', child: Text('Resolved')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => status = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: replyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Admin Reply to Customer',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await state.replyToTicket(
                  ticketId: ticket.id,
                  status: status,
                  reply: replyCtrl.text,
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
              },
              child: const Text('Send Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLiveChatReply(
    BuildContext context,
    AppState state,
    String userId,
    List<SupportMessage> thread,
  ) async {
    final msgCtrl = TextEditingController();
    final customerName = thread.first.userName.isNotEmpty
        ? thread.first.userName
        : 'Shopper';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          6,
          16,
          MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: SizedBox(
          height: 380,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Live Chat • $customerName',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Consumer<AppState>(
                  builder: (_, s, _) {
                    final live = s.supportChatThreads[userId] ?? thread;
                    return ListView.builder(
                      itemCount: live.length,
                      itemBuilder: (_, i) {
                        final m = live[i];
                        return Align(
                          alignment: m.isUser
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: m.isUser
                                  ? s.themeStyle.previewBackground
                                        .withValues(alpha: 0.12)
                                  : context.storeTokens.buyActionColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${m.senderLabel}: ${m.text}',
                              style: TextStyle(
                                color: m.isUser
                                    ? context.storeTokens.textPrimary
                                    : context.storeTokens.buyActionForeground,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: msgCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Reply as Live Specialist...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () async {
                      if (msgCtrl.text.trim().isEmpty) return;
                      await state.adminReplySupportChat(
                        userId: userId,
                        userName: customerName,
                        text: msgCtrl.text,
                      );
                      msgCtrl.clear();
                    },
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final threads = state.supportChatThreads;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        const Text(
          'Customer Live Chats',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
        ),
        const SizedBox(height: 8),
        if (threads.isEmpty)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              'No live chat threads yet.',
              style: TextStyle(color: tokens.textMuted),
            ),
          )
        else
          ...threads.entries.map((entry) {
            final last = entry.value.last;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ThemeSurfaceCard(
                padding: const EdgeInsets.all(12),
                onTap: () => _openLiveChatReply(
                  context,
                  state,
                  entry.key,
                  entry.value,
                ),
                child: Row(
                  children: [
                    const CircleAvatar(child: Icon(Icons.chat_bubble_outline)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            last.userName.isNotEmpty
                                ? last.userName
                                : entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            last.text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'Reply',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        Text(
          'Support Tickets (${state.supportTickets.length})',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
        ),
        const SizedBox(height: 8),
        if (state.supportTickets.isEmpty)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              'No email or callback tickets submitted yet.',
              style: TextStyle(color: tokens.textMuted),
            ),
          )
        else
          ...state.supportTickets.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ThemeSurfaceCard(
                padding: const EdgeInsets.all(12),
                onTap: () => _openTicketReply(context, state, t),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${t.id} • ${t.channel}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Chip(
                          label: Text(
                            t.status,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      t.subject,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'From ${t.userName}: ${t.message}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: tokens.textMuted),
                    ),
                    if (t.adminReply.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Admin reply: ${t.adminReply}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF10B981),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ==================== 4. USERS & ACCESS + INVITE CODE ====================

class _UsersAccessTab extends StatelessWidget {
  const _UsersAccessTab();

  Future<void> _editInviteCode(BuildContext context, AppState state) async {
    final ctrl = TextEditingController(text: state.adminInviteCode);
    final key = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Admin Invite Code'),
        content: Form(
          key: key,
          child: TextFormField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'New Admin Invite Code',
              helperText: 'Required when registering a new Admin account',
            ),
            validator: Validators.adminInviteCode,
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
              await state.updateAdminInviteCode(ctrl.text);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                const SnackBar(content: Text('Admin invite code updated!')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        ThemeSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.key_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Admin Registration Invite Code',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      state.adminInviteCode,
                      style: TextStyle(
                        color: tokens.secondaryAccent,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: () => _editInviteCode(context, state),
                child: const Text('Rotate'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Registered Accounts (${state.allUsers.length})',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
        ),
        const SizedBox(height: 8),
        if (state.allUsers.isEmpty)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              'No user profiles loaded yet.',
              style: TextStyle(color: tokens.textMuted),
            ),
          )
        else
          ...state.allUsers.map((u) {
            final userOrders =
                state.orders.where((o) => o.userId == u.uid).toList();
            final spent = userOrders.fold<double>(0, (s, o) => s + o.total);
            final isSelf = state.currentUser?.uid == u.uid;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ThemeSurfaceCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: tokens.surfaceSubtle,
                          child: Text(
                            u.name.isNotEmpty ? u.name[0].toUpperCase() : 'U',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${u.name}${isSelf ? ' (You)' : ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                u.email,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DropdownButton<AppRole>(
                          value: u.role,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(
                              value: AppRole.user,
                              child: Text('Shopper'),
                            ),
                            DropdownMenuItem(
                              value: AppRole.admin,
                              child: Text('Admin'),
                            ),
                          ],
                          onChanged: isSelf
                              ? null
                              : (r) {
                                  if (r != null) state.setUserRole(u.uid, r);
                                },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '${userOrders.length} orders • ${state.formatPrice(spent)} spent',
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                        const Spacer(),
                        if (!isSelf)
                          TextButton.icon(
                            onPressed: () =>
                                state.setUserDisabled(u.uid, !u.isDisabled),
                            icon: Icon(
                              u.isDisabled
                                  ? Icons.check_circle_outline
                                  : Icons.block_rounded,
                              size: 16,
                              color: u.isDisabled
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFEF4444),
                            ),
                            label: Text(
                              u.isDisabled ? 'Enable' : 'Disable',
                              style: TextStyle(
                                color: u.isDisabled
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
