import 'dart:math';
import '../../l10n/locale.dart';
import 'package:timezone/timezone.dart' as tz;
import 'community.dart';
import 'personal_profile.dart';

class PlannedReminder {
  const PlannedReminder({
    required this.when,
    required this.title,
    required this.body,
    required this.destination,
    this.daily = false,
  });
  final tz.TZDateTime when;
  final String title, body, destination;
  final bool daily;
}

List<PlannedReminder> reminderPlan({
  required List<Member> members,
  required List<ServiceAssignment> assignments,
  required String birthdayTimezone,
  required DateTime now,
  bool birthdays = true,
  bool service = true,
  bool devotional = false,
  bool encouragement = false,
}) {
  final planned = <PlannedReminder>[];
  void add(PlannedReminder reminder) {
    if (reminder.when.isAfter(now) &&
        reminder.when.difference(now) <= const Duration(days: 31)) {
      planned.add(reminder);
    }
  }

  if (devotional || encouragement) {
    final location = tz.getLocation(birthdayTimezone);
    final local = tz.TZDateTime.from(now, location);
    if (devotional) {
      final today = tz.TZDateTime(
        location,
        local.year,
        local.month,
        local.day,
        19,
      );
      add(
        PlannedReminder(
          when: today.isAfter(now)
              ? today
              : tz.TZDateTime(
                  location,
                  local.year,
                  local.month,
                  local.day + 1,
                  19,
                ),
          title: tr('Un momento con Dios'),
          body: tr('Haz un espacio para tu devocional de hoy.'),
          destination: 'today',
          daily: true,
        ),
      );
    }
    if (encouragement) {
      const messages = [
        'Recuerda que Cristo te ama.',
        'Que hoy te acompañe la oración de tu comunidad.',
        'No tienes que cargar con todo. Puedes llevarlo a la oración.',
        'Que encuentres paz en lo pequeño de hoy.',
      ];
      for (var offset = 0; offset < 28; offset++) {
        final day = DateTime.utc(local.year, local.month, local.day + offset);
        final serial =
            day.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
        final random = Random(serial ~/ 4);
        if (serial % 4 != random.nextInt(4)) continue;
        add(
          PlannedReminder(
            when: tz.TZDateTime(
              location,
              day.year,
              day.month,
              day.day,
              10 + random.nextInt(7),
            ),
            title: tr('Un mensaje de ánimo'),
            body: tr(messages[random.nextInt(messages.length)]),
            destination: 'today',
          ),
        );
      }
    }
  }

  if (birthdays) {
    final location = tz.getLocation(birthdayTimezone),
        local = tz.TZDateTime.from(now, tz.getLocation(birthdayTimezone));
    for (final member in members) {
      if (member.birthday == null) continue;
      var date = nextBirthday(member.birthday!, local);
      var when = tz.TZDateTime(location, date.year, date.month, date.day, 9);
      if (!when.isAfter(now)) {
        date = nextBirthday(
          member.birthday!,
          DateTime(local.year, local.month, local.day + 1),
        );
        when = tz.TZDateTime(location, date.year, date.month, date.day, 9);
      }
      add(
        PlannedReminder(
          when: when,
          title: tr("Un día para acompañar"),
          body: tr(
            "Hoy cumple años {{p0}}. Un saludo puede alegrarle el día.",
            {'p0': member.name},
          ),
          destination: 'birthdays',
        ),
      );
    }
  }
  if (service) {
    final seen = <String>{};
    for (final assignment in assignments) {
      if (!assignment.confirmed || !seen.add(assignment.id)) continue;
      final start = assignment.startsAt;
      if (!start.isAfter(now)) continue;
      final previous = tz.TZDateTime(
        start.location,
        start.year,
        start.month,
        start.day - 1,
        19,
      );
      final midnight = tz.TZDateTime(
        start.location,
        start.year,
        start.month,
        start.day,
      );
      final early = start.subtract(const Duration(hours: 2));
      final sameDay = early.isBefore(midnight) ? midnight : early;
      final detail = tr("{{p0}}{{p1}} a las {{p2}}.", {
        'p0': assignment.ministry,
        'p1': assignment.role.isEmpty ? '' : ' · ${assignment.role}',
        'p2': assignment.time,
      });
      add(
        PlannedReminder(
          when: previous,
          title: tr("Mañana te toca servir"),
          body: detail,
          destination: 'service',
        ),
      );
      add(
        PlannedReminder(
          when: sameDay,
          title: tr("Hoy te toca servir"),
          body: detail,
          destination: 'service',
        ),
      );
    }
  }
  planned.sort((a, b) => a.when.compareTo(b.when));
  return List.unmodifiable(planned.take(60));
}
