enum TaskDifficulty { low, medium, high }

enum TaskStatus { todo, inProgress, completed }

class TaskModel {
  final String taskId;
  final String title;
  final String description;
  final TaskDifficulty difficulty;
  final TaskStatus status;
  final DateTime? startTime;
  final DateTime? endTime;
  final int elapsedSeconds;
  final double velocityScore;
  final DateTime createdAt;

  const TaskModel({
    required this.taskId,
    required this.title,
    required this.description,
    required this.difficulty,
    this.status = TaskStatus.todo,
    this.startTime,
    this.endTime,
    this.elapsedSeconds = 0,
    this.velocityScore = 0.0,
    required this.createdAt,
  });

  String get difficultyLabel {
    switch (difficulty) {
      case TaskDifficulty.low:
        return 'Low';
      case TaskDifficulty.medium:
        return 'Medium';
      case TaskDifficulty.high:
        return 'High';
    }
  }

  int get difficultyWeight {
    switch (difficulty) {
      case TaskDifficulty.low:
        return 1;
      case TaskDifficulty.medium:
        return 2;
      case TaskDifficulty.high:
        return 3;
    }
  }

  TaskModel copyWith({
    String? taskId,
    String? title,
    String? description,
    TaskDifficulty? difficulty,
    TaskStatus? status,
    DateTime? startTime,
    DateTime? endTime,
    int? elapsedSeconds,
    double? velocityScore,
    DateTime? createdAt,
  }) {
    return TaskModel(
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      description: description ?? this.description,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      velocityScore: velocityScore ?? this.velocityScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'taskId': taskId,
    'title': title,
    'description': description,
    'difficulty': difficulty.name,
    'status': status.name,
    'startTime': startTime?.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'elapsedSeconds': elapsedSeconds,
    'velocityScore': velocityScore,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
    taskId: json['taskId'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    difficulty: TaskDifficulty.values.firstWhere(
      (e) => e.name == json['difficulty'],
      orElse: () => TaskDifficulty.medium,
    ),
    status: TaskStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => TaskStatus.todo,
    ),
    startTime: json['startTime'] != null ? DateTime.parse(json['startTime'] as String) : null,
    endTime: json['endTime'] != null ? DateTime.parse(json['endTime'] as String) : null,
    elapsedSeconds: json['elapsedSeconds'] as int? ?? 0,
    velocityScore: (json['velocityScore'] as num?)?.toDouble() ?? 0.0,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
