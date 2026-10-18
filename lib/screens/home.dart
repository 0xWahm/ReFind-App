import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit(String text) {
    goToSearch(query: text.trim());
    _search.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, radiusKm]),
        builder: (context, _) {
          final recent = store.community
              .where((r) =>
                  r.distanceKm == null || r.distanceKm! <= radiusKm.value)
              .take(4)
              .toList();
          final withMatches = store.mine
              .where((r) =>
                  r.status == ReportStatus.active && r.matches.isNotEmpty)
              .toList();
          final matchReport = withMatches.isEmpty ? null : withMatches.first;

          return SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
              children: [
                _header(context),
                const SizedBox(height: 22),
                Text("Hey ${store.firstName}, let's start!",
                    style: sans(29, weight: FontWeight.w700, height: 1.15)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => pickRadius(context),
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: C.muted),
                      const SizedBox(width: 6),
                      Text('Westfield · Within ${radiusKm.value} km',
                          style: sans(13.5, color: C.muted)),
                      const Icon(Icons.keyboard_arrow_down,
                          size: 18, color: C.muted),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _submit,
                  style: sans(15),
                  decoration: fieldDecoration(
                    hint: 'Search belongings or places',
                    prefix: const Icon(Icons.search, color: C.muted, size: 22),
                    suffix: IconButton(
                      onPressed: () => _submit(_search.text),
                      icon: const Icon(Icons.tune, color: C.muted, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _banner(context),
                const SizedBox(height: 26),
                const SectionTitle('Explore categories'),
                const SizedBox(height: 14),
                _categories(),
                const SizedBox(height: 22),
                SectionTitle(
                  'Recently reported',
                  action: 'View all',
                  onAction: () => goToSearch(),
                ),
                const SizedBox(height: 12),
                if (recent.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Nothing reported within ${radiusKm.value} km yet. '
                      'Try a wider search area.',
                      style: sans(14, color: C.muted),
                    ),
                  )
                else
                  _grid(recent),
                if (matchReport != null) ...[
                  const SizedBox(height: 26),
                  SectionTitle(
                    'Possible matches',
                    action: matchReport.matches.length == 1
                        ? 'See 1 match'
                        : 'See ${matchReport.matches.length} matches',
                    onAction: () => openMatches(context, matchReport),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'A few finds look like your ${matchReport.title}.',
                    style: sans(13, color: C.muted),
                  ),
                  const SizedBox(height: 12),
                  ReportRow(
                    matchReport.matches.first.find,
                    metaOverride:
                        '${fmtShort(matchReport.matches.first.find.date)} · Similar item',
                  ),
                ],
              ],
            ),
          );
        },
      );

  Widget _header(BuildContext context) => Row(
        children: [
          const Icon(Icons.search, color: C.primary, size: 26),
          const SizedBox(width: 8),
          Text('ReFind', style: serif(24)),
          const Spacer(),
          GestureDetector(
            onTap: () => openMessages(context),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.forum_outlined, color: C.ink, size: 26),
                  if (store.unreadConversations > 0)
                    Positioned(
                      right: -1,
                      top: -1,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: C.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: C.bg, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => tabIndex.value = 4,
            child: Avatar(store.userInitials, size: 44, bg: C.tan),
          ),
        ],
      );

  Widget _banner(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: C.tan,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Let's bring it back.", style: serif(24)),
            const SizedBox(height: 6),
            Text('Lost something? Found something? Start here.',
                style: sans(13, color: C.muted)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'I lost an item',
                    icon: Icons.search,
                    height: 52,
                    onPressed: () =>
                        openNewReport(context, type: ReportType.lost),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LightButton(
                    label: 'I found an item',
                    icon: Icons.volunteer_activism_outlined,
                    height: 52,
                    bordered: false,
                    onPressed: () =>
                        openNewReport(context, type: ReportType.found),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _categories() => Column(
        children: [
          for (var row = 0; row < 2; row++) ...[
            if (row == 1) const SizedBox(height: 14),
            Row(
              children: [
                for (var col = 0; col < 3; col++)
                  Expanded(
                    child: _CategoryTile(categories[row * 3 + col]),
                  ),
              ],
            ),
          ],
        ],
      );

  Widget _grid(List<Report> items) => Column(
        children: [
          for (var i = 0; i < items.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: ReportCard(items[i])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < items.length
                        ? ReportCard(items[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ],
      );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => goToSearch(category: name),
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: C.tanSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(categoryIcon(name), size: 28, color: C.primary),
            ),
            const SizedBox(height: 8),
            Text(name, style: sans(13, color: C.muted)),
          ],
        ),
      );
}
