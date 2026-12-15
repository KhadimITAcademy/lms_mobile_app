import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/notification_models.dart';

/// API Phase 7: in-app notifications (student + instructor, read only).
class NotificationRepository {
  NotificationRepository._();
  static final NotificationRepository instance = NotificationRepository._();

  final _api = ApiClient.instance;

  Future<NotificationsPage> list({int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.notifications, query: {'page': page});
    return NotificationsPage.from(res.list, res.meta);
  }

  /// [after] = the last id seen on this phone (null = a new phone: the last 7 days count).
  Future<NotificationSummary> summary({int? after}) async => NotificationSummary.fromJson(
      (await _api.v1Get(ApiEndpoints.notificationsSummary, query: {'after': ?after})).map);
}
