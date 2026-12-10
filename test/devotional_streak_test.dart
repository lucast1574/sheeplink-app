import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/data/repositories/community_repository.dart';
import 'package:sheeplink/data/services/api_client.dart';
import 'package:sheeplink/domain/models/devotional_journal.dart';

void main() {
  final day = DateTime.utc(2026, 12, 10);

  test(
    'streak lasts through today, skips future entries and ends at a gap',
    () {
      final journal = DevotionalJournal(
        day: day,
        reading: '',
        reflection: '',
        completedDays: {'2026-12-11', '2026-12-09', '2026-12-08', '2026-12-06'},
      );
      expect(journal.completedToday, isFalse);
      expect(journal.streak, 2);
      final saved = journal.withSavedEntry('Salmo 23', 'Una reflexión');
      expect(saved.streak, 3);
      expect(saved.withSavedEntry('Salmo 24', 'Editado').streak, 3);
      expect(journal.streak, 2);
      expect(
        DevotionalJournal(
          day: day.add(const Duration(days: 1)),
          reading: '',
          reflection: '',
          completedDays: {'2026-12-09'},
        ).streak,
        0,
      );
    },
  );

  test(
    'journal follows pagination until the first gap for a linked pastor',
    () async {
      final dates = [
        for (var offset = 0; offset < 35; offset++)
          devotionalDateKey(day.subtract(Duration(days: offset))),
      ];
      final requests = <RequestOptions>[];
      final client = ApiClient();
      client.dio.interceptors
        ..clear()
        ..add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              requests.add(request);
              final before = request.queryParameters['before'];
              final response = switch (request.path) {
                '/personal' => {
                  'hasPrivateJournal': true,
                  'member': {'_id': 'linked-member'},
                },
                '/personal/devotionals' when request.method == 'PUT' => null,
                '/personal/devotionals' when before == '2026-12-11' => {
                  'entry': {'reading': 'Salmo 23', 'completed': true},
                  'history': [
                    for (final date in dates.take(31))
                      {'date': date, 'completed': true},
                  ],
                  'nextBefore': dates[30],
                },
                '/personal/devotionals' when before == dates[30] => {
                  'history': [
                    for (final date in dates.skip(31))
                      {'date': date, 'completed': true},
                    {'date': '2026-11-05', 'completed': false},
                  ],
                  'nextBefore': '2026-11-04',
                },
                _ => throw StateError(
                  'Unexpected journal request: ${request.uri}',
                ),
              };
              handler.resolve(
                Response(requestOptions: request, data: response),
              );
            },
          ),
        );
      final repository = ApiCommunityRepository(client);
      final journal = await repository.devotionalJournal(day);
      expect(journal.hasEntry, isTrue);
      expect(journal.streak, 35);
      expect(journal.reading, 'Salmo 23');
      await repository.saveDevotional(journal, 'Salmo 24', 'Mi reflexión');
      expect(requests.last.path, '/personal/devotionals');
      expect(requests.last.data['date'], '2026-12-10');
      expect(requests.length, 4);
    },
  );
}
