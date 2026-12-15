import 'catalog_models.dart';
import 'json.dart';

/// One in-app notification (GET /v1/notifications). The website writes them
/// (course approved, certificate ready, booking, training teacher…).
class AppNotification {
  final int id;
  final String type; // the website's type, e.g. course_approved
  final String kind; // icon group: course, course_rejected, account, welcome, certificate, booking, training, gift, order, message, general
  final String title;
  final String message;
  final bool recent; // less than 7 days old (the website's bell dot)
  final DateTime? date;

  const AppNotification({
    required this.id,
    required this.title,
    this.type = '',
    this.kind = 'general',
    this.message = '',
    this.recent = false,
    this.date,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: J.integer(j['id']),
        type: J.str(j['type']),
        kind: J.str(j['kind'], 'general'),
        title: J.str(j['title'], 'Notification'),
        message: J.str(j['message']),
        recent: J.boolean(j['recent']),
        date: J.time(j['date']),
      );
}

class NotificationsPage {
  final Paged<AppNotification> page;
  final int latestId;
  const NotificationsPage(this.page, this.latestId);

  factory NotificationsPage.from(List<dynamic> data, Map<String, dynamic>? meta) =>
      NotificationsPage(Paged.from(data, meta, AppNotification.fromJson), J.integer(meta?['latest_id']));
}

/// GET /v1/notifications/summary – the badge.
class NotificationSummary {
  final int unread;
  final int latestId;
  final int total;
  const NotificationSummary({this.unread = 0, this.latestId = 0, this.total = 0});

  factory NotificationSummary.fromJson(Map<String, dynamic> j) => NotificationSummary(
        unread: J.integer(j['unread']),
        latestId: J.integer(j['latest_id']),
        total: J.integer(j['total']),
      );
}
