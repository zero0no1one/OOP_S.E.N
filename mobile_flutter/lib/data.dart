import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const apiOrigin = 'https://studyspot-api-l67a.onrender.com';
const criteria = ['Quiet', 'Outlets', 'Space', 'Clean', 'Wi-Fi', 'Comfort'];
const placeTypes = [
  'Library',
  'Cafe',
  'Classrooms',
  'Student Lounges',
  'Study Hubs',
  'Park or Botanical Gardens',
];
const issueTypes = [
  'Broken outlet',
  'No / slow Wi-Fi',
  'Too noisy',
  'Dirty',
  'Overcrowded',
  'Other',
];
const navy = 0xFF08091F;
const indigo = 0xFF312BAC;

class Spot {
  final Map<String, dynamic> json;
  Spot(this.json);
  int get id => (json['id'] as num).toInt();
  String get name => json['name'] as String;
  String get type => switch (json['type']) {
    'Library Corner' => 'Library',
    'Classroom' => 'Classrooms',
    _ => json['type'] as String,
  };
  List<dynamic> get ratings => json['ratings'] as List? ?? [];
  List<dynamic> get reports => json['reports'] as List? ?? [];
  LatLng? get point => json['latitude'] is num && json['longitude'] is num
      ? LatLng(
          (json['latitude'] as num).toDouble(),
          (json['longitude'] as num).toDouble(),
        )
      : null;
  int get opens =>
      (json['opens_minute'] as num?)?.toInt() ??
      (json['opens'] as num).toInt() * 60;
  int get closes =>
      (json['closes_minute'] as num?)?.toInt() ??
      ((json['closes'] as num).toInt() * 60) % 1440;
  bool get allDay => json['open_24_hours'] == true;
  double average(int index) => ratings.isEmpty
      ? 0
      : ratings.fold<double>(
              0,
              (sum, r) => sum + (r['scores'][index] as num).toDouble(),
            ) /
            ratings.length;
  double score([Set<int> needs = const {}]) {
    if (needs.isNotEmpty) {
      return needs.fold<double>(0, (sum, i) => sum + average(i)) / needs.length;
    }
    final weights = switch (type) {
      'Library' => [.3, .15, .1, .15, .15, .15],
      'Cafe' => [.1, .2, .1, .1, .3, .2],
      'Classrooms' => [.2, .15, .2, .15, .15, .15],
      _ => List.filled(6, 1 / 6),
    };
    return List.generate(
      6,
      (i) => weights[i] * average(i),
    ).fold<double>(0, (a, b) => a + b);
  }

  bool isOpen(DateTime utc) {
    final local = utc.toUtc().add(const Duration(hours: 8));
    final minute = local.hour * 60 + local.minute;
    return allDay ||
        (opens < closes
            ? minute >= opens && minute < closes
            : minute >= opens || minute < closes);
  }
}

String timeLabel(int minute) {
  final hour = minute ~/ 60 % 24;
  return '${hour % 12 == 0 ? 12 : hour % 12}:${(minute % 60).toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
}

String distanceLabel(double meters) => meters < 1000
    ? '${meters.round()} m'
    : '${(meters / 1000).toStringAsFixed(1)} km';
String scoreLabel(double value) => value == 0 ? '–' : value.toStringAsFixed(1);

class Api {
  final http.Client client;
  Api({http.Client? client}) : client = client ?? http.Client();
  Future<dynamic> request(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$apiOrigin/api/$path');
    final response =
        await (body == null
                ? client.get(uri)
                : client.post(
                    uri,
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode(body),
                  ))
            .timeout(const Duration(minutes: 2));
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      throw Exception('The server is waking up or unavailable. Please retry.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data is Map
            ? data['message'] ?? 'Could not save. Please retry.'
            : 'Server unavailable.',
      );
    }
    return data;
  }

  Future<List<Spot>> spots() async => ((await request('spots')) as List)
      .map((s) => Spot(Map<String, dynamic>.from(s)))
      .toList();
}
