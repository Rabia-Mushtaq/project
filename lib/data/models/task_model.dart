import '../../core/constants/task_time_config.dart';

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
  final DateTime? completedAt;
  final DateTime? timerStartedAt;
  final int elapsedSeconds;
  final double velocityScore;
  final int estimatedMinutes;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  TaskModel({
    required this.taskId,
    required this.title,
    required this.description,
    required this.difficulty,
    String? priority,
    this.status = TaskStatus.todo,
    this.dueDate,
    this.startTime,
    this.endTime,
    this.completedAt,
    this.timerStartedAt,
    this.elapsedSeconds = 0,
    this.velocityScore = 0.0,
    int? estimatedMinutes,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
  }) : priority =
           priority ??
           (difficulty == TaskDifficulty.low
               ? 'Low'
               : (difficulty == TaskDifficulty.high ? 'High' : 'Medium')),
       estimatedMinutes =
           estimatedMinutes ??
           TaskTimeConfig.defaultMinutesFor(
             priority ??
                 (difficulty == TaskDifficulty.low
                     ? 'Low'
                     : (difficulty == TaskDifficulty.high ? 'High' : 'Medium')),
           );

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

  bool isDueOn(DateTime day) {
    final due = dueDate?.toLocal();
    if (due == null) return false;
    return due.year == day.year && due.month == day.month && due.day == day.day;
  }

  bool get isTimerRunning => timerStartedAt != null;

  int elapsedSecondsAt(DateTime now) {
    if (timerStartedAt == null) return elapsedSeconds;
    final running = now.toUtc().difference(timerStartedAt!.toUtc()).inSeconds;
    return elapsedSeconds + (running > 0 ? running : 0);
  }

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
    DateTime? completedAt,
    DateTime? timerStartedAt,
    bool clearTimerStartedAt = false,
    int? elapsedSeconds,
    double? velocityScore,
    int? estimatedMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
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
      completedAt: completedAt ?? this.completedAt,
      timerStartedAt: clearTimerStartedAt
          ? null
          : (timerStartedAt ?? this.timerStartedAt),
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      velocityScore: velocityScore ?? this.velocityScore,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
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
    'completed_at': completedAt?.toUtc().toIso8601String(),
    'timer_started_at': timerStartedAt?.toUtc().toIso8601String(),
    'timerStartedAt': timerStartedAt?.toUtc().toIso8601String(),
    'elapsed_seconds': elapsedSeconds,
    'elapsedSeconds': elapsedSeconds,
    'velocity_score': velocityScore,
    'velocityScore': velocityScore,
    'estimated_minutes': estimatedMinutes,
    'estimatedMinutes': estimatedMinutes,
    'createdAt': createdAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'updated_at': (updatedAt ?? createdAt).toIso8601String(),
    'updatedAt': (updatedAt ?? createdAt).toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'deletedAt': deletedAt?.toIso8601String(),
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

    final priorityStr =
        rawPriority ??
        (diff == TaskDifficulty.low
            ? 'Low'
            : (diff == TaskDifficulty.high ? 'High' : 'Medium'));

    DateTime? parsedDue;
    if (json['due_date'] != null) {
      parsedDue = DateTime.tryParse(json['due_date'] as String);
    } else if (json['dueDate'] != null) {
      parsedDue = DateTime.tryParse(json['dueDate'] as String);
    }

    final rawTaskId = (json['task_id'] ?? json['taskId'] ?? '') as String;

    final rawTimerStartedAt =
        json['timer_started_at'] ?? json['timerStartedAt'];
    final rawElapsed = json['elapsed_seconds'] ?? json['elapsedSeconds'];
    final rawVelocity = json['velocity_score'] ?? json['velocityScore'];
    final rawEstimated = json['estimated_minutes'] ?? json['estimatedMinutes'];
    final int estimatedMinutes =
        (rawEstimated as num?)?.toInt() ??
        TaskTimeConfig.defaultMinutesFor(priorityStr);

    return TaskModel(
      taskId: rawTaskId,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      difficulty: diff,
      priority: priorityStr,
      status: parsedStatus,
      dueDate: parsedDue,
      startTime: json['startTime'] != null
          ? DateTime.tryParse(json['startTime'] as String)
          : null,
      endTime: json['endTime'] != null
          ? DateTime.tryParse(json['endTime'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'] as String)
          : null,
      timerStartedAt: rawTimerStartedAt != null
          ? DateTime.tryParse(rawTimerStartedAt as String)
          : null,
      elapsedSeconds: (rawElapsed as num?)?.toInt() ?? 0,
      velocityScore: (rawVelocity as num?)?.toDouble() ?? 0.0,
      estimatedMinutes: estimatedMinutes,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : (json['createdAt'] != null
                ? DateTime.tryParse(json['createdAt'] as String) ??
                      DateTime.now()
                : DateTime.now()),
      updatedAt: (json['updated_at'] ?? json['updatedAt']) != null
          ? DateTime.tryParse((json['updated_at'] ?? json['updatedAt']) as String)
          : null,
      deletedAt: (json['deleted_at'] ?? json['deletedAt']) != null
          ? DateTime.tryParse((json['deleted_at'] ?? json['deletedAt']) as String)
          : null,
    );
  }
}
