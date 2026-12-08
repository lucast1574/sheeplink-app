Iterable<Map<String, dynamic>> courseRows(Object? rows) =>
    rows is List ? rows.whereType<Map<String, dynamic>>() : const [];

class CourseProgress {
  CourseProgress.fromJson(Map<String, dynamic> data)
    : id = data['_id'] as String,
      name = data['name'] as String,
      description = data['description'] as String? ?? '',
      instructor = (data['leaderId'] as Map?)?['name'] as String?,
      group = data['groupName'] as String?,
      time = data['time'] as String?,
      location = data['location'] as String?,
      average = (data['academicSummary'] as Map?)?['average'] as num?,
      attendancePercent =
          (data['academicSummary'] as Map?)?['attendancePercent'] as num?,
      absenceCount = data['absenceCount'] as int? ?? 0,
      attendanceBlocked = data['attendanceBlocked'] == true,
      results = [
        for (final row in courseRows(data['evaluations']))
          CourseEvaluation.fromJson(row),
      ],
      grades = {
        for (final row in courseRows(data['grades']))
          row['evaluationId'] as String: CourseGrade.fromJson(row),
      },
      attendance = [
        for (final row in courseRows(data['attendanceHistory']))
          (date: row['date'] as String, status: row['status'] as String),
      ];

  final String id, name, description;
  final String? instructor, group, time, location;
  final num? average, attendancePercent;
  final int absenceCount;
  final bool attendanceBlocked;
  final List<CourseEvaluation> results;
  final Map<String, CourseGrade> grades;
  final List<({String date, String status})> attendance;
}

class CourseEvaluation {
  CourseEvaluation.fromJson(Map<String, dynamic> data)
    : id = data['_id'] as String,
      name = data['name'] as String,
      maxScore = data['maxScore'] as num? ?? 20,
      date = data['date'] as String?;

  final String id, name;
  final num maxScore;
  final String? date;
}

class CourseGrade {
  CourseGrade.fromJson(Map<String, dynamic> data)
    : score = data['score'] as num,
      comment = data['comment'] as String?;

  final num score;
  final String? comment;
}
