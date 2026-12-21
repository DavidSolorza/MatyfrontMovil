class AbuelaReminderItem {
  final String time;
  final String title;
  final String subtitle;
  final String? reminderDate;

  const AbuelaReminderItem({
    required this.time,
    required this.title,
    required this.subtitle,
    this.reminderDate,
  });
}

class AbuelaSyncState {
  final bool loading;
  final String? error;
  final List<AbuelaReminderItem> reminders;
  final List<String> todayAppointments;

  const AbuelaSyncState({
    this.loading = false,
    this.error,
    this.reminders = const [],
    this.todayAppointments = const [],
  });
}
