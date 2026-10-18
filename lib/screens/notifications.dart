import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
// import '../widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotifType? _filter;

  static const _chips = <(String, NotifType?)>[
    ('All', null),
    ('Matches', NotifType.match),
    ('Messages', NotifType.message),
    ('Updates', NotifType.update),
  ];

  void _open(AppNotification n) {
    store.markRead(n);
    if (n.conversation != null) {
      final c = store.conversationByName(n.conversation!);
      if (c != null) openChat(context, c);
    } else if (n.openMatches) {
      final withMatches =
          store.mine.where((r) => r.matches.isNotEmpty).toList();
      if (withMatches.isNotEmpty) openMatches(context, withMatches.first);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final unread = store.unreadNotifications;
          final items = store.notifications
              .where((n) => _filter == null || n.type == _filter)
              .toList();
          final sections = <String>[];
          for (final n in items) {
            if (!sections.contains(n.section)) sections.add(n.section);
          }

          return SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
              children: [
                Text('Notifications', style: serif(30)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        unread == 0
                            ? 'You are all caught up'
                            : unread == 1
                                ? '1 unread update'
                                : '$unread unread updates',
                        style: sans(13.5, color: C.muted),
                      ),
                    ),
                    if (unread > 0)
                      GestureDetector(
                        onTap: store.markAllRead,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Text('Mark all as read',
                              style: sans(13,
                                  weight: FontWeight.w700, color: C.primary)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final chip in _chips) ...[
                        GestureDetector(
                          onTap: () => setState(() => _filter = chip.$2),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 9),
                            decoration: BoxDecoration(
                              color:
                                  _filter == chip.$2 ? C.primary : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color:
                                    _filter == chip.$2 ? C.primary : C.border,
                              ),
                            ),
                            child: Text(
                              chip.$1,
                              style: sans(
                                13,
                                weight: FontWeight.w600,
                                color:
                                    _filter == chip.$2 ? Colors.white : C.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Text('Nothing here yet.',
                          style: sans(14, color: C.muted)),
                    ),
                  ),
                for (final section in sections) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10, top: 4),
                    child: Text(
                      section,
                      style: sans(11.5,
                          weight: FontWeight.w600,
                          color: C.muted,
                          spacing: 0.8),
                    ),
                  ),
                  for (final n in items.where((n) => n.section == section)) ...[
                    _NotificationCard(
                      notification: n,
                      onTap: () => _open(n),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 8),
                ],
              ],
            ),
          );
        },
      );
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: n.unread ? C.note : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: C.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: C.tanSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(n.icon, size: 19, color: C.muted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title, style: sans(14, weight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(n.body, style: sans(12.5, color: C.muted, height: 1.4)),
                  const SizedBox(height: 6),
                  Text(n.time, style: sans(11.5, color: C.hint)),
                ],
              ),
            ),
            if (n.unread)
              Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.only(top: 4, left: 8),
                decoration: const BoxDecoration(
                  color: C.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
