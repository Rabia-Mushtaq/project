enum TaskDifficulty { low, medium, high }

enum TaskStatus { todo, inProgress, completed }

class TaskModel {
  final String taskId;
  final String title;
  final String description;
  final TaskDifficulty difficulty;
  final String priority;
  final TaskStatus status;
  final DateTime? dueDate;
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
    String? priority,
    this.status = TaskStatus.todo,
    this.dueDate,
    this.startTime,
    this.endTime,
    this.elapsedSeconds = 0,
    this.velocityScore = 0.0,
    required this.createdAt,
  }) : priority = priority ?? (difficulty == TaskDifficulty.low ? 'Low' : (difficulty == TaskDifficulty.high ? 'High' : 'Medium'));

  String get difficultyLabel => priority;

  int get difficultyWeight {
    switch (priority.toLowerCase()) {
      case 'low':
        return 1;
      case 'high':
        return 3;
      case 'medium':
      default:
        return 2;
    }
  }

  bool get isCompleted => status == TaskStatus.completed;
  bool get isPending => status != TaskStatus.completed;

  TaskModel copyWith({
    String? taskId,
    String? title,
    String? description,
    TaskDifficulty? difficulty,
    String? priority,
    TaskStatus? status,
    DateTime? dueDate,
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
      priority: priority ?? this.priority,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      velocityScore: velocityScore ?? this.velocityScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'task_id': taskId,
    'taskId': taskId,
    'title': title,
    'description': description,
    'priority': priority,
    'difficulty': difficulty.name,
    'status': isCompleted ? 'completed' : 'pending',
    'due_date': dueDate?.toIso8601String(),
    'dueDate': dueDate?.toIso8601String(),
    'startTime': startTime?.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'elapsedSeconds': elapsedSeconds,
    'velocityScore': velocityScore,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? 'todo').toString().toLowerCase();
    TaskStatus parsedStatus;
    if (rawStatus == 'completed') {
      parsedStatus = TaskStatus.completed;
    } else if (rawStatus == 'inprogress' || rawStatus == 'in_progress') {
      parsedStatus = TaskStatus.inProgress;
    } else {
      parsedStatus = TaskStatus.todo;
    }

    final rawPriority = json['priority'] as String?;
    final rawDifficulty = json['difficulty'] as String?;

    TaskDifficulty diff = TaskDifficulty.medium;
    if (rawPriority != null) {
      if (rawPriority.toLowerCase() == 'low') diff = TaskDifficulty.low;
      if (rawPriority.toLowerCase() == 'high') diff = TaskDifficulty.high;
    } else if (rawDifficulty != null) {
      diff = TaskDifficulty.values.firstWhere(
        (e) => e.name == rawDifficulty,
        orElse: () => TaskDifficulty.medium,
      );
    }

    final priorityStr = rawPriority ?? (diff == TaskDifficulty.low ? 'Low' : (diff == TaskDifficulty.high ? 'High' : 'Medium'));

    DateTime? parsedDue;
    if (json['due_date'] != null) {
      parsedDue = DateTime.tryParse(json['due_date'] as String);
    } else if (json['dueDate'] != null) {
      parsedDue = DateTime.tryParse(json['dueDate'] as String);
    }

    final rawTaskId = (json['task_id'] ?? json['taskId'] ?? '') as String;

    return TaskModel(
      taskId: rawTaskId,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      difficulty: diff,
      priority: priorityStr,
      status: parsedStatus,
      dueDate: parsedDue,
      startTime: json['startTime'] != null ? DateTime.tryParse(json['startTime'] as String) : null,
      endTime: json['endTime'] != null ? DateTime.tryParse(json['endTime'] as String) : null,
      elapsedSeconds: json['elapsed_seconds'] as int? ?? json['elapsedSeconds'] as int? ?? 0,
      velocityScore: (json['velocityScore'] as num?)?.toDouble() ?? 0.0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now() : DateTime.now()),
    );
  }
}
