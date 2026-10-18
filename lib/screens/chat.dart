import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data.dart';
import '../nav.dart';
import '../services/image_service.dart';
import '../theme.dart';
import '../widgets.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversation});

  final Conversation conversation;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _toBottom(animate: false);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      if (animate) {
        _scroll.animateTo(end,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      } else {
        _scroll.jumpTo(end);
      }
    });
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    store.send(widget.conversation, text);
    _input.clear();
    _toBottom();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker()
          .pickImage(source: source, imageQuality: 80, maxWidth: 1600);
      if (file == null || !mounted) return;
      showMessage(context, 'Sending photo…');
      final url = await ImageService.upload(file.path);
      await store.send(widget.conversation, _input.text.trim(), photoUrl: url);
      _input.clear();
      _toBottom();
    } catch (_) {
      if (mounted) showMessage(context, 'Could not send the photo.');
    }
  }

  String _statusLine(String tag) {
    switch (tag) {
      case 'Possible match':
        return 'Possible match · Not confirmed';
      case 'Matched':
        return 'Matched · Confirmed';
      default:
        return tag;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.conversation;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _header(context, c),
              if (c.report != null) _reportBanner(context, c),
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  itemCount: c.messages.length,
                  itemBuilder: (context, i) => _Bubble(message: c.messages[i]),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shield_outlined, size: 13, color: C.muted),
                  const SizedBox(width: 6),
                  Text('Confirm ownership before arranging a handover.',
                      style: sans(11.5, color: C.muted)),
                ],
              ),
              _inputBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, Conversation c) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, color: C.ink),
            ),
            Avatar(c.initials, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name, style: sans(16, weight: FontWeight.w700)),
                  Text(
                    c.report == null
                        ? c.tag
                        : 'Reporter · ${c.report!.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: sans(12, color: C.muted),
                  ),
                ],
              ),
            ),
            if (c.report != null)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz, color: C.ink),
                color: Colors.white,
                onSelected: (_) => openDetails(context, c.report!),
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    value: 'item',
                    child: Text('View item details', style: sans(14)),
                  ),
                ],
              ),
          ],
        ),
      );

  Widget _reportBanner(BuildContext context, Conversation c) => GestureDetector(
        onTap: () => openDetails(context, c.report!),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(10),
          decoration: cardBox(radius: 16),
          child: Row(
            children: [
              ReportPhoto(c.report!, width: 44, height: 44, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.report!.title,
                        style: sans(14, weight: FontWeight.w700)),
                    Text(_statusLine(c.tag),
                        style: sans(12, color: C.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: C.hint),
            ],
          ),
        ),
      );

  Widget _inputBar() => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
        child: Row(
          children: [
            IconButton(
              onPressed: () => _pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.add, color: C.ink),
            ),
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _send(),
                style: sans(15),
                decoration: InputDecoration(
                  hintText: 'Type a message…',
                  hintStyle: sans(15, color: C.hint),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  suffixIcon: IconButton(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined,
                        color: C.muted, size: 20),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: C.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: C.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: C.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _send,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: C.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_upward, color: Colors.white),
              ),
            ),
          ],
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final maxWidth = MediaQuery.of(context).size.width * 0.78;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
      bottomLeft: Radius.circular(m.mine ? 20 : 6),
      bottomRight: Radius.circular(m.mine ? 6 : 20),
    );

    final Widget bubble;
    if (m.hasPhoto) {
      bubble = Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(color: C.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PhotoBox(
              url: m.photoUrl,
              height: 150,
              width: double.infinity,
              radius: 14,
            ),
            if (m.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
                child: Text(m.text, style: sans(15, height: 1.35)),
              ),
          ],
        ),
      );
    } else {
      bubble = Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: m.mine ? C.primary : Colors.white,
          borderRadius: radius,
          border: m.mine ? null : Border.all(color: C.border),
        ),
        child: Text(
          m.text,
          style: sans(15, color: m.mine ? Colors.white : C.ink, height: 1.35),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Align(
        alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment:
                m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              bubble,
              const SizedBox(height: 5),
              Text(
                m.mine ? '${m.time} · Sent' : m.time,
                style: sans(11, color: C.hint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
