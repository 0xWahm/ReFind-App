import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';

const _allCategories = 'All categories';

const _dateOptions = <String, int?>{
  'Any time': null,
  'Past 3 days': 3,
  'Past 7 days': 7,
  'Past 30 days': 30,
};

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  final _resultsKey = GlobalKey();
  String? _category;
  String _date = 'Past 7 days';
  int _status = 0; // 0 all, 1 lost, 2 found
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    searchRequest.addListener(_applyRequest);
  }

  @override
  void dispose() {
    searchRequest.removeListener(_applyRequest);
    _query.dispose();
    super.dispose();
  }

  void _applyRequest() {
    final request = searchRequest.value;
    if (request == null) return;
    setState(() {
      _query.text = request.query;
      _category = request.category;
    });
  }

  void _reset() {
    setState(() {
      _query.clear();
      _category = null;
      _date = 'Past 7 days';
      _status = 0;
    });
  }

  List<Report> _results() {
    final q = _query.text.trim().toLowerCase();
    final days = _dateOptions[_date];
    final list = store.reports.where((r) {
      if (r.status == ReportStatus.resolved) return false;
      if (_status == 1 && r.type != ReportType.lost) return false;
      if (_status == 2 && r.type != ReportType.found) return false;
      if (_category != null && r.category != _category) return false;
      if (days != null &&
          r.date.isBefore(kToday.subtract(Duration(days: days)))) {
        return false;
      }
      if (r.distanceKm != null && r.distanceKm! > radiusKm.value) return false;
      if (q.isNotEmpty) {
        final haystack =
            '${r.title} ${r.description} ${r.place} ${r.category} ${r.brand} ${r.color}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
    final order = {for (var i = 0; i < store.reports.length; i++) store.reports[i]: i};
    list.sort((a, b) {
      final byDate =
          _newestFirst ? b.date.compareTo(a.date) : a.date.compareTo(b.date);
      return byDate != 0 ? byDate : order[a]!.compareTo(order[b]!);
    });
    return list;
  }

  void _showResults() {
    final context = _resultsKey.currentContext;
    if (context == null) return;
    FocusScope.of(context).unfocus();
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      alignment: 0.02,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, radiusKm]),
        builder: (context, _) {
          final results = _results();
          return SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Row(
                  children: [
                    const Icon(Icons.search, color: C.primary, size: 28),
                    const SizedBox(width: 10),
                    Text('Search Starts Here', style: serif(26)),
                  ],
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  style: sans(15),
                  decoration: fieldDecoration(
                    hint: 'Search belongings or places',
                    prefix: const Icon(Icons.search, color: C.muted, size: 22),
                    suffix: _query.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () => setState(_query.clear),
                            icon: const Icon(Icons.close,
                                color: C.ink, size: 20),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                _refinePanel(context, results.length),
                const SizedBox(height: 22),
                Row(
                  key: _resultsKey,
                  children: [
                    Expanded(
                      child: Text(
                        results.length == 1
                            ? '1 nearby report'
                            : '${results.length} nearby reports',
                        style: sans(19, weight: FontWeight.w700),
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _newestFirst = !_newestFirst),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          _newestFirst ? 'Newest first ↓' : 'Oldest first ↑',
                          style: sans(12.5,
                              weight: FontWeight.w600, color: C.muted),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (results.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: cardBox(),
                    child: Column(
                      children: [
                        Text('No reports match your search.',
                            style: sans(14, color: C.muted)),
                        TextButton(
                          onPressed: _reset,
                          child: Text('Clear filters',
                              style: sans(14,
                                  weight: FontWeight.w600, color: C.primary)),
                        ),
                      ],
                    ),
                  )
                else
                  for (final r in results) ...[
                    ReportRow(r),
                    const SizedBox(height: 12),
                  ],
                const SizedBox(height: 6),
                Text(
                  "Still can't find your item ? Create a lost report to get "
                  'notified when a possible match appears .',
                  style: sans(12.5, color: C.muted, height: 1.5),
                ),
              ],
            ),
          );
        },
      );

  Widget _refinePanel(BuildContext context, int count) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: C.tanSoft,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Refine your search',
                      style: sans(17, weight: FontWeight.w700)),
                ),
                GestureDetector(
                  onTap: _reset,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text('Reset',
                        style: sans(13,
                            weight: FontWeight.w600, color: C.primary)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Labeled(
                    'Category',
                    DropdownBox(
                      items: const [_allCategories, ...categories],
                      value: _category ?? _allCategories,
                      onChanged: (v) => setState(
                          () => _category = v == _allCategories ? null : v),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Labeled(
                    'Date',
                    DropdownBox(
                      items: _dateOptions.keys.toList(),
                      value: _date,
                      onChanged: (v) => setState(() => _date = v ?? _date),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Labeled(
              'Report status',
              Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    _StatusPill(
                      label: const ['All', 'Lost', 'Found'][i],
                      selected: _status == i,
                      onTap: () => setState(() => _status = i),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Labeled(
              'Location',
              GestureDetector(
                onTap: () => pickRadius(context),
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: C.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Westfield · Within ${radiusKm.value} km',
                            style: sans(15, color: C.muted)),
                      ),
                      const Icon(Icons.location_on_outlined,
                          size: 20, color: C.muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: count == 1 ? 'Show 1 result' : 'Show $count results',
              icon: Icons.search,
              onPressed: _showResults,
            ),
          ],
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? C.primary : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? C.primary : C.border),
          ),
          child: Text(
            label,
            style: sans(13,
                weight: FontWeight.w600,
                color: selected ? Colors.white : C.ink),
          ),
        ),
      );
}
