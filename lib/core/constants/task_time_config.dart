class TaskTimeConfig {
  // Configurable default estimated completion times in minutes based on difficulty
  static const int easyMinutes = 30;
  static const int mediumMinutes = 60;
  static const int hardMinutes = 120;

  static int defaultMinutesFor(String difficultyOrPriority) {
    switch (difficultyOrPriority.trim().toLowerCase()) {
      case 'easy':
      case 'low':
        return easyMinutes;
      case 'hard':
      case 'high':
        return hardMinutes;
      case 'medium':
      default:
        return mediumMinutes;
    }
  }

  static String formatMinutes(int minutes) {
    if (minutes < 60) {
      return '${minutes}m';
    }
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    if (remainingMinutes == 0) {
      return '${hours}h';
    }
    return '${hours}h ${remainingMinutes}m';
  }
}
