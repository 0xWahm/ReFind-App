import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';

class SavedItemsScreen extends StatefulWidget {
  const SavedItemsScreen({super.key});

  @override
  State<SavedItemsScreen> createState() => _SavedItemsScreenState();
}

class _SavedItemsScreenState extends State<SavedItemsScreen> {
  final _query = TextEditingController();
  ReportType? _type; // null = all

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final all = store.savedReports;
          final q = _query.text.trim().toLowerCase();
          final list = all.where((r) {
            if (_type != null && r.type != _type) return false;
            return q.isEmpty ||
                '${r.title} ${r.category} ${r.place} ${r.code}'
                    .toLowerCase()
                    .contains(q);
          }).toList();

          return Scaffold(
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back, color: C.primary),
                      ),
                      Text('Saved Items',
                          style: sans(26, weight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Your saved items, all in one place .',
                      style: sans(14, color: C.muted)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _query,
                    onChanged: (_) => setState(() {}),
                    style: sans(15),
                    decoration: fieldDecoration(
                      hint: 'Search saved items',
                      prefix:
                          const Icon(Icons.search, color: C.muted, size: 22),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      FilterPill(
                          label: 'All',
                          selected: _type == null,
                          onTap: () => setState(() => _type = null)),
                      const SizedBox(width: 8),
                      FilterPill(
                          label: 'Lost',
                          selected: _type == ReportType.lost,
                          onTap: () => setState(() => _type = ReportType.lost)),
                      const SizedBox(width: 8),
                      FilterPill(
                          label: 'Found',
                          selected: _type == ReportType.found,
                          onTap: () =>
                              setState(() => _type = ReportType.found)),
                    ],
                  ),
                  if (all.isEmpty)
                    _empty(context)
                  else ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                              '${list.length} saved ${list.length == 1 ? 'item' : 'items'}',
                              style: sans(17, weight: FontWeight.w700)),
                        ),
                        Text('Recently saved ↓',
                            style: sans(13,
                                weight: FontWeight.w600, color: C.primary)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Text('No saved items found.',
                              style: sans(14, color: C.muted)),
                        ),
                      ),
                    for (final r in list) ...[
                      ReportRow(
                        r,
                        thumb: 92,
                        trailing: IconButton(
                          onPressed: () => store.toggleSaved(r),
                          icon: const Icon(Icons.bookmark, color: C.primary),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ),
            ),
          );
        },
      );

  Widget _empty(BuildContext context) => Column(
        children: [
          const SizedBox(height: 56),
          Container(
            width: 112,
            height: 112,
            decoration:
                const BoxDecoration(color: C.tanSoft, shape: BoxShape.circle),
            child: const Icon(Icons.bookmark_border, size: 54, color: C.primary),
          ),
          const SizedBox(height: 26),
          Text('No Saved Items Yet', style: sans(22, weight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(
            'See an item that looks familiar? Tap the\nbookmark to keep it here for later.',
            textAlign: TextAlign.center,
            style: sans(14, color: C.muted, height: 1.45),
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            label: 'Explore Items',
            onPressed: () => goToTab(context, 1),
          ),
        ],
      );
}
