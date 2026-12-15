import 'dart:convert';

import 'package:http/http.dart' as http;

/// Phase 7: fake /api/v1/notifications answers (shape of Api/V1/NotificationController).
/// 25 rows (ids 125 … 101, newest first), 20 a page; the 3 newest are "recent".
http.Response? notificationResponse(http.Request req) {
  final path = req.url.path;
  if (!path.contains('/v1/notifications')) return null;
  http.Response answer(Object? data, [Map<String, dynamic>? meta]) => http.Response(
        jsonEncode({'success': true, 'message': 'OK', 'data': data, 'meta': ?meta}),
        200,
        headers: {'content-type': 'application/json'},
      );
  const latest = 125, total = 25;
  if (path.endsWith('/summary')) {
    final after = int.tryParse(req.url.queryParameters['after'] ?? '');
    return answer({
      'unread': after == null ? 3 : (latest - after).clamp(0, total),
      'latest_id': latest,
      'total': total,
      'recent_days': 7,
    });
  }
  final page = int.tryParse(req.url.queryParameters['page'] ?? '1') ?? 1;
  final ids = [for (var i = 0; i < total; i++) latest - i].skip((page - 1) * 20).take(20);
  return answer([
    for (final id in ids)
      {
        'id': id,
        'type': id == latest ? 'course_approved' : (id == latest - 1 ? 'certificate_generated' : 'training_assigned'),
        'kind': id == latest ? 'course' : (id == latest - 1 ? 'certificate' : 'training'),
        'title': id == latest ? 'Course approved' : (id == latest - 1 ? 'Certificate ready' : 'Training teacher assigned'),
        'message': 'Notification $id',
        'recent': id > latest - 3,
        'date': DateTime.now().subtract(Duration(hours: latest - id)).toIso8601String(),
      },
  ], {'current_page': page, 'last_page': 2, 'per_page': 20, 'total': total, 'latest_id': latest, 'recent_days': 7});
}
