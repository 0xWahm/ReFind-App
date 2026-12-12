import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'welcome.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _leave(BuildContext context) {
    tabIndex.value = 0;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _signOut(BuildContext context) async {
    await AuthService.signOut();
    if (context.mounted) _leave(context);
  }

  Future<void> _changePassword(BuildContext context) async {
    try {
      await AuthService.resetPassword(store.userEmail);
      if (context.mounted) {
        showMessage(
            context, 'We sent a password reset link to ${store.userEmail}');
      }
    } catch (e) {
      if (context.mounted) showMessage(context, AuthService.message(e));
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.bg,
        title: Text('Delete your account?', style: serif(22)),
        content: Text(
            'Your reports and profile will be deleted. This cannot be undone.',
            style: sans(14, color: C.muted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: sans(14, color: C.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Delete', style: sans(14, color: C.danger))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await store.deleteAccount();
      if (context.mounted) _leave(context);
    } catch (_) {
      if (context.mounted) {
        showMessage(context, 'Please sign in again, then try again.');
      }
    }
  }

  void _info(BuildContext context, String title, String text) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.bg,
        title: Text(title, style: serif(22)),
        content: Text(text, style: sans(14, color: C.muted, height: 1.45)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Close', style: sans(14, color: C.primary))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                const AppHeader('Settings & Privacy'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      const NoteCard(
                        icon: Icons.shield_outlined,
                        title: "You're in control.",
                        text:
                            'Choose what you share and how you hear from ReFind.',
                      ),
                      const _Section('NOTIFICATIONS'),
                      _Card([
                        _Toggle(
                            'Possible match alerts',
                            'When a find looks like your lost item',
                            'matchAlerts'),
                        _Toggle(
                            'New messages',
                            'Replies and photos from reporters',
                            'messageAlerts'),
                        _Toggle('Report updates',
                            "Changes to your report's status", 'updateAlerts',
                            last: true),
                      ]),
                      const _Section('PRIVACY & LOCATION'),
                      _Card([
                        _Toggle(
                            'Approximate location',
                            'Use your area to show nearby reports',
                            'approxLocation'),
                        _Toggle('Show email on profile',
                            'Your email stays hidden when off', 'showEmail'),
                        _Toggle(
                            'Read receipts',
                            'Let people see when you\'ve read a message',
                            'readReceipts',
                            last: true),
                      ]),
                      const _Section('ACCOUNT'),
                      _Card([
                        _Row(Icons.lock_outline, 'Change password', null,
                            () => _changePassword(context)),
                        _Row(Icons.person_outline, 'Connected accounts',
                            'Email · ${store.userEmail}', null),
                        _Row(
                            Icons.download_outlined,
                            'Download my data',
                            null,
                            () => showMessage(context,
                                'Data export is not available in this version.'),
                            last: true),
                      ]),
                      const _Section('HELP & LEGAL'),
                      _Card([
                        _Row(
                            Icons.help_outline,
                            'Help & safety',
                            null,
                            () => _info(context, 'Help & safety',
                                'Meet in a public place, confirm ownership before a handover, and keep conversations inside ReFind. Never share sensitive personal information.')),
                        _Row(
                            Icons.description_outlined,
                            'Terms & Privacy Policy',
                            null,
                            () => _info(context, 'Terms & Privacy Policy',
                                'ReFind stores your name, email, reports and messages to help reunite people with lost items. You can delete your account at any time.'),
                            last: true),
                      ]),
                      const SizedBox(height: 20),
                      LightButton(
                        label: 'Sign out',
                        icon: Icons.logout,
                        height: 52,
                        onPressed: () => _signOut(context),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton(
                          onPressed: () => _deleteAccount(context),
                          child: Text('Delete my account',
                              style: sans(13, color: C.muted)),
                        ),
                      ),
                      Center(
                        child: Text('ReFind · Version 1.0.0',
                            style: sans(12, color: C.hint)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 22, 0, 10),
        child: Text(label,
            style: sans(12.5,
                weight: FontWeight.w700, color: C.primary, spacing: 0.6)),
      );
}

class _Card extends StatelessWidget {
  const _Card(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        decoration: cardBox(radius: 20),
        child: Column(children: children),
      );
}

BoxDecoration _divider(bool last) => BoxDecoration(
      border: last ? null : const Border(bottom: BorderSide(color: C.border)),
    );

class _Toggle extends StatelessWidget {
  const _Toggle(this.title, this.subtitle, this.settingKey,
      {this.last = false});
  final String title;
  final String subtitle;
  final String settingKey;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        decoration: _divider(last),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: sans(15, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: sans(12.5, color: C.muted)),
                ],
              ),
            ),
            Switch(
              value: store.setting(settingKey),
              onChanged: (v) => store.setSetting(settingKey, v),
              activeThumbColor: Colors.white,
              activeTrackColor: C.primary,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: C.tan,
            ),
          ],
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.title, this.subtitle, this.onTap,
      {this.last = false});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _divider(last),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: C.tanSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: C.muted),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: sans(15, weight: FontWeight.w600)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: sans(12.5, color: C.muted)),
                    ],
                  ],
                ),
              ),
              if (onTap != null) const Icon(Icons.chevron_right, color: C.hint),
            ],
          ),
        ),
      );
}
