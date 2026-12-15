/// Small date helpers (no intl package). The static data uses the website
/// format "08 Dec 2026"; later the API sends ISO dates.
class DateFmt {
  DateFmt._();

  static const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// "Today" of the static demo data. Replaced by DateTime.now() with the API.
  static final demoToday = DateTime(2026, 12, 8);

  /// 08 Dec 2026
  static String day(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';

  /// 07:30 PM
  static String time(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '${h.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
  }

  /// Parses "08 Dec 2026"; returns null for other texts ("Today", …).
  static DateTime? parse(String s) {
    final p = s.trim().split(' ');
    if (p.length != 3) return null;
    final m = months.indexOf(p[1]);
    final d = int.tryParse(p[0]);
    final y = int.tryParse(p[2]);
    if (m < 0 || d == null || y == null) return null;
    return DateTime(y, m + 1, d);
  }

  /// Is [s] inside the range (both ends included)?
  static bool inRange(String s, DateTime from, DateTime to) {
    final d = parse(s);
    if (d == null) return true;
    return !d.isBefore(DateTime(from.year, from.month, from.day)) &&
        !d.isAfter(DateTime(to.year, to.month, to.day));
  }
}
