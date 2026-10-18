import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data.dart';
import '../nav.dart';
import '../services/image_service.dart';
import '../theme.dart';
import '../widgets.dart';

class NewReportScreen extends StatefulWidget {
  const NewReportScreen({super.key, this.initialType});

  /// Pre-selects Lost or Found (when opened from the Home banner).
  final ReportType? initialType;

  @override
  State<NewReportScreen> createState() => _NewReportScreenState();
}

class _NewReportScreenState extends State<NewReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _brand = TextEditingController();
  final _description = TextEditingController();
  final _place = TextEditingController();
  final _detail = TextEditingController();
  final List<String> _photos = [];
  bool _publishing = false;

  late ReportType _type;
  String? _category;
  String? _color;
  DateTime _date = kToday;
  TimeOfDay? _time;

  bool get _lost => _type == ReportType.lost;

  @override
  void initState() {
    super.initState();
    final draft = widget.initialType == null ? store.draft : null;
    _type = widget.initialType ?? draft?.type ?? ReportType.lost;
    if (draft != null) {
      _title.text = draft.title;
      _brand.text = draft.brand;
      _description.text = draft.description;
      _place.text = draft.place;
      _detail.text = draft.detail;
      _category = draft.category;
      _color = draft.color;
      _date = draft.date;
      _photos.addAll(draft.photos);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showMessage(context, 'Draft restored');
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _brand.dispose();
    _description.dispose();
    _place.dispose();
    _detail.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2025),
      lastDate: kToday,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 16, minute: 30),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= 4) {
      showMessage(context, 'You can add up to 4 photos.');
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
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
              Text('Add a photo', style: serif(22)),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(Icons.photo_camera_outlined, color: C.primary),
                title: Text('Take a photo', style: sans(15)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(Icons.photo_library_outlined, color: C.primary),
                title: Text('Choose from gallery', style: sans(15)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker()
          .pickImage(source: source, imageQuality: 80, maxWidth: 1600);
      if (file != null && mounted) setState(() => _photos.add(file.path));
    } catch (_) {
      if (mounted) showMessage(context, 'Could not open the camera or gallery.');
    }
  }

  void _clear() {
    setState(() {
      _title.clear();
      _brand.clear();
      _description.clear();
      _place.clear();
      _detail.clear();
      _photos.clear();
      _category = null;
      _color = null;
      _time = null;
      _date = kToday;
    });
    store.clearDraft();
    _formKey.currentState?.reset();
  }

  void _saveDraft() {
    store.saveDraft(
      ReportDraft(
        type: _type,
        title: _title.text,
        category: _category,
        color: _color,
        brand: _brand.text,
        description: _description.text,
        place: _place.text,
        detail: _detail.text,
        date: _date,
        photos: List<String>.of(_photos),
      ),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Draft saved')));
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) {
      showMessage(context, 'Please fill in the required fields.');
      return;
    }
    setState(() => _publishing = true);
    try {
      final urls = <String>[];
      for (final path in _photos) {
        urls.add(await ImageService.upload(path));
      }
      await store.addReport(
        type: _type,
        title: _title.text.trim(),
        category: _category!,
        color: _color ?? '',
        brand: _brand.text.trim(),
        description: _description.text.trim(),
        place: _place.text.trim(),
        detail: _detail.text.trim(),
        date: _date,
        photoUrls: urls,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _publishing = false);
      showMessage(context, 'Could not publish: $e');
      return;
    }
    store.clearDraft();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final label = _lost ? 'Lost' : 'Found';
    tabIndex.value = 2;
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label report published')));
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppHeader(
                'New Report',
                trailing: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz, color: C.ink),
                  color: Colors.white,
                  onSelected: (_) => _clear(),
                  itemBuilder: (_) => [
                    PopupMenuItem<String>(
                      value: 'clear',
                      child: Text('Clear form', style: sans(14)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Text('Every detail helps.', style: serif(30)),
                      const SizedBox(height: 8),
                      Text('Tell us about the item. Fields marked * are required',
                          style: sans(13.5, color: C.muted)),
                      const SizedBox(height: 22),
                      Labeled('What are you reporting? *', _typeSwitch()),
                      const SizedBox(height: 20),
                      Labeled('Photos', _photoRow()),
                      const SizedBox(height: 8),
                      Text('A clear photo makes it easier to spot your item.',
                          style: sans(12, color: C.muted)),
                      const SizedBox(height: 20),
                      Labeled(
                        'Item name *',
                        TextFormField(
                          controller: _title,
                          textCapitalization: TextCapitalization.sentences,
                          style: sans(15),
                          decoration: fieldDecoration(hint: 'Sony headphones'),
                          validator: _required,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Labeled(
                        'Category *',
                        DropdownBox(
                          items: categories,
                          value: _category,
                          onChanged: (v) => setState(() => _category = v),
                          validator: (v) => v == null ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Labeled(
                              'Color',
                              DropdownBox(
                                items: itemColors,
                                value: _color,
                                onChanged: (v) => setState(() => _color = v),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Labeled(
                              'Brand',
                              TextFormField(
                                controller: _brand,
                                textCapitalization: TextCapitalization.words,
                                style: sans(15),
                                decoration: fieldDecoration(hint: 'Sony'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Labeled(
                        'Description *',
                        TextFormField(
                          controller: _description,
                          minLines: 4,
                          maxLines: 6,
                          textCapitalization: TextCapitalization.sentences,
                          style: sans(15, height: 1.4),
                          decoration: fieldDecoration(
                              hint: 'Colour, size, marks, where exactly…'),
                          validator: _required,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(Icons.info_outline,
                                size: 15, color: C.muted),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Keep one unique detail private to help confirm ownership.',
                              style: sans(12.5, color: C.muted, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      Text('When & where',
                          style: sans(20, weight: FontWeight.w700)),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Labeled(
                              _lost ? 'Date lost *' : 'Date found *',
                              _PickerField(
                                text: fmtFull(_date),
                                icon: Icons.calendar_today_outlined,
                                onTap: _pickDate,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Labeled(
                              'Time (optional)',
                              _PickerField(
                                text: _time?.format(context),
                                hint: 'Select time',
                                icon: Icons.schedule,
                                onTap: _pickTime,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Labeled(
                        _lost ? 'Last seen location *' : 'Found location *',
                        TextFormField(
                          controller: _place,
                          textCapitalization: TextCapitalization.words,
                          style: sans(15),
                          decoration: fieldDecoration(
                            hint: 'Westfield Library',
                            suffix: const Icon(Icons.location_on_outlined,
                                color: C.muted, size: 20),
                          ),
                          validator: _required,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Labeled(
                        'Location details',
                        TextFormField(
                          controller: _detail,
                          textCapitalization: TextCapitalization.sentences,
                          style: sans(15),
                          decoration:
                              fieldDecoration(hint: 'Second floor, reading room'),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const NoteCard(
                        icon: Icons.shield_outlined,
                        title: 'Share safely',
                        text: "Your email and exact address won't appear on "
                            'your report. People can contact you in ReFind.',
                      ),
                      const SizedBox(height: 22),
                      PrimaryButton(
                        label: _publishing
                            ? 'Publishing…'
                            : _lost
                                ? 'Publish lost report'
                                : 'Publish found report',
                        icon: Icons.add,
                        onPressed: _publishing ? null : _publish,
                      ),
                      const SizedBox(height: 12),
                      LightButton(
                        label: 'Save as draft',
                        onPressed: _saveDraft,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _typeSwitch() => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: C.tanSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _TypeOption(
                label: 'Lost an item',
                icon: Icons.search,
                selected: _lost,
                onTap: () => setState(() => _type = ReportType.lost),
              ),
            ),
            Expanded(
              child: _TypeOption(
                label: 'Found an item',
                icon: Icons.volunteer_activism_outlined,
                selected: !_lost,
                onTap: () => setState(() => _type = ReportType.found),
              ),
            ),
          ],
        ),
      );

  Widget _photoRow() => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < _photos.length; i++)
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(File(_photos[i]),
                      width: 104, height: 104, fit: BoxFit.cover),
                ),
                Positioned(
                  right: -6,
                  top: -6,
                  child: GestureDetector(
                    onTap: () => setState(() => _photos.removeAt(i)),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: C.ink,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close,
                          size: 14, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          if (_photos.length < 4)
            GestureDetector(
              onTap: _addPhoto,
              child: DashedBox(
                child: Container(
                  width: 132,
                  height: 104,
                  decoration: BoxDecoration(
                    color: C.tanSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.photo_camera_outlined,
                          color: C.muted, size: 24),
                      const SizedBox(height: 6),
                      Text('Add photo',
                          style: sans(12.5,
                              weight: FontWeight.w600, color: C.muted)),
                      const SizedBox(height: 2),
                      Text('Up to 4 photos',
                          style: sans(10.5, color: C.hint)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 46,
          decoration: BoxDecoration(
            color: selected ? C.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? Colors.white : C.ink),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: sans(13.5,
                      weight: FontWeight.w600,
                      color: selected ? Colors.white : C.ink),
                ),
              ),
            ],
          ),
        ),
      );
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.icon,
    required this.onTap,
    this.text,
    this.hint = '',
  });

  final String? text;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text ?? hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sans(14.5, color: text == null ? C.hint : C.ink),
                ),
              ),
              Icon(icon, size: 18, color: C.muted),
            ],
          ),
        ),
      );
}
