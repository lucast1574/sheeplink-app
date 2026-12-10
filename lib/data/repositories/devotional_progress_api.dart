import '../services/api_client.dart';

class DevotionalProgressApi {
  DevotionalProgressApi(this.client);
  final ApiClient client;
  static const _root = '/personal/devotionals/streak';

  Future<DevotionalProgress> progress() async => DevotionalProgress(
    (await client.dio.get<Map<String, dynamic>>('$_root/progress')).data!,
  );

  Future<DevotionalRanking> ranking() async => DevotionalRanking(
    (await client.dio.get<Map<String, dynamic>>(_root)).data!,
  );

  Future<DevotionalRecoveryOffer?> recoveryOffer() async {
    final response = await client.dio.get<Map<String, dynamic>>(
      '$_root/recovery',
    );
    final data = response.data;
    if (data == null || data['paid'] == true || data['available'] != true) {
      return null;
    }
    return DevotionalRecoveryOffer(
      day: data['day'] as String,
      amount: data['amount'] as int,
      currency: data['currency'] as String,
    );
  }

  Future<Uri> openRecoveryCheckout(String day) async {
    final response = await client.dio.post<Map<String, dynamic>>(
      '$_root/recovery',
      data: {'day': day},
    );
    final url = Uri.parse(response.data!['url'] as String);
    if (url.scheme != 'https' || url.host != 'checkout.stripe.com') {
      throw const FormatException('Invalid recovery checkout URL');
    }
    return url;
  }

  Future<DevotionalProgress> setMission(
    String key,
    bool done, {
    String? reflection,
  }) async => DevotionalProgress(
    (await client.dio.put<Map<String, dynamic>>(
      '$_root/progress/mission',
      data: {'key': key, 'done': done, 'reflection': ?reflection},
    )).data!,
  );

  Future<List<DevotionalChallenge>> challenges() async => _challenges(
    (await client.dio.get<List<dynamic>>('$_root/challenges')).data!,
  );

  Future<List<DevotionalChallenge>> join(String id) async => _challenges(
    (await client.dio.post<List<dynamic>>('$_root/challenges/$id/join')).data!,
  );

  List<DevotionalChallenge> _challenges(List<dynamic> rows) => [
    for (final row in rows.cast<Map<String, dynamic>>())
      DevotionalChallenge(row),
  ];
}

class DevotionalRecoveryOffer {
  const DevotionalRecoveryOffer({
    required this.day,
    required this.amount,
    required this.currency,
  });

  final String day, currency;
  final int amount;
}

class DevotionalRanking {
  DevotionalRanking(Map<String, dynamic> data)
    : top = (data['top'] as List)
          .cast<Map<String, dynamic>>()
          .map(
            (row) => (
              position: row['position'] as int,
              name: row['name'] as String,
              days: row['days'] as int,
              isYou: row['isYou'] as bool,
            ),
          )
          .toList(growable: false),
      position = data['own']['position'] as int?,
      daysToTop = data['own']['daysToTop'] as int;
  final List<({int position, String name, int days, bool isYou})> top;
  final int? position;
  final int daysToTop;
}

class DevotionalProgress {
  DevotionalProgress(Map<String, dynamic> data)
    : days = data['days'] as int,
      best = data['best'] as int,
      total = data['total'] as int,
      week = (data['week'] as List)
          .cast<Map<String, dynamic>>()
          .map(
            (row) => (
              day: DateTime.parse(row['day'] as String),
              done: row['done'] as bool,
              today: row['today'] as bool,
            ),
          )
          .toList(growable: false),
      completedToday = data['daily']['devotional'] as bool,
      done = Set<String>.from(data['daily']['done'] as List),
      weekDevotionals = data['weekly']['devotionals'] as int,
      weekPrayer = data['weekly']['prayer'] as int,
      weekAttendance = data['weekly']['attendance'] as bool,
      earned = Set<String>.from(data['earned'] as List);

  final int days, best, total, weekDevotionals, weekPrayer;
  final bool completedToday, weekAttendance;
  final List<({DateTime day, bool done, bool today})> week;
  final Set<String> done, earned;
}

class DevotionalChallenge {
  DevotionalChallenge(Map<String, dynamic> data)
    : id = data['id'] as String,
      target = data['target'] as int,
      participants = data['participants'] as int,
      joined = data['joined'] as bool,
      days = data['days'] as int;
  final String id;
  final int target, participants, days;
  final bool joined;
}
