import 'package:flutter/material.dart';

import 'data.dart';
import 'nav.dart';
import 'theme.dart';

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Lets the user pick the search radius.
Future<void> pickRadius(BuildContext context) async {
  final picked = await showModalBottomSheet<int>(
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
            Text('Search area', style: serif(22)),
            const SizedBox(height: 8),
            for (final km in const [1, 2, 5, 10, 25])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Within $km km', style: sans(16)),
                trailing: radiusKm.value == km
                    ? const Icon(Icons.check, color: C.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, km),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked != null) radiusKm.value = picked;
}

// ---------------------------------------------------------------------------
// Photos
// ---------------------------------------------------------------------------

class PhotoBox extends StatelessWidget {
  const PhotoBox({
    super.key,
    this.asset,
    this.url,
    this.icon = Icons.image_outlined,
    this.width,
    this.height,
    this.radius = 16,
    this.fit = BoxFit.cover,
  });

  /// File name inside assets/images.
  final String? asset;

  /// Photo from the internet (Cloudinary).
  final String? url;
  final IconData icon;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;

  Widget _placeholder() => Container(
        color: C.tan,
        alignment: Alignment.center,
        child: Icon(icon, color: C.primary, size: 28),
      );

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (url != null) {
      child = Image.network(
        url!,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
        loadingBuilder: (_, image, progress) =>
            progress == null ? image : _placeholder(),
      );
    } else if (asset != null) {
      child = Image.asset(
        'assets/images/$asset',
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else {
      child = _placeholder();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: height, child: child),
    );
  }
}

class ReportPhoto extends StatelessWidget {
  const ReportPhoto(this.report,
      {super.key, this.width, this.height, this.radius = 16});

  final Report report;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) => PhotoBox(
        url: report.coverUrl,
        icon: categoryIcon(report.category),
        width: width,
        height: height,
        radius: radius,
      );
}

// ---------------------------------------------------------------------------
// Small pieces
// ---------------------------------------------------------------------------

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.bg, this.fg);
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(label, style: sans(12, weight: FontWeight.w600, color: fg)),
          ],
        ),
      );
}

class TypeChip extends StatelessWidget {
  const TypeChip(this.type, {super.key});
  final ReportType type;

  @override
  Widget build(BuildContext context) {
    final lost = type == ReportType.lost;
    return _Pill(
      lost ? 'Lost' : 'Found',
      lost ? C.primary : C.tan,
      lost ? Colors.white : C.ink,
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => _Pill(label, C.tan, C.ink);
}

class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key, this.size = 44, this.bg = C.avatar});
  final String initials;
  final double size;
  final Color bg;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Text(
          initials,
          style: sans(size * 0.34, weight: FontWeight.w600, color: C.primary),
        ),
      );
}

class ReFindLogo extends StatelessWidget {
  const ReFindLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/logo.png', height: size);
}

class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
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

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(title, style: sans(19, weight: FontWeight.w700)),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(action!,
                    style: sans(13, weight: FontWeight.w600, color: C.primary)),
              ),
            ),
        ],
      );
}

class NoteCard extends StatelessWidget {
  const NoteCard(
      {super.key, required this.icon, required this.text, this.title});
  final IconData icon;
  final String? title;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: C.note,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: C.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(title!, style: sans(14, weight: FontWeight.w700)),
                    const SizedBox(height: 4),
                  ],
                  Text(text, style: sans(13, color: C.muted, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: C.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: sans(16, weight: FontWeight.w600, color: Colors.white),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 10),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      );
}

class LightButton extends StatelessWidget {
  const LightButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
    this.bordered = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool bordered;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: C.ink,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            side: BorderSide(color: bordered ? C.border : Colors.white),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: sans(15, weight: FontWeight.w600),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: C.primary),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: sans(15, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Cards
// ---------------------------------------------------------------------------

BoxDecoration cardBox({Color color = Colors.white, double radius = 20}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: C.border),
    );

/// Grid card used on Home.
class ReportCard extends StatelessWidget {
  const ReportCard(this.report, {super.key});
  final Report report;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => openDetails(context, report),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: cardBox(radius: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: ReportPhoto(report, radius: 16),
              ),
              const SizedBox(height: 10),
              TypeChip(report.type),
              const SizedBox(height: 8),
              Text(
                report.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: sans(15, weight: FontWeight.w700, height: 1.25),
              ),
              const SizedBox(height: 3),
              Text(
                report.short,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sans(12, color: C.muted),
              ),
              const SizedBox(height: 2),
              Text(
                report.meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sans(12, color: C.muted),
              ),
            ],
          ),
        ),
      );
}

/// Horizontal card used in lists.
class ReportRow extends StatelessWidget {
  const ReportRow(this.report,
      {super.key,
      this.metaOverride,
      this.onTap,
      this.thumb = 76,
      this.trailing});

  final Report report;
  final String? metaOverride;
  final VoidCallback? onTap;
  final double thumb;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap ?? () => openDetails(context, report),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: cardBox(radius: 20),
          child: Row(
            children: [
              ReportPhoto(report, width: thumb, height: thumb, radius: 14),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TypeChip(report.type),
                    const SizedBox(height: 6),
                    Text(
                      report.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      report.short,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(12, color: C.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaOverride ?? report.meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(12, color: C.muted),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Inputs
// ---------------------------------------------------------------------------

InputDecoration fieldDecoration(
    {String? hint, Widget? suffix, Widget? prefix}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: sans(15, color: C.hint),
    filled: true,
    fillColor: Colors.white,
    suffixIcon: suffix,
    prefixIcon: prefix,
    errorStyle: sans(12, color: C.danger),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(C.border),
    enabledBorder: border(C.border),
    focusedBorder: border(C.primary),
    errorBorder: border(C.danger),
    focusedErrorBorder: border(C.danger),
  );
}

class Labeled extends StatelessWidget {
  const Labeled(this.label, this.child, {super.key});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: sans(14, weight: FontWeight.w600)),
          const SizedBox(height: 8),
          child,
        ],
      );
}

class DropdownBox extends StatelessWidget {
  const DropdownBox({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.hint = 'Select',
    this.validator,
  });

  final List<String> items;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String hint;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        validator: validator,
        icon: const Icon(Icons.keyboard_arrow_down, color: C.muted),
        borderRadius: BorderRadius.circular(12),
        dropdownColor: Colors.white,
        decoration: fieldDecoration(hint: hint),
        style: sans(15),
        items: [
          for (final item in items)
            DropdownMenuItem<String>(
              value: item,
              child: Text(item, style: sans(15)),
            ),
        ],
        onChanged: onChanged,
      );
}

/// Pushed-screen title bar with a back arrow.
class AppHeader extends StatelessWidget {
  const AppHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, color: C.ink),
            ),
            Expanded(
              child: Text(title, style: sans(20, weight: FontWeight.w600)),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

/// Dashed rounded rectangle, used for the "Add photo" box.
class DashedBox extends StatelessWidget {
  const DashedBox({
    super.key,
    required this.child,
    this.color = C.hint,
    this.radius = 14,
  });

  final Widget child;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedPainter(color: color, radius: radius),
        child: child,
      );
}

class _DashedPainter extends CustomPainter {
  _DashedPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPainter old) =>
      old.color != color || old.radius != radius;
}
