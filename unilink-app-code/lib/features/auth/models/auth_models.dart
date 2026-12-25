class TagModel {
  final int id;
  final String name;
  final String category;
  final bool isPreset;

  const TagModel({
    required this.id,
    required this.name,
    required this.category,
    required this.isPreset,
  });

  factory TagModel.fromJson(Map<String, dynamic> json) {
    return TagModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'INTEREST',
      isPreset: json['isPreset'] == true,
    );
  }
}

class UserProfileModel {
  final int userId;
  final String nickname;
  final String? avatarUrl;
  final String? coverUrl;
  final String gender;
  final String? birthday;
  final String? school;
  final String? majorOrJob;
  final String? city;
  final String? bio;
  final String? currentStatus;
  final List<TagModel> tags;

  const UserProfileModel({
    required this.userId,
    required this.nickname,
    this.avatarUrl,
    this.coverUrl,
    required this.gender,
    this.birthday,
    this.school,
    this.majorOrJob,
    this.city,
    this.bio,
    this.currentStatus,
    this.tags = const [],
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final rawTags = (json['tags'] as List?) ?? const [];
    return UserProfileModel(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      nickname: json['nickname']?.toString() ?? '',
      avatarUrl: json['avatarUrl']?.toString(),
      coverUrl: json['coverUrl']?.toString(),
      gender: json['gender']?.toString() ?? 'UNKNOWN',
      birthday: json['birthday']?.toString(),
      school: json['school']?.toString(),
      majorOrJob: json['majorOrJob']?.toString(),
      city: json['city']?.toString(),
      bio: json['bio']?.toString(),
      currentStatus: json['currentStatus']?.toString(),
      tags: rawTags
          .whereType<Map>()
          .map((e) => TagModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class MeUser {
  final int id;
  final String username;
  final String phone;
  final String? email;
  final String role;
  final bool onboardingDone;
  final UserProfileModel profile;

  const MeUser({
    required this.id,
    required this.username,
    required this.phone,
    this.email,
    required this.role,
    required this.onboardingDone,
    required this.profile,
  });

  String get displayName => profile.nickname.trim().isNotEmpty ? profile.nickname.trim() : username;

  factory MeUser.fromJson(Map<String, dynamic> json) {
    final profileMap = json['profile'] is Map
        ? Map<String, dynamic>.from(json['profile'] as Map)
        : <String, dynamic>{'userId': json['id'], 'nickname': json['username']};
    return MeUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      role: json['role']?.toString() ?? 'USER',
      onboardingDone: json['onboardingDone'] == true,
      profile: UserProfileModel.fromJson(profileMap),
    );
  }
}

class AuthResult {
  final String token;
  final MeUser user;

  const AuthResult({required this.token, required this.user});

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      token: json['token']?.toString() ?? '',
      user: MeUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
    );
  }
}

enum AuthStatus {
  unknown,
  unauthenticated,
  needsOnboarding,
  authenticated,
}

class AuthState {
  final AuthStatus status;
  final MeUser? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    required this.status,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  const AuthState.unknown() : this(status: AuthStatus.unknown);
  const AuthState.unauthenticated({String? errorMessage})
      : this(status: AuthStatus.unauthenticated, errorMessage: errorMessage);
  const AuthState.needsOnboarding(MeUser user)
      : this(status: AuthStatus.needsOnboarding, user: user);
  const AuthState.authenticated(MeUser user)
      : this(status: AuthStatus.authenticated, user: user);
}
