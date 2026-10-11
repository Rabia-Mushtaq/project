class UserModel {
  final String userId;
  final String userName;
  final String email;
  final String role;
  final String? studentId;
  final String avatarUrl;
  final DateTime createdAt;

  const UserModel({
    required this.userId,
    required this.userName,
    required this.email,
    required this.role,
    this.studentId,
    required this.avatarUrl,
    required this.createdAt,
  });

  UserModel copyWith({
    String? userId,
    String? userName,
    String? email,
    String? role,
    String? studentId,
    String? avatarUrl,
    DateTime? createdAt,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      email: email ?? this.email,
      role: role ?? this.role,
      studentId: studentId ?? this.studentId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'userName': userName,
    'email': email,
    'role': role,
    'studentId': studentId,
    'avatarUrl': avatarUrl,
    'createdAt': createdAt.toIso8601String(),
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    userId: json['userId'] as String,
    userName: json['userName'] as String,
    email: json['email'] as String,
    role: json['role'] as String,
    studentId: json['studentId'] as String?,
    avatarUrl: json['avatarUrl'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
