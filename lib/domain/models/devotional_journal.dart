String devotionalDateKey(DateTime date) =>
    date.toIso8601String().split('T').first;

class DevotionalJournal {
  DevotionalJournal({
    required this.day,
    required this.reading,
    required this.reflection,
    required Set<String> completedDays,
    this.memberId,
    this.hasEntry = false,
  }) : completedDays = Set.unmodifiable(completedDays);

  final DateTime day;
  final String reading;
  final String reflection;
  final String? memberId;
  final bool hasEntry;
  final Set<String> completedDays;

  bool get completedToday => completedDays.contains(devotionalDateKey(day));

  int get streak {
    final start = _streakStart(day, completedDays);
    return start.difference(firstMissingDay(day, completedDays)).inDays;
  }

  static DateTime _streakStart(DateTime day, Set<String> completedDays) =>
      completedDays.contains(devotionalDateKey(day))
      ? day
      : day.subtract(const Duration(days: 1));

  static DateTime firstMissingDay(DateTime day, Set<String> completedDays) {
    var candidate = _streakStart(day, completedDays);
    while (completedDays.contains(devotionalDateKey(candidate))) {
      candidate = candidate.subtract(const Duration(days: 1));
    }
    return candidate;
  }

  DevotionalJournal withSavedEntry(String reading, String reflection) =>
      DevotionalJournal(
        day: day,
        reading: reading,
        reflection: reflection,
        memberId: memberId,
        hasEntry: true,
        completedDays: hasEntry
            ? completedDays
            : {...completedDays, devotionalDateKey(day)},
      );
}
