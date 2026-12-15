/// Safe readers for /api/v1 JSON: a missing or wrong-typed value gives the
/// default instead of a crash (the server may add / drop fields later).
class J {
  J._();

  static String str(dynamic v, [String d = '']) =>
      v == null ? d : (v is String ? v : '$v');

  static String? strOrNull(dynamic v) {
    if (v == null) return null;
    final s = v is String ? v : '$v';
    return s.isEmpty ? null : s;
  }

  static int integer(dynamic v, [int d = 0]) => v is int
      ? v
      : v is num
          ? v.toInt()
          : int.tryParse('$v') ?? d;

  static int? integerOrNull(dynamic v) =>
      v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));

  /// An ISO date-time ("2026-12-09T13:07:46+05:00") in local time, or null.
  static DateTime? time(dynamic v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v)?.toLocal() : null;

  static double dbl(dynamic v, [double d = 0]) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? d;

  static double? dblOrNull(dynamic v) =>
      v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));

  static bool boolean(dynamic v, [bool d = false]) => v is bool
      ? v
      : v is num
          ? v != 0
          : v is String
              ? (v == '1' || v.toLowerCase() == 'true')
              : d;

  static Map<String, dynamic> map(dynamic v) =>
      v is Map<String, dynamic> ? v : const {};

  static Map<String, dynamic>? mapOrNull(dynamic v) =>
      v is Map<String, dynamic> ? v : null;

  static List<dynamic> list(dynamic v) => v is List ? v : const [];

  static List<String> strings(dynamic v) =>
      [for (final e in list(v)) if (e != null && '$e'.isNotEmpty) '$e'];

  /// A list of JSON objects turned into models.
  static List<T> objects<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
      [for (final e in list(v)) if (e is Map<String, dynamic>) f(e)];

  /// "2026-12-08T10:00:00+05:00" → "08 Dec 2026" ('' when missing).
  static String date(dynamic v) {
    final d = DateTime.tryParse(str(v));
    if (d == null) return '';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')} ${m[l.month - 1]} ${l.year}';
  }

  /// "Nov 2026" from an ISO date ('' when missing).
  static String monthYear(dynamic v) {
    final d = DateTime.tryParse(str(v));
    if (d == null) return '';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${m[d.toLocal().month - 1]} ${d.toLocal().year}';
  }

  /// "advanced" → "Advanced".
  static String title(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
