import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  // Email ticket form
  final _emailFormKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _ticketBodyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _subjectCtrl.dispose();
    _ticketBodyCtrl.dispose();
    super.dispose();
  }

  void _sendChat(String text) {
    if (text.trim().isEmpty) return;
    context.read<AppState>().sendSupportMessage(text);
    _msgCtrl.clear();
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('24/7 Customer Support'),
            Text(
              'AI Assistant • Live Specialist • Call • Email',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(icon: Icon(Icons.smart_toy_outlined), text: 'AI & Live Chat'),
            Tab(icon: Icon(Icons.call_outlined), text: 'Call'),
            Tab(icon: Icon(Icons.email_outlined), text: 'Email Ticket'),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          TabBarView(
            controller: _tabs,
            children: [
          // Tab 1: AI Chatbot + Live Chat escalation
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: GlassContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 10,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.liveAgentJoined
                              ? 'Connected to Maya • Live Specialist'
                              : 'SnapMart AI Online • Instant answers',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!state.liveAgentJoined)
                        TextButton(
                          onPressed: state.connectLiveAgent,
                          child: const Text('Talk to Human'),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  itemCount: state.supportMessages.length,
                  itemBuilder: (_, i) {
                    final m = state.supportMessages[i];
                    return Align(
                      alignment: m.isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 320),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: m.isUser
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.senderLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: tokens.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: m.isUser
                                    ? tokens.buyActionColor
                                    : tokens.surfaceCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: tokens.borderColor,
                                  width: tokens.borderWidth,
                                ),
                              ),
                              child: Text(
                                m.text,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: m.isUser
                                      ? tokens.buyActionForeground
                                      : tokens.textPrimary,
                                ),
                              ),
                            ),
                            if (m.quickReplies.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: m.quickReplies
                                    .map(
                                      (q) => ActionChip(
                                        label: Text(
                                          q,
                                          style: const TextStyle(fontSize: 11.5),
                                        ),
                                        onPressed: () => _sendChat(q),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _msgCtrl,
                          onSubmitted: _sendChat,
                          decoration: const InputDecoration(
                            hintText: 'Ask about orders, returns, promos...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () => _sendChat(_msgCtrl.text),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Tab 2: 24/7 Call Support
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ThemeSurfaceCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.phone_in_talk_rounded,
                            color: Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Priority Phone Concierge',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                'Current wait time: < 45 seconds • 24/7',
                                style: TextStyle(
                                  color: Color(0xFF10B981),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Toll-Free Hotline: +1 (800) 555-SNAP'),
                    const SizedBox(height: 14),
                    BuyPrimaryButton(
                      label: 'Request Instant Callback',
                      icon: Icons.call_made_rounded,
                      onPressed: () {
                        state.submitSupportTicket(
                          channel: 'Phone Callback',
                          subject: 'Immediate callback requested',
                          message:
                              'Call ${state.currentUser?.phone ?? 'account phone'}',
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Callback queued! A specialist will ring you within 60 seconds.',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tab 3: Email Support Ticket
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ThemeSurfaceCard(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _emailFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Email Support Ticket',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _subjectCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Subject',
                          hintText: 'Order issue, billing, or sizing inquiry',
                        ),
                        validator: (v) =>
                            Validators.requiredField(v, 'Subject'),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _ticketBodyCtrl,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Describe how we can help',
                        ),
                        validator: (v) {
                          final req = Validators.requiredField(v, 'Message');
                          if (req != null) return req;
                          if (v!.trim().length < 10) {
                            return 'Please include at least 10 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      BuyPrimaryButton(
                        label: 'Send Email Ticket',
                        icon: Icons.email_outlined,
                        onPressed: () {
                          if (!(_emailFormKey.currentState?.validate() ??
                              false)) {
                            return;
                          }
                          state.submitSupportTicket(
                            channel: 'Email',
                            subject: _subjectCtrl.text,
                            message: _ticketBodyCtrl.text,
                          );
                          _subjectCtrl.clear();
                          _ticketBodyCtrl.clear();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Ticket submitted to support@snapmart.app'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              if (state.supportTickets.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Your Support Tickets',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
                const SizedBox(height: 8),
                ...state.supportTickets.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ThemeSurfaceCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${t.id} • ${t.channel}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          Text(t.subject),
                          Text(
                            t.status,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF10B981),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (t.adminReply.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Specialist Reply: ${t.adminReply}',
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      ],
      ),
    );
  }
}
