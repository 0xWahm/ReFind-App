import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';

class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final matches = report.matches;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppHeader('Possible matches'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Text(
                    'LOOKING FOR YOUR',
                    style: sans(11.5,
                        weight: FontWeight.w600, color: C.muted, spacing: 0.8),
                  ),
                  const SizedBox(height: 10),
                  ReportRow(
                    report,
                    metaOverride: '${fmtShort(report.date)} · ${report.code}',
                  ),
                  const SizedBox(height: 14),
                  const NoteCard(
                    icon: Icons.center_focus_weak,
                    text: 'These finds share details with your report. Only '
                        'you and the reporter can confirm ownership.',
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          matches.length == 1
                              ? '1 similar find'
                              : '${matches.length} similar finds',
                          style: sans(20, weight: FontWeight.w700),
                        ),
                      ),
                      Text('Best fit first',
                          style: sans(12.5,
                              weight: FontWeight.w600, color: C.muted)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (matches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text('No similar finds yet.',
                          style: sans(14, color: C.muted)),
                    ),
                  for (final m in matches) ...[
                    _MatchCard(match: m),
                    const SizedBox(height: 14),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    "We'll let you know when another possible match appears.",
                    textAlign: TextAlign.center,
                    style: sans(12.5, color: C.muted),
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

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match});

  final MatchInfo match;

  @override
  Widget build(BuildContext context) {
    final find = match.find;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardBox(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ReportPhoto(find, width: 84, height: 84, radius: 14),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TypeChip(find.type),
                        const SizedBox(width: 8),
                        Text('${match.score}% match',
                            style: sans(12,
                                weight: FontWeight.w700, color: C.primary)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(find.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sans(15, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(find.short,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sans(12, color: C.muted)),
                    const SizedBox(height: 2),
                    Text(
                      find.distance.isEmpty
                          ? fmtShort(find.date)
                          : '${fmtShort(find.date)} · ${find.distance}',
                      style: sans(12, color: C.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Why it might be a match',
              style: sans(13, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(match.why, style: sans(13, color: C.muted, height: 1.45)),
          const SizedBox(height: 12),
          LightButton(
            label: 'Compare item details',
            icon: Icons.arrow_forward,
            height: 48,
            onPressed: () => openDetails(context, find),
          ),
        ],
      ),
    );
  }
}
