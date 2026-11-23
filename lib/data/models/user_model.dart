class UserModel {
  final String userId;
  final String email;
  final String fullName;
  final String role;
  final String? studentId;
  final bool isActive;
  final String createdAt;

  const UserModel({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    this.studentId,
    required this.isActive,
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        userId: json['user_id'] as String,
        email: json['email'] as String,
        fullName: json['full_name'] as String,
        role: json['role'] as String? ?? 'user',
        studentId: json['student_id'] as String?,
        isActive: json['is_active'] as bool? ?? true,
        createdAt: json['created_at'] as String? ?? '',
      );
}
