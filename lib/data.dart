import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'services/match_service.dart';
import 'services/notification_service.dart';

enum ReportType { lost, found }

enum ReportStatus { active, matched, resolved }

enum NotifType { match, message, update }

/// Today at midnight.
DateTime get kToday {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String fmtShort(DateTime d) => '${_months[d.month - 1]} ${d.day}';
String fmtFull(DateTime d) => '${fmtShort(d)}, ${d.year}';

const categories = [
  'Electronics',
  'Bags',
  'Keys',
  'Documents',
  'Accessories',
  'Other',
];

const itemColors = [
  'Black',
  'White',
  'Gray',
  'Brown',
  'Blue',
  'Red',
  'Green',
  'Yellow',
  'Other',
];

IconData categoryIcon(String category) {
  switch (category) {
    case 'Electronics':
      return Icons.headphones_outlined;
    case 'Bags':
      return Icons.backpack_outlined;
    case 'Keys':
      return Icons.key_outlined;
    case 'Documents':
      return Icons.badge_outlined;
    case 'Accessories':
      return Icons.account_balance_wallet_outlined;
    default:
      return Icons.category_outlined;
  }
}

class MatchInfo {
  const MatchInfo(this.find, this.why, {this.score = 0});
  final Report find;
  final String why;
  final int score;
}

class Report {
  Report({
    required this.id,
    required this.type,
    required this.title,
    required this.category,
    required this.description,
    required this.place,
    required this.date,
    this.color = '',
    this.brand = '',
    this.detail = '',
    this.photoUrls = const [],
    this.reporter = '',
    this.reporterSince = '',
    this.userId = '',
    this.mine = false,
    this.status = ReportStatus.active,
    this.note,
  });

  factory Report.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> d, String? uid) {
    final m = d.data() ?? {};
    final userId = (m['userId'] ?? '') as String;
    return Report(
      id: d.id,
      type: ReportType.values.firstWhere((t) => t.name == m['type'],
          orElse: () => ReportType.lost),
      title: (m['title'] ?? '') as String,
      category: (m['category'] ?? 'Other') as String,
      color: (m['color'] ?? '') as String,
      brand: (m['brand'] ?? '') as String,
      description: (m['description'] ?? '') as String,
      place: (m['place'] ?? '') as String,
      detail: (m['detail'] ?? '') as String,
      date: (m['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      photoUrls: List<String>.from(m['photoUrls'] ?? const []),
      reporter: (m['reporter'] ?? '') as String,
      reporterSince: (m['reporterSince'] ?? '') as String,
      userId: userId,
      mine: userId == uid,
      status: ReportStatus.values.firstWhere((s) => s.name == m['status'],
          orElse: () => ReportStatus.active),
    );
  }

  final String id;
  final ReportType type;
  final String title;
  final String category;
  final String color;
  final String brand;
  final String description;
  final String place;
  final String detail;
  final DateTime date;
  final List<String> photoUrls;
  final String reporter;
  final String reporterSince;
  final String userId;
  final bool mine;
  final ReportStatus status;
  final String? note;
  final List<MatchInfo> matches = [];

  String get code =>
      'RF-${id.substring(0, id.length < 4 ? id.length : 4).toUpperCase()}';
  String? get coverUrl => photoUrls.isEmpty ? null : photoUrls.first;
  String get short => place;
  DateTime get posted => date;
  String get meta => '${fmtShort(date)} · $place';

  // No GPS yet, so no distance is known.
  double? get distanceKm => null;
  String get distance => '';
}

class ChatMessage {
  const ChatMessage(
    this.text, {
    this.id = '',
    required this.mine,
    required this.time,
    this.photoUrl,
    this.audioUrl,
    this.audioSecs = 0,
    this.reactions = const {},
  });
  final String id;
  final String text;
  final bool mine;
  final String time;
  final String? photoUrl;
  final String? audioUrl;
  final int audioSecs;

  /// uid -> emoji
  final Map<String, String> reactions;

  bool get hasPhoto => photoUrl != null;
  bool get hasAudio => audioUrl != null;
}

class Conversation {
  Conversation({
    required this.id,
    required this.otherUid,
    required this.name,
    this.tag = 'Possible match',
    this.lastTime = '',
    this.report,
  });

  final String id;
  final String otherUid;
  String name;
  String tag;
  Report? report;
  final List<ChatMessage> messages = [];
  int unread = 0;
  String lastTime;
  DateTime lastAt = DateTime(2000);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }

  String get subtitle => report == null ? tag : '${report!.title} · $tag';

  String get preview {
    if (messages.isEmpty) return 'No messages yet';
    final m = messages.last;
    if (m.hasAudio) return m.mine ? 'You: Voice message' : 'Voice message';
    if (m.hasPhoto) return m.text.isEmpty ? 'Photo' : 'Photo · ${m.text}';
    return m.mine ? 'You: ${m.text}' : m.text;
  }
}

class AppNotification {
  AppNotification({
    required this.key,
    required this.type,
    required this.title,
    required this.body,
    required this.time,
    required this.icon,
    this.unread = false,
    this.conversation,
    this.openMatches = false,
  });

  final String key;
  final NotifType type;
  final String title;
  final String body;
  final String time;
  final IconData icon;
  final String? conversation;
  final bool openMatches;
  final bool unread;
  String get section => 'NEW';
}

/// Unfinished "New report" form, kept in memory only.
class ReportDraft {
  ReportDraft({
    required this.type,
    required this.title,
    required this.category,
    required this.color,
    required this.brand,
    required this.description,
    required this.place,
    required this.detail,
    required this.date,
    required this.photos,
  });

  final ReportType type;
  final String title;
  final String? category;
  final String? color;
  final String brand;
  final String description;
  final String place;
  final String detail;
  final DateTime date;
  final List<String> photos;
}

/// All app data. Everything comes live from Firebase.
class AppStore extends ChangeNotifier {
  AppStore() {
    FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  final _db = FirebaseFirestore.instance;
  final List<Report> reports = [];
  final List<Conversation> conversations = [];
  final List<AppNotification> notifications = [];
  ReportDraft? draft;

  /// Id of the chat that is open on screen (no alert for it).
  String? activeChatId;

  final List<StreamSubscription> _subs = [];
  final Map<String, int> _lastUnread = {};
  final Set<String> _knownMatchIds = {};
  bool _chatsReady = false;
  bool _matchesReady = false;
  final Map<String, StreamSubscription> _msgSubs = {};
  final Map<String, Conversation> _chats = {};
  final Set<String> _readKeys = {};
  List<Map<String, dynamic>> _matchDocs = [];
  List<String> _saved = []; // report ids, oldest first
  Map<String, dynamic> _settings = {};

  // ---------- Current user ----------

  User? get _user => FirebaseAuth.instance.currentUser;
  String get uid => _user?.uid ?? '';
  String get userName {
    final n = _user?.displayName;
    if (n != null && n.trim().isNotEmpty) return n;
    final e = _user?.email ?? '';
    return e.contains('@') ? e.split('@').first : '';
  }

  String get firstName => userName.split(' ').first;
  String get userEmail => _user?.email ?? '';
  String get joined {
    final t = _user?.metadata.creationTime ?? DateTime.now();
    return '${_months[t.month - 1]} ${t.year}';
  }

  String get userInitials => userName
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
      .join();

  // ---------- Lists used by the screens ----------

  List<Report> get mine => reports.where((r) => r.mine).toList();

  /// Active reports from other people, newest first.
  List<Report> get community {
    final list = reports
        .where((r) => !r.mine && r.status == ReportStatus.active)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  int get unreadConversations =>
      conversations.where((c) => c.unread > 0).length;
  int get unreadNotifications => notifications.where((n) => n.unread).length;

  // ---------- Live listeners ----------

  void _onUser(User? user) {
    for (final s in _subs) {
      s.cancel();
    }
    for (final s in _msgSubs.values) {
      s.cancel();
    }
    _subs.clear();
    _msgSubs.clear();
    _chats.clear();
    _lastUnread.clear();
    _knownMatchIds.clear();
    _chatsReady = false;
    _matchesReady = false;
    reports.clear();
    conversations.clear();
    _matchDocs = [];
    _saved = [];
    _settings = {};
    notifyListeners();
    if (user == null) return;

    _subs.add(_db.collection('users').doc(user.uid).snapshots().listen((doc) {
      final data = doc.data() ?? {};
      _saved = List<String>.from(data['saved'] ?? const []);
      _settings = Map<String, dynamic>.from(data['settings'] ?? {});
      notifyListeners();
    }));

    _subs.add(_db
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snap) {
      reports
        ..clear()
        ..addAll(snap.docs.map((d) => Report.fromDoc(d, user.uid)));
      _linkMatches();
      for (final c in _chats.values) {
        c.report = _reportById(c.id.split('_').last);
      }
      notifyListeners();
    }));

    _subs.add(_db
        .collection('matches')
        .where('userIds', arrayContains: user.uid)
        .snapshots()
        .listen((snap) {
      _matchDocs = snap.docs.map((d) => d.data()).toList();
      _linkMatches();
      _alertNewMatches(snap);
      notifyListeners();
    }));

    _subs.add(_db
        .collection('chats')
        .where('userIds', arrayContains: user.uid)
        .snapshots()
        .listen((snap) => _applyChats(snap, user.uid)));
  }

  Report? _reportById(String? id) {
    for (final r in reports) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Shows a phone notification for matches that appear while the app runs.
  void _alertNewMatches(QuerySnapshot<Map<String, dynamic>> snap) {
    if (_matchesReady && setting('matchAlerts')) {
      for (final d in snap.docs) {
        if (_knownMatchIds.contains(d.id)) continue;
        final m = d.data();
        final lost = _reportById(m['lostId'] as String?);
        final found = _reportById(m['foundId'] as String?);
        final mineReport = (lost != null && lost.mine) ? lost : found;
        final score = ((m['score'] ?? 0) as num).toInt();
        NotificationService.instance.show(
          mineReport == null
              ? 'New possible match'
              : 'Possible match for ${mineReport.title}',
          'A $score% match was found. Tap to review it.',
          payload: mineReport == null ? null : 'match:${mineReport.id}',
        );
      }
    }
    _knownMatchIds
      ..clear()
      ..addAll(snap.docs.map((d) => d.id));
    _matchesReady = true;
  }

  /// Attaches each match to the reports that belong to the current user.
  void _linkMatches() {
    for (final r in reports) {
      r.matches.clear();
    }
    for (final m in _matchDocs) {
      final lost = _reportById(m['lostId'] as String?);
      final found = _reportById(m['foundId'] as String?);
      if (lost == null || found == null) continue;
      final score = ((m['score'] ?? 0) as num).toInt();
      final why = (m['why'] ?? '') as String;
      if (lost.mine) lost.matches.add(MatchInfo(found, why, score: score));
      if (found.mine) found.matches.add(MatchInfo(lost, why, score: score));
    }
    for (final r in reports) {
      r.matches.sort((a, b) => b.score.compareTo(a.score));
    }
  }

  // ---------- Reports ----------

  Future<String> addReport({
    required ReportType type,
    required String title,
    required String category,
    required String color,
    required String brand,
    required String description,
    required String place,
    required String detail,
    required DateTime date,
    required List<String> photoUrls,
  }) async {
    final ref = await _db.collection('reports').add({
      'userId': _user!.uid,
      'type': type.name,
      'title': title,
      'category': category,
      'color': color,
      'brand': brand,
      'description': description,
      'place': place,
      'detail': detail,
      'date': Timestamp.fromDate(date),
      'photoUrls': photoUrls,
      'createdAt': FieldValue.serverTimestamp(),
      'status': ReportStatus.active.name,
      'reporter': userName,
      'reporterSince': joined,
    });
    unawaited(MatchService.instance.run(ref.id));
    return ref.id;
  }

  Future<void> resolve(Report r) => _db
      .collection('reports')
      .doc(r.id)
      .update({'status': ReportStatus.resolved.name});

  Future<void> delete(Report r) => _db.collection('reports').doc(r.id).delete();

  void saveDraft(ReportDraft d) {
    draft = d;
    notifyListeners();
  }

  void clearDraft() {
    draft = null;
    notifyListeners();
  }

  // ---------- Saved items ----------

  bool isSaved(Report r) => _saved.contains(r.id);

  /// Saved reports, most recently saved first.
  List<Report> get savedReports => [
        for (final id in _saved.reversed)
          if (_reportById(id) != null) _reportById(id)!,
      ];

  Future<void> toggleSaved(Report r) {
    final saving = !isSaved(r);
    saving ? _saved.add(r.id) : _saved.remove(r.id);
    notifyListeners();
    return _db.collection('users').doc(_user!.uid).set({
      'saved': saving
          ? FieldValue.arrayUnion([r.id])
          : FieldValue.arrayRemove([r.id]),
    }, SetOptions(merge: true));
  }

  // ---------- Settings ----------

  static const _settingDefaults = {
    'matchAlerts': true,
    'messageAlerts': true,
    'updateAlerts': true,
    'approxLocation': true,
    'showEmail': false,
    'readReceipts': false,
  };

  bool setting(String key) =>
      (_settings[key] ?? _settingDefaults[key] ?? false) as bool;

  Future<void> setSetting(String key, bool value) {
    _settings[key] = value;
    notifyListeners();
    return _db.collection('users').doc(_user!.uid).set({
      'settings': {key: value},
    }, SetOptions(merge: true));
  }

  /// Deletes the user's reports, profile and account.
  Future<void> deleteAccount() async {
    final user = _user!;
    for (final r in mine) {
      await _db.collection('reports').doc(r.id).delete();
    }
    await _db.collection('users').doc(user.uid).delete();
    await user.delete();
  }

  // ---------- Chat ----------

  String _fmtTime(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  Conversation _chat(String id, String other, String name) =>
      _chats.putIfAbsent(id, () {
        final c = Conversation(id: id, otherUid: other, name: name);
        _watchMessages(c);
        return c;
      });

  void _watchMessages(Conversation c) {
    final me = _user?.uid;
    _msgSubs[c.id] = _db
        .collection('chats')
        .doc(c.id)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .listen((snap) {
      c.messages
        ..clear()
        ..addAll(snap.docs.map((d) {
          final m = d.data();
          final t = (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
          return ChatMessage(
            (m['text'] ?? '') as String,
            id: d.id,
            mine: m['senderId'] == me,
            time: _fmtTime(t),
            photoUrl: m['photoUrl'] as String?,
            audioUrl: m['audioUrl'] as String?,
            audioSecs: ((m['audioSecs'] ?? 0) as num).toInt(),
            reactions: Map<String, String>.from(
                (m['reactions'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ??
                    const {}),
          );
        }));
      notifyListeners();
    });
  }

  void _applyChats(QuerySnapshot<Map<String, dynamic>> snap, String me) {
    final live = <Conversation>[];
    for (final d in snap.docs) {
      final m = d.data();
      final lastAt = (m['lastAt'] as Timestamp?)?.toDate();
      if (lastAt == null) continue; // no messages yet
      final ids = List<String>.from(m['userIds'] ?? []);
      final other = ids.firstWhere((i) => i != me, orElse: () => me);
      final names = Map<String, dynamic>.from(m['names'] ?? {});
      final c = _chat(d.id, other, (names[other] ?? 'User') as String);
      c.name = (names[other] ?? 'User') as String;
      var unread = ((m['unread_$me'] ?? 0) as num).toInt();
      if (d.id == activeChatId && unread > 0) {
        // The chat is open on screen, so these are already read.
        unread = 0;
        unawaited(_db
            .collection('chats')
            .doc(d.id)
            .update({'unread_$me': 0}).catchError((_) {}));
      } else if (_chatsReady &&
          unread > (_lastUnread[d.id] ?? 0) &&
          setting('messageAlerts')) {
        NotificationService.instance.show(
          'New message from ${names[other] ?? 'User'}',
          (m['lastMessage'] ?? 'Sent you a message') as String,
          payload: 'chat:${d.id}',
        );
      }
      _lastUnread[d.id] = unread;
      c.unread = unread;
      final now = DateTime.now();
      final today = lastAt.year == now.year &&
          lastAt.month == now.month &&
          lastAt.day == now.day;
      c.lastTime = today ? _fmtTime(lastAt) : fmtShort(lastAt);
      c.lastAt = lastAt;
      c.report = _reportById(m['reportId'] as String?);
      live.add(c);
    }
    _chatsReady = true;
    live.sort((a, b) => b.lastAt.compareTo(a.lastAt));
    conversations
      ..clear()
      ..addAll(live);
    notifyListeners();
  }

  Conversation? conversationByName(String name) {
    for (final c in conversations) {
      if (c.name == name) return c;
    }
    return null;
  }

  /// Opens (or creates) the chat with the owner of [r].
  Future<Conversation> conversationFor(Report r) async {
    final me = _user!.uid;
    final id = '${([me, r.userId]..sort()).join('_')}_${r.id}';
    await _db.collection('chats').doc(id).set({
      'userIds': [me, r.userId],
      'names': {me: userName, r.userId: r.reporter},
      'reportId': r.id,
      'reportTitle': r.title,
    }, SetOptions(merge: true));
    final c = _chat(id, r.userId, r.reporter);
    c.report = r;
    return c;
  }

  Future<void> openConversation(Conversation c) async {
    final me = _user?.uid;
    if (me == null) return;
    c.unread = 0;
    notifyListeners();
    try {
      await _db.collection('chats').doc(c.id).update({'unread_$me': 0});
    } catch (_) {}
  }

  Future<void> send(
    Conversation c,
    String text, {
    String? photoUrl,
    String? audioUrl,
    int audioSecs = 0,
  }) async {
    final me = _user?.uid;
    if (me == null || (text.isEmpty && photoUrl == null && audioUrl == null)) {
      return;
    }
    final ref = _db.collection('chats').doc(c.id);
    await ref.collection('messages').add({
      'senderId': me,
      'text': text,
      'photoUrl': photoUrl,
      'audioUrl': audioUrl,
      'audioSecs': audioSecs,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final last = audioUrl != null
        ? 'Voice message'
        : photoUrl != null
            ? (text.isEmpty ? 'Photo' : 'Photo · $text')
            : text;
    await ref.update({
      'lastAt': FieldValue.serverTimestamp(),
      'lastMessage': last,
      'unread_${c.otherUid}': FieldValue.increment(1),
    });
  }

  /// Adds [emoji] as my reaction to [m]; the same emoji again removes it.
  Future<void> react(Conversation c, ChatMessage m, String emoji) {
    final me = _user?.uid;
    if (me == null || m.id.isEmpty) return Future.value();
    final remove = m.reactions[me] == emoji;
    return _db
        .collection('chats')
        .doc(c.id)
        .collection('messages')
        .doc(m.id)
        .update({'reactions.$me': remove ? FieldValue.delete() : emoji});
  }

  // ---------- Notifications (built from matches and unread chats) ----------

  void markAllRead() {
    for (final n in notifications) {
      _readKeys.add(n.key);
    }
    notifyListeners();
  }

  void markRead(AppNotification n) {
    _readKeys.add(n.key);
    notifyListeners();
  }

  void _buildNotifications() {
    notifications.clear();
    for (final c in conversations) {
      if (c.unread <= 0 || !setting('messageAlerts')) continue;
      final key = 'c:${c.id}:${c.unread}';
      notifications.add(AppNotification(
        key: key,
        type: NotifType.message,
        title: 'New message from ${c.name}',
        body: c.preview,
        time: c.lastTime,
        icon: Icons.chat_bubble_outline,
        conversation: c.name,
        unread: !_readKeys.contains(key),
      ));
    }
    for (final r in mine) {
      if (r.matches.isEmpty || !setting('matchAlerts')) continue;
      final key = 'm:${r.id}:${r.matches.length}';
      notifications.add(AppNotification(
        key: key,
        type: NotifType.match,
        title: 'Possible match for ${r.title}',
        body: '${r.matches.length} possible '
            '${r.matches.length == 1 ? 'match' : 'matches'} · '
            'best ${r.matches.first.score}%',
        time: 'Now',
        icon: Icons.center_focus_weak,
        openMatches: true,
        unread: !_readKeys.contains(key),
      ));
    }
  }

  @override
  void notifyListeners() {
    _buildNotifications();
    super.notifyListeners();
  }
}

final store = AppStore();
