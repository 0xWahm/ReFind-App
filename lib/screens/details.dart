import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets.dart';

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, required this.report});

  final Report report;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  String _initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
      .join();

  void _share() {
    final r = widget.report;
    Clipboard.setData(ClipboardData(text: '${r.title} (${r.code}) · ${r.place}'));
    showMessage(context, 'Report details copied');
  }

  Future<void> _contact() async {
    final conversation = await store.conversationFor(widget.report);
    if (!mounted) return;
    openChat(context, conversation);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final found = r.type == ReportType.found;
    final photos = r.photoUrls;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              'Item details',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListenableBuilder(
                    listenable: store,
                    builder: (context, _) => IconButton(
                      onPressed: () => store.toggleSaved(r),
                      icon: Icon(
                        store.isSaved(r) ? Icons.bookmark : Icons.bookmark_border,
                        color: store.isSaved(r) ? C.primary : C.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _share,
                    icon: const Icon(Icons.share_outlined, color: C.ink),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      height: 280,
                      child: PageView(
                        controller: _pages,
                        onPageChanged: (i) => setState(() => _page = i),
                        children: [
                          if (photos.isEmpty)
                            PhotoBox(icon: categoryIcon(r.category), radius: 0)
                          else
                            for (final url in photos)
                              PhotoBox(
                                url: url,
                                icon: categoryIcon(r.category),
                                radius: 0,
                              ),
                        ],
                      ),
                    ),
                  ),
                  if (photos.length > 1) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < photos.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: i == _page ? 18 : 6,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i == _page ? C.primary : C.tan,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      TypeChip(r.type),
                      const Spacer(),
                      Text('${r.code} · Posted ${fmtShort(r.posted)}',
                          style: sans(12, color: C.muted)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(r.title,
                      style: sans(30, weight: FontWeight.w700, height: 1.15)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: C.muted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          r.distance.isEmpty
                              ? r.place
                              : '${r.place} · ${r.distance}',
                          style: sans(13.5, color: C.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: cardBox(radius: 18),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Info('Category', r.category),
                            _Info('Brand',
                                r.brand.isEmpty ? 'Not specified' : r.brand),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Info('Color',
                                r.color.isEmpty ? 'Not specified' : r.color),
                            _Info(found ? 'Date found' : 'Date lost',
                                fmtFull(r.date)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(found ? 'About this find' : 'About this item',
                      style: sans(18, weight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(r.description,
                      style: sans(14.5, color: C.muted, height: 1.55)),
                  const SizedBox(height: 22),
                  Text(found ? 'Found near' : 'Last seen near',
                      style: sans(18, weight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  _MapPreview(report: r),
                  const SizedBox(height: 8),
                  Text(
                    r.detail.isEmpty ? r.place : '${r.place} · ${r.detail}',
                    style: sans(12.5, color: C.muted),
                  ),
                  const SizedBox(height: 18),
                  if (r.reporter.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: cardBox(radius: 18),
                      child: Row(
                        children: [
                          Avatar(_initials(r.reporter), size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.reporter,
                                    style:
                                        sans(15, weight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(
                                  'Community member since ${r.reporterSince}',
                                  style: sans(12, color: C.muted),
                                ),
                              ],
                            ),
                          ),
                          if (!r.mine)
                            IconButton(
                              onPressed: _contact,
                              icon: const Icon(Icons.chat_bubble_outline,
                                  color: C.primary),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  if (!r.mine) ...[
                    PrimaryButton(
                      label: 'Contact Reporter',
                      icon: Icons.chat_bubble_outline,
                      onPressed: _contact,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      found
                          ? 'Contact the finder to verify a private detail before arranging a meetup'
                          : 'Contact the owner and ask for a private detail before sharing more',
                      textAlign: TextAlign.center,
                      style: sans(12, color: C.muted, height: 1.5),
                    ),
                  ] else ...[
                    if (r.matches.isNotEmpty)
                      PrimaryButton(
                        label: 'View possible matches',
                        icon: Icons.center_focus_weak,
                        onPressed: () => openMatches(context, r),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      'This is your report.',
                      textAlign: TextAlign.center,
                      style: sans(12, color: C.muted),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: sans(12, color: C.muted)),
            const SizedBox(height: 4),
            Text(value, style: sans(14.5, weight: FontWeight.w600)),
          ],
        ),
      );
}

class _MapPreview extends StatelessWidget {
  const _MapPreview({required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    final label = report.place.split(' ').last;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 150,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _MapPainter())),
            Align(
              alignment: const Alignment(0.35, 0.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: C.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.location_on,
                        size: 19, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(label,
                      style: sans(11.5,
                          weight: FontWeight.w600, color: C.primary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple decorative street map.
class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEADFD1));
    final block = Paint()..color = const Color(0xFFDDCFBB);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.07, size.height * 0.10,
            size.width * 0.32, size.height * 0.55),
        const Radius.circular(14),
      ),
      block,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.55, size.height * 0.28,
            size.width * 0.34, size.height * 0.52),
        const Radius.circular(14),
      ),
      block,
    );
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.46, -10),
      Offset(size.width * 0.50, size.height + 10),
      road,
    );
    canvas.drawLine(
      Offset(-10, size.height * 0.72),
      Offset(size.width + 10, size.height * 0.52),
      road,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
