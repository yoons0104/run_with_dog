import 'package:latlong2/latlong.dart';

class RunRecord {
  final String id;
  final String date;
  final int elapsed;
  final double distance;
  final int calories;
  final int steps;
  final List<List<double>> routePoints; // [[lat, lng], ...]

  const RunRecord({
    required this.id,
    required this.date,
    required this.elapsed,
    required this.distance,
    required this.calories,
    this.steps = 0,
    this.routePoints = const [],
  });

  List<LatLng> get routeLatLngs =>
      routePoints.map((p) => LatLng(p[0], p[1])).toList();

  factory RunRecord.fromJson(Map<String, dynamic> json) => RunRecord(
        id: json['id'] as String,
        date: json['date'] as String,
        elapsed: json['elapsed'] as int,
        distance: (json['distance'] as num).toDouble(),
        calories: json['calories'] as int,
        steps: (json['steps'] as int?) ?? 0,
        routePoints: (json['routePoints'] as List<dynamic>? ?? [])
            .map((p) => (p as List<dynamic>)
                .map((v) => (v as num).toDouble())
                .toList())
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'elapsed': elapsed,
        'distance': distance,
        'calories': calories,
        'steps': steps,
        'routePoints': routePoints,
      };
}
