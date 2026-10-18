import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';
import 'saved_items.dart';
import 'settings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final mine = store.mine;
          final active =
              mine.where((r) => r.status == ReportStatus.active).length;
          final resolved =
              mine.where((r) => r.status == ReportStatus.resolved).toList();
          final unread = store.unreadConversations;

          return SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Your profile', style: serif(30))),
                  ],
                ),
                const SizedBox(height: 18),
                Center(child: Avatar(store.userInitials, size: 84, bg: C.tan)),
                const SizedBox(height: 14),
                Center(
                  child: Text(store.userName,
                      style: sans(24, weight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(store.userEmail,
                      style: sans(13.5, color: C.muted)),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        size: 14, color: C.muted),
                    const SizedBox(width: 6),
                    Text('Joined ${store.joined}',
                        style: sans(12.5, color: C.muted)),
                  ],
                ),
                const SizedBox(height: 18),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: C.tan,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      _Stat('${mine.length}', 'Reports'),
                      _Stat('$active', 'Active'),
                      _Stat('${resolved.length}', 'Reunion'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: cardBox(radius: 20),
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.assignment_outlined,
                        title: 'My reports',
                        subtitle: 'Manage your lost and found reports',
                        onTap: () => goToTab(context, 2),
                      ),
                      _MenuRow(
                        icon: Icons.forum_outlined,
                        title: 'Messages',
                        subtitle: unread == 0
                            ? 'No unread messages'
                            : unread == 1
                                ? '1 conversation with unread messages'
                                : '$unread conversations with unread messages',
                        onTap: () => openMessages(context),
                      ),
                      _MenuRow(
                        icon: Icons.bookmark_border,
                        title: 'Saved items',
                        subtitle: 'Keep an eye on promising finds',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => const SavedItemsScreen()),
                        ),
                      ),
                      _MenuRow(
                        icon: Icons.shield_outlined,
                        title: 'Settings & Privacy',
                        subtitle: 'Your account, your preferences',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen()),
                        ),
                        last: true,
                      ),
                    ],
                  ),
                ),
                if (resolved.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _Moment(report: resolved.first),
                ],
              ],
            ),
          );
        },
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value, style: serif(26, weight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(label, style: sans(12.5, color: C.muted)),
          ],
        ),
      );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: C.border)),
          ),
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
                    Text(title, style: sans(14.5, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: sans(12, color: C.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: C.hint),
            ],
          ),
        ),
      );
}

class _Moment extends StatelessWidget {
  const _Moment({required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: C.note,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('A little moment worth keeping.', style: serif(18)),
            const SizedBox(height: 14),
            Row(
              children: [
                ReportPhoto(report, width: 76, height: 76, radius: 14),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StatusChip('Resolved'),
                      const SizedBox(height: 8),
                      Text(report.title,
                          style: sans(15, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(report.note ?? '',
                          style: sans(12.5, color: C.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}
