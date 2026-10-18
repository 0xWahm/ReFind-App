import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  ReportStatus _tab = ReportStatus.active;

  static const _labels = {
    ReportStatus.active: 'Active',
    ReportStatus.matched: 'Matched',
    ReportStatus.resolved: 'Resolved',
  };

  void _editSheet(Report report) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report.title, style: serif(22)),
              const SizedBox(height: 4),
              Text(report.code, style: sans(13, color: C.muted)),
              const SizedBox(height: 12),
              if (report.status != ReportStatus.resolved)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.check_circle_outline,
                      color: C.primary),
                  title: Text('Mark as resolved', style: sans(15)),
                  subtitle: Text('My item is safely back with me',
                      style: sans(12.5, color: C.muted)),
                  onTap: () {
                    Navigator.pop(ctx);
                    store.resolve(report);
                    showMessage(context, 'Report marked as resolved');
                  },
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(Icons.delete_outline, color: C.danger),
                title: Text('Delete report',
                    style: sans(15, color: C.danger)),
                onTap: () {
                  Navigator.pop(ctx);
                  store.delete(report);
                  showMessage(context, 'Report deleted');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final mine = store.mine;
          int count(ReportStatus s) => mine.where((r) => r.status == s).length;
          final shown = mine.where((r) => r.status == _tab).toList();

          return SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
              children: [
                Text('My reports', style: serif(30)),
                const SizedBox(height: 12),
                Text(
                  '${mine.length} reports. Each one a chance to reconnect.',
                  style: sans(13.5, color: C.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  '${count(ReportStatus.active)} active · '
                  '${count(ReportStatus.matched)} matched · '
                  '${count(ReportStatus.resolved)} resolved',
                  style: sans(13.5, color: C.muted),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    for (final s in ReportStatus.values)
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _tab = s),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: _tab == s ? C.primary : C.border,
                                  width: _tab == s ? 2 : 1,
                                ),
                              ),
                            ),
                            child: Text(
                              '${_labels[s]} (${count(s)})',
                              textAlign: TextAlign.center,
                              style: sans(
                                13.5,
                                weight: _tab == s
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _tab == s ? C.ink : C.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Text('No ${_labels[_tab]!.toLowerCase()} reports.',
                          style: sans(14, color: C.muted)),
                    ),
                  )
                else
                  for (final r in shown) ...[
                    _ReportTile(report: r, onEdit: () => _editSheet(r)),
                    const SizedBox(height: 14),
                  ],
                const SizedBox(height: 4),
                const NoteCard(
                  icon: Icons.check_circle_outline,
                  title: 'Found it already?',
                  text: 'Mark a report resolved when your item is safely back '
                      'with you. Possible matches stay unconfirmed until you '
                      'both agree.',
                ),
              ],
            ),
          );
        },
      );
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report, required this.onEdit});

  final Report report;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final matchCount = r.matches.length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: cardBox(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => openDetails(context, r),
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                ReportPhoto(r, width: 76, height: 76, radius: 14),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TypeChip(r.type),
                      const SizedBox(height: 6),
                      Text(r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(15, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(r.place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(12, color: C.muted)),
                      const SizedBox(height: 2),
                      Text('${fmtShort(r.date)} · ${r.code}',
                          style: sans(12, color: C.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  r.note ??
                      (matchCount == 0
                          ? 'No matches yet'
                          : matchCount == 1
                              ? '1 possible match'
                              : '$matchCount possible matches'),
                  style: sans(12.5, weight: FontWeight.w500, color: C.ink),
                ),
              ),
              GestureDetector(
                onTap: onEdit,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text('Edit report',
                      style: sans(12.5, color: C.muted)),
                ),
              ),
            ],
          ),
          if (r.status == ReportStatus.active && matchCount > 0) ...[
            const SizedBox(height: 10),
            LightButton(
              label: 'View possible matches',
              height: 48,
              onPressed: () => openMatches(context, r),
            ),
          ],
        ],
      ),
    );
  }
}
