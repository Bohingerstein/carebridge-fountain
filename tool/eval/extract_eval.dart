// AI extraction accuracy (TRD §11). Calls the deployed extract-care-info function in
// organizer-only eval mode (no database writes) and scores type, due time and assignee.
//
//   dart run tool/eval/extract_eval.dart
//
// Reads SUPABASE_URL / SUPABASE_ANON_KEY from .env. Logs in with the demo organizer
// (override with EVAL_EMAIL / EVAL_PASSWORD). Each run makes 28 real API calls (~$0.11).
import 'dart:convert';
import 'dart:io';

const _recipientId = '22222222-2222-4222-8222-000000000001';
const _target = 0.85;

Future<void> main() async {
  final env = _readEnv('.env');
  final url = env['SUPABASE_URL']!;
  final key = env['SUPABASE_ANON_KEY']!;
  final email = Platform.environment['EVAL_EMAIL'] ?? 'ayse@example.com';
  final password = Platform.environment['EVAL_PASSWORD'] ?? 'CareBridge2026!';

  final dataset = jsonDecode(File('tool/eval/messages.json').readAsStringSync()) as Map<String, Object?>;
  final now = dataset['now']! as String;
  final cases = (dataset['cases']! as List).cast<Map<String, Object?>>();

  final http = HttpClient();
  final token = (await _post(http, '$url/auth/v1/token?grant_type=password', key, null,
      {'email': email, 'password': password}))['access_token']! as String;

  final members = await _get(http,
      '$url/rest/v1/circle_members?select=id,profiles!circle_members_user_id_fkey(full_name)'
      '&recipient_id=eq.$_recipientId', key, token);
  final nameOf = {
    for (final m in members.cast<Map<String, Object?>>())
      m['id']! as String: (m['profiles']! as Map<String, Object?>)['full_name']! as String,
  };

  var correct = 0;
  var total = 0;
  final latencies = <int>[];

  for (final c in cases) {
    final res = await _post(http, '$url/functions/v1/extract-care-info', key, token, {
      'eval': {'recipient_id': _recipientId, 'text': c['text'], 'now': now},
    });
    final proposal = res['proposal'] as Map<String, Object?>?;
    if (proposal == null) {
      stdout.writeln('✗ ${c['id']}: ${jsonEncode(res)}');
      final expectedCount = (c['expected']! as List).length;
      total += expectedCount == 0 ? 1 : expectedCount * 3;
      continue;
    }
    latencies.add(res['latency_ms']! as int);

    final predicted = (proposal['items']! as List).cast<Map<String, Object?>>().map((p) => {
          'type': p['type'],
          'due': (p['due_at'] as String?)?.substring(0, 16),
          'assignee': nameOf[p['assignee_member_id']],
          if ('${p['type']}'.startsWith('attention')) 'title': p['title'],
          if ('${p['type']}'.startsWith('attention')) 'category': p['attention_category'],
          if ('${p['type']}'.startsWith('attention')) 'source': p['attention_source'],
        }).toList();
    final expected = (c['expected']! as List).cast<Map<String, Object?>>();

    final (caseCorrect, caseTotal) = _score(expected, predicted);
    correct += caseCorrect;
    total += caseTotal;
    final mark = caseCorrect == caseTotal ? '✓' : '✗';
    stdout.writeln('$mark ${c['id']}: $caseCorrect/$caseTotal  predicted=${jsonEncode(predicted)}');
  }
  http.close();

  latencies.sort();
  final accuracy = total == 0 ? 0.0 : correct / total;
  final p95 = latencies.isEmpty ? 0 : latencies[(latencies.length * 0.95).ceil() - 1];
  stdout.writeln('\nAccuracy: $correct/$total = ${(accuracy * 100).toStringAsFixed(1)}% '
      '(target ${(_target * 100).toInt()}%) · latency p95 ${p95}ms');
  exit(accuracy >= _target ? 0 : 1);
}

/// Greedy match on type first; each expected item scores type, due and assignee.
/// Extra predicted items count as three wrong fields. An empty expectation scores
/// one point when nothing is predicted.
(int, int) _score(List<Map<String, Object?>> expected, List<Map<String, Object?>> predicted) {
  if (expected.isEmpty) return predicted.isEmpty ? (1, 1) : (0, 1 + predicted.length * 3);

  final pool = [...predicted];
  var correct = 0;
  for (final e in expected) {
    final i = pool.indexWhere((p) => p['type'] == e['type']);
    final match = i >= 0 ? pool.removeAt(i) : (pool.isNotEmpty ? pool.removeAt(0) : null);
    if (match == null) continue;
    if (match['type'] == e['type']) correct++;
    if (match['due'] == e['due']) correct++;
    if (match['assignee'] == e['assignee']) correct++;
  }
  return (correct, expected.length * 3 + pool.length * 3);
}

Map<String, String> _readEnv(String path) => {
      for (final line in File(path).readAsLinesSync())
        if (line.contains('=') && !line.trimLeft().startsWith('#'))
          line.substring(0, line.indexOf('=')).trim(): line.substring(line.indexOf('=') + 1).trim(),
    };

Future<Map<String, Object?>> _post(
    HttpClient http, String url, String key, String? token, Object body) async {
  final req = await http.postUrl(Uri.parse(url));
  req.headers.set('apikey', key);
  if (token != null) req.headers.set('Authorization', 'Bearer $token');
  req.headers.contentType = ContentType.json;
  req.add(utf8.encode(jsonEncode(body)));
  final res = await req.close();
  return jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, Object?>;
}

Future<List<Object?>> _get(HttpClient http, String url, String key, String token) async {
  final req = await http.getUrl(Uri.parse(url));
  req.headers.set('apikey', key);
  req.headers.set('Authorization', 'Bearer $token');
  final res = await req.close();
  return jsonDecode(await res.transform(utf8.decoder).join()) as List<Object?>;
}
