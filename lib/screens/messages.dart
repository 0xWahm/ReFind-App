import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _query = TextEditingController();
  bool _unreadOnly = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final q = _query.text.trim().toLowerCase();
          final list = store.conversations.where((c) {
            if (_unreadOnly && c.unread == 0) return false;
            if (q.isEmpty) return true;
            return '${c.name} ${c.subtitle} ${c.preview}'
                .toLowerCase()
                .contains(q);
          }).toList();

          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  const AppHeader('Messages'),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        TextField(
                          controller: _query,
                          onChanged: (_) => setState(() {}),
                          style: sans(15),
                          decoration: fieldDecoration(
                            hint: 'Search conversations',
                            suffix: const Icon(Icons.search,
                                color: C.muted, size: 22),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            FilterPill(
                              label: 'All messages',
                              selected: !_unreadOnly,
                              onTap: () => setState(() => _unreadOnly = false),
                            ),
                            const SizedBox(width: 8),
                            FilterPill(
                              label: 'Unread (${store.unreadConversations})',
                              selected: _unreadOnly,
                              onTap: () => setState(() => _unreadOnly = true),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (list.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 36),
                            child: Center(
                              child: Text('No conversations found.',
                                  style: sans(14, color: C.muted)),
                            ),
                          ),
                        for (var i = 0; i < list.length; i++)
                          _ConversationRow(
                            conversation: list[i],
                            last: i == list.length - 1,
                          ),
                        const SizedBox(height: 20),
                        const NoteCard(
                          icon: Icons.shield_outlined,
                          text: 'Stay safe. Keep conversations in ReFind and '
                              'never share sensitive personal information',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({required this.conversation, required this.last});

  final Conversation conversation;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    return InkWell(
      onTap: () => openChat(context, c),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: C.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Avatar(c.initials, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(c.name,
                            style: sans(15, weight: FontWeight.w700)),
                      ),
                      Text(c.lastTime, style: sans(11.5, color: C.muted)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(c.subtitle, style: sans(12, color: C.muted)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(
                            13,
                            weight: c.unread > 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: c.unread > 0 ? C.ink : C.muted,
                          ),
                        ),
                      ),
                      if (c.unread > 0)
                        Container(
                          width: 20,
                          height: 20,
                          margin: const EdgeInsets.only(left: 8),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: C.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Text('${c.unread}',
                              style: sans(11,
                                  weight: FontWeight.w700,
                                  color: Colors.white)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
