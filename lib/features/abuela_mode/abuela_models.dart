class AbuelaReminderItem {
  final String time;
  final String title;
  final String subtitle;
  final String? reminderDate;
  final String? medicationId;
  final String? scheduleId;
  final double? doseQuantity;

  const AbuelaReminderItem({
    required this.time,
    required this.title,
    required this.subtitle,
    this.reminderDate,
    this.medicationId,
    this.scheduleId,
    this.doseQuantity,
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
