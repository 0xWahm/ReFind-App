import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

/// Finds possible matches for a new report. Gemini scores each candidate;
/// if Gemini is unreachable a simple word-overlap check is used instead.
class MatchService {
  MatchService._();
  static final instance = MatchService._();

  // Passed at build time: --dart-define-from-file=env.json
  static const _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const _model = 'gemini-3.5-flash-lite';
  static const _minScore = 60;

  final _db = FirebaseFirestore.instance;

  Future<void> run(String reportId) async {
    final doc = await _db.collection('reports').doc(reportId).get();
    final report = doc.data();
    if (report == null) return;

    // Candidates: the opposite type, still active, same category, other users.
    final snap = await _db
        .collection('reports')
        .where('type', isEqualTo: report['type'] == 'lost' ? 'found' : 'lost')
        .where('status', isEqualTo: 'active')
        .where('category', isEqualTo: report['category'])
        .get();
    final candidates = snap.docs
        .where((d) => d.data()['userId'] != report['userId'])
        .take(15)
        .toList();
    if (candidates.isEmpty) return;

    Map<String, _Scored> scores;
    try {
      scores = await _askGemini(report, candidates);
    } catch (_) {
      scores = _offline(report, candidates);
    }

    for (final c in candidates) {
      final s = scores[c.id];
      if (s == null || s.score < _minScore) continue;
      final lostId = report['type'] == 'lost' ? reportId : c.id;
      final foundId = report['type'] == 'lost' ? c.id : reportId;
      await _db.collection('matches').doc('${lostId}_$foundId').set({
        'lostId': lostId,
        'foundId': foundId,
        'userIds': [report['userId'], c.data()['userId']],
        'score': s.score,
        'why': s.why,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  String _describe(Map<String, dynamic> r) =>
      '${r['title']} | color: ${r['color']} | brand: ${r['brand']} | '
      '${r['description']} | place: ${r['place']}';

  Future<Map<String, _Scored>> _askGemini(Map<String, dynamic> report,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> candidates) async {
    final list = candidates.map((c) => '${c.id}: ${_describe(c.data())}').join('\n');
    final prompt = 'A person reported a ${report['type']} item:\n'
        '${_describe(report)}\n\n'
        'Candidates (id: details):\n$list\n\n'
        'For every candidate give a score from 0 to 100 for how likely it is '
        'the same item, and one short sentence explaining why.';

    final response = await http
        .post(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/'
              '$_model:generateContent'),
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt}
                ]
              }
            ],
            'generationConfig': {
              'responseMimeType': 'application/json',
              'responseSchema': {
                'type': 'ARRAY',
                'items': {
                  'type': 'OBJECT',
                  'properties': {
                    'id': {'type': 'STRING'},
                    'score': {'type': 'INTEGER'},
                    'reason': {'type': 'STRING'},
                  },
                  'required': ['id', 'score', 'reason'],
                },
              },
            },
          }),
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) throw Exception('Gemini ${response.statusCode}');

    final text = jsonDecode(response.body)['candidates'][0]['content']['parts'][0]
        ['text'] as String;
    return {
      for (final item in jsonDecode(text) as List)
        item['id'] as String:
            _Scored((item['score'] as num).toInt(), item['reason'] as String),
    };
  }

  Set<String> _words(Map<String, dynamic> r) =>
      '${r['title']} ${r['brand']} ${r['color']} ${r['description']}'
          .toLowerCase()
          .split(RegExp(r'[^a-z0-9؀-ۿ]+'))
          .where((w) => w.length > 2)
          .toSet();

  Map<String, _Scored> _offline(Map<String, dynamic> report,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> candidates) {
    final mine = _words(report);
    final result = <String, _Scored>{};
    for (final c in candidates) {
      final other = _words(c.data());
      if (mine.isEmpty || other.isEmpty) continue;
      final shared = mine.intersection(other).length;
      final smaller = mine.length < other.length ? mine.length : other.length;
      result[c.id] = _Scored(
          (shared * 100 / smaller).round(), '(offline check) $shared shared words');
    }
    return result;
  }
}

class _Scored {
  const _Scored(this.score, this.why);
  final int score;
  final String why;
}
