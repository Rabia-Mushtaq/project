import '../models/user_model.dart';

final List<UserModel> mockUsers = [
  UserModel(
    userId: 'u_101',
    userName: 'Unabia Sahar',
    email: 'unabia.sahar@kfueit.edu.pk',
    role: 'Lead Researcher / BSCS Student',
    studentId: 'Cosc232101011',
    avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200',
    createdAt: DateTime(2026, 1, 15),
  ),
  UserModel(
    userId: 'u_102',
    userName: 'Rabia Mushtaq',
    email: 'rabia.mushtaq@kfueit.edu.pk',
    role: 'Co-Researcher / BSCS Student',
    studentId: 'Cosc232101037',
    avatarUrl: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=200',
    createdAt: DateTime(2026, 1, 16),
  ),
  UserModel(
    userId: 'u_103',
    userName: 'Mam Humaira Anwer',
    email: 'humaira.anwer@kfueit.edu.pk',
    role: 'Project Supervisor / Faculty',
    studentId: 'FACULTY-CS-04',
    avatarUrl: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=200',
    createdAt: DateTime(2025, 9, 1),
  ),
];
