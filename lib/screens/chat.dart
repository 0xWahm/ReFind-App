import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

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

const _emojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

String _clock(int secs) =>
    '${(secs ~/ 60)}:${(secs % 60).toString().padLeft(2, '0')}';

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _recorder = AudioRecorder();
  Timer? _timer;
  bool _recording = false;
  bool _hasText = false;
  int _secs = 0;

  @override
  void initState() {
    super.initState();
    store.activeChatId = widget.conversation.id;
    _input.addListener(() {
      final has = _input.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
    _toBottom(animate: false);
  }

  @override
  void dispose() {
    if (store.activeChatId == widget.conversation.id) store.activeChatId = null;
    _timer?.cancel();
    unawaited(_recorder.dispose());
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) {
          showMessage(context, 'Allow the microphone to send voice.');
        }
        return;
      }
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path);
      _secs = 0;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _secs++);
      });
      if (mounted) setState(() => _recording = true);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not start recording.');
    }
  }

  Future<void> _stopRecording({required bool send}) async {
    _timer?.cancel();
    final secs = _secs;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _recording = false;
        _secs = 0;
      });
    }
    if (!send || path == null || secs < 1) return;
    try {
      if (mounted) showMessage(context, 'Sending voice message…');
      final url = await ImageService.uploadAudio(path);
      await store.send(widget.conversation, '', audioUrl: url, audioSecs: secs);
      _toBottom();
    } catch (_) {
      if (mounted) showMessage(context, 'Could not send the voice message.');
    }
  }

  void _react(ChatMessage m) {
    if (m.id.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final e in _emojis)
                GestureDetector(
                  onTap: () {
                    Navigator.of(sheet).pop();
                    store.react(widget.conversation, m, e);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: m.reactions[store.uid] == e
                        ? const BoxDecoration(
                            color: C.tan, shape: BoxShape.circle)
                        : null,
                    child: Text(e, style: const TextStyle(fontSize: 30)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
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
                  itemBuilder: (context, i) => _Bubble(
                    message: c.messages[i],
                    onReact: () => _react(c.messages[i]),
                  ),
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
                    c.report == null ? c.tag : 'Reporter · ${c.report!.title}',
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
                    Text(_statusLine(c.tag), style: sans(12, color: C.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: C.hint),
            ],
          ),
        ),
      );

  Widget _recordingBar() => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
        child: Row(
          children: [
            IconButton(
              onPressed: () => _stopRecording(send: false),
              icon: const Icon(Icons.delete_outline, color: C.muted),
            ),
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: C.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.fiber_manual_record,
                        color: Colors.red, size: 14),
                    const SizedBox(width: 10),
                    Text('Recording  ${_clock(_secs)}', style: sans(15)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _stopRecording(send: true),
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

  Widget _inputBar() => _recording ? _recordingBar() : _typingBar();

  Widget _typingBar() => Padding(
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
              onTap: _hasText ? _send : _startRecording,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: C.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(_hasText ? Icons.arrow_upward : Icons.mic,
                    color: Colors.white),
              ),
            ),
          ],
        ),
      );
}

/// Emoji chips under a message: the emoji and how many people used it.
Widget _reactions(ChatMessage m) {
  final counts = <String, int>{};
  for (final e in m.reactions.values) {
    counts[e] = (counts[e] ?? 0) + 1;
  }
  final mine = m.reactions[store.uid];
  return Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Wrap(
      spacing: 4,
      children: [
        for (final e in counts.entries)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: e.key == mine ? C.primary : C.border),
            ),
            child: Text(e.value > 1 ? '${e.key} ${e.value}' : e.key,
                style: sans(13)),
          ),
      ],
    ),
  );
}

class _VoiceBubble extends StatefulWidget {
  const _VoiceBubble(
      {required this.url, required this.secs, required this.mine});

  final String url;
  final int secs;
  final bool mine;

  @override
  State<_VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<_VoiceBubble> {
  final _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subs = [];
  PlayerState _state = PlayerState.stopped;
  Duration _pos = Duration.zero;
  Duration? _total;

  @override
  void initState() {
    super.initState();
    _subs.addAll([
      _player.onPlayerStateChanged.listen((s) {
        if (mounted) setState(() => _state = s);
      }),
      _player.onPositionChanged.listen((p) {
        if (mounted) setState(() => _pos = p);
      }),
      _player.onDurationChanged.listen((d) {
        if (mounted) setState(() => _total = d);
      }),
      _player.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _pos = Duration.zero);
      }),
    ]);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_state == PlayerState.playing) {
        await _player.pause();
      } else if (_state == PlayerState.paused) {
        await _player.resume();
      } else {
        await _player.play(UrlSource(widget.url));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Could not play this voice message.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final playing = _state == PlayerState.playing;
    final total = _total ?? Duration(seconds: widget.secs);
    final progress = total.inMilliseconds == 0
        ? 0.0
        : (_pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    final fg = widget.mine ? Colors.white : C.primary;
    final shown = (playing || _pos > Duration.zero) ? _pos : total;
    return SizedBox(
      width: 210,
      child: Row(
        children: [
          GestureDetector(
            onTap: _toggle,
            child: Icon(playing ? Icons.pause_circle : Icons.play_circle,
                color: fg, size: 38),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LinearProgressIndicator(
              value: progress.toDouble(),
              minHeight: 4,
              backgroundColor: widget.mine ? Colors.white24 : C.tan,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _clock(shown.inSeconds),
            style: sans(12, color: widget.mine ? Colors.white : C.muted),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.onReact});

  final ChatMessage message;
  final VoidCallback onReact;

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
    if (m.hasAudio) {
      bubble = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: m.mine ? C.primary : Colors.white,
          borderRadius: radius,
          border: m.mine ? null : Border.all(color: C.border),
        ),
        child: _VoiceBubble(url: m.audioUrl!, secs: m.audioSecs, mine: m.mine),
      );
    } else if (m.hasPhoto) {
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
              GestureDetector(onLongPress: onReact, child: bubble),
              if (m.reactions.isNotEmpty) _reactions(m),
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
