import '../../../../data/repositories/community_repository.dart';
import '../../../../domain/models/course_progress.dart';

typedef PendingSubmission = ({String id, String title, int count});

Future<List<PendingSubmission>> loadPendingSubmissions(
  ApiCommunityRepository repository,
  String courseId,
) async {
  final client = repository.client.dio;
  final root = '/course-portal/$courseId/weekly';
  final content = (await client.get<Map<String, dynamic>>(root)).data;
  if (content?['canReview'] != true) return [];
  final activities = courseRows(
    content?['items'],
  ).where((item) => item['kind'] == 'activity').toList();

  Future<PendingSubmission> pendingFor(Map<String, dynamic> activity) async {
    final id = activity['id'] as String;
    final response = await client.get<List<dynamic>>(
      '$root/activities/$id/submissions',
    );
    final pending = courseRows(response.data).where(
      (row) =>
          row['gradable'] != false &&
          row['score'] == null &&
          courseRows(row['attempts']).isNotEmpty,
    );
    return (id: id, title: activity['title'] as String, count: pending.length);
  }

  // Limit concurrent roster requests for courses with many activities.
  const batchSize = 4;
  final result = <PendingSubmission>[];
  for (var offset = 0; offset < activities.length; offset += batchSize) {
    final batch = await Future.wait(
      activities.skip(offset).take(batchSize).map(pendingFor),
    );
    result.addAll(batch.where((activity) => activity.count > 0));
  }
  return result;
}
