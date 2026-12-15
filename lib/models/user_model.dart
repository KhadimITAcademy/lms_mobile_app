enum UserRole { guest, student, instructor, admin }

class UserModel {
  final int id;
  final String name;
  final String email;
  final UserRole role;
  final String username;
  final String phone;

  /// Full photo URL from the server (a placeholder picture when the user has
  /// none), or null for the demo users.
  final String? photo;
  final bool hasPhoto;
  final String biography;
  final List<String> skills;
  final String balance;

  /// Instructor application: none / pending / approved / rejected.
  final String applicationStatus;

  /// Profile links (Profile Settings).
  final String website;
  final String facebook;
  final String twitter;
  final String linkedin;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.username = '',
    this.phone = '',
    this.photo,
    this.hasPhoto = false,
    this.biography = '',
    this.skills = const [],
    this.balance = '\$0.00',
    this.applicationStatus = 'none',
    this.website = '',
    this.facebook = '',
    this.twitter = '',
    this.linkedin = '',
  });

  /// From GET /api/v1/auth/me (and login / register).
  factory UserModel.fromJson(Map<String, dynamic> j) {
    String s(String k) => j[k] == null ? '' : '${j[k]}';
    final social = j['social'] is Map ? j['social'] as Map : const {};
    String so(String k) => social[k] == null ? '' : '${social[k]}';
    return UserModel(
      website: s('website'),
      facebook: so('facebook'),
      twitter: so('twitter'),
      linkedin: so('linkedin'),
      id: (j['id'] as num?)?.toInt() ?? 0,
      name: s('name'),
      email: s('email'),
      role: roleFrom(s('role')),
      username: s('username'),
      phone: s('phone'),
      photo: j['photo'] as String?,
      hasPhoto: j['has_photo'] == true,
      biography: s('biography'),
      skills: [for (final k in (j['skills'] as List? ?? const [])) '$k'],
      applicationStatus: j['application_status'] as String? ?? 'none',
    );
  }

  static UserRole roleFrom(String role) => switch (role) {
        'student' => UserRole.student,
        'instructor' => UserRole.instructor,
        'admin' => UserRole.admin,
        _ => UserRole.guest,
      };

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length > 1 && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isEmpty ? '?' : name[0].toUpperCase();
  }

  String get roleLabel => switch (role) {
        UserRole.student => 'Student',
        UserRole.instructor => 'Instructor',
        UserRole.admin => 'Admin',
        UserRole.guest => 'Guest',
      };
}
