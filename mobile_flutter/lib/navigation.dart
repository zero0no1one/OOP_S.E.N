import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data.dart';
import 'design.dart';
import 'main.dart' show GradientPage, SpotMap, locate, positionPoint, errorText;

class RouteStep {
  final String text;
  final double distance;
  RouteStep(this.text, this.distance);
}

class RoadRoute {
  final List<LatLng> points;
  final List<RouteStep> steps;
  final double distance, duration;
  RoadRoute(this.points, this.steps, this.distance, this.duration);
  factory RoadRoute.parse(Map<String, dynamic> data) {
    if (data['code'] != 'Ok' || (data['routes'] as List? ?? []).isEmpty) {
      throw Exception(
        'No mapped route found. Try a nearby accessible entrance.',
      );
    }
    final route = data['routes'][0];
    final points = (route['geometry']['coordinates'] as List)
        .map((p) => LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()))
        .toList();
    if (points.length < 2 ||
        points.any(
          (p) =>
              !p.latitude.isFinite ||
              !p.longitude.isFinite ||
              p.latitude.abs() > 90 ||
              p.longitude.abs() > 180,
        )) {
      throw Exception('Incomplete route received.');
    }
    final steps = <RouteStep>[];
    for (final leg in route['legs']) {
      for (final step in leg['steps']) {
        final maneuver = step['maneuver'];
        final name = step['name'] as String? ?? '';
        final modifier = (maneuver['modifier'] as String? ?? 'straight')
            .replaceAll('_', ' ');
        final action = switch (maneuver['type']) {
          'depart' => 'Start',
          'arrive' => 'Reach the end of the mapped route',
          'roundabout' || 'rotary' =>
            'At the roundabout, take exit ${maneuver['exit'] ?? 'shown'}',
          'fork' => 'Keep $modifier',
          'merge' => 'Merge $modifier',
          _ =>
            modifier == 'straight'
                ? 'Continue straight'
                : modifier == 'uturn'
                ? 'Turn around'
                : 'Turn $modifier',
        };
        steps.add(
          RouteStep(
            '$action${name.isEmpty ? '' : ' on $name'}',
            (step['distance'] as num).toDouble(),
          ),
        );
      }
    }
    if (steps.isEmpty) throw Exception('Directions are unavailable.');
    return RoadRoute(
      points,
      steps,
      (route['distance'] as num).toDouble(),
      (route['duration'] as num).toDouble(),
    );
  }
}

class RouteProgress {
  final double remaining, toNext;
  final int next;
  final bool offRoute;
  RouteProgress(this.remaining, this.toNext, this.next, this.offRoute);
}

RouteProgress progress(RoadRoute route, LatLng fix, double accuracy) {
  const distance = Distance();
  double best = double.infinity, along = 0, length = 0;
  for (int i = 1; i < route.points.length; i++) {
    final a = route.points[i - 1], b = route.points[i];
    final scale = math.cos(fix.latitude * math.pi / 180);
    final dx = (b.longitude - a.longitude) * scale,
        dy = b.latitude - a.latitude;
    final px = (fix.longitude - a.longitude) * scale,
        py = fix.latitude - a.latitude;
    final t = dx * dx + dy * dy == 0
        ? 0.0
        : ((px * dx + py * dy) / (dx * dx + dy * dy)).clamp(0.0, 1.0);
    final projected = LatLng(
      a.latitude + dy * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
    final gap = distance(fix, projected), segment = distance(a, b);
    if (gap < best) {
      best = gap;
      along = length + segment * t;
    }
    length += segment;
  }
  final travelled = length == 0
      ? 0.0
      : (along / length * route.distance).clamp(0.0, route.distance);
  double accumulated = 0;
  int next = route.steps.length - 1;
  for (int i = 0; i < route.steps.length - 1; i++) {
    accumulated += route.steps[i].distance;
    if (accumulated > travelled + 5) {
      next = i + 1;
      break;
    }
  }
  return RouteProgress(
    route.distance - travelled,
    math.max(0, accumulated - travelled),
    next,
    best > math.max(40, accuracy),
  );
}

class NavigationPage extends StatefulWidget {
  final Spot spot;
  final Api api;
  const NavigationPage({super.key, required this.spot, required this.api});
  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage>
    with WidgetsBindingObserver {
  String mode = 'Walk', error = '';
  LatLng? start;
  Position? position;
  RoadRoute? route;
  List<dynamic> jeepLegs = [];
  bool busy = false, choosing = false, tracking = false;
  StreamSubscription<Position>? watch;
  Timer? clock;
  final client = http.Client();
  DateTime? lastRequest;
  Future<RoadRoute> road(LatLng from, LatLng to, {required bool foot}) async {
    if (lastRequest != null) {
      final wait =
          1200 - DateTime.now().difference(lastRequest!).inMilliseconds;
      if (wait > 0) await Future<void>.delayed(Duration(milliseconds: wait));
    }
    lastRequest = DateTime.now();
    final uri = Uri.parse(
      'https://routing.openstreetmap.de/${foot ? 'routed-foot' : 'routed-car'}/route/v1/${foot ? 'foot' : 'driving'}/${from.longitude},${from.latitude};${to.longitude},${to.latitude}?steps=true&geometries=geojson&overview=full&radiuses=150;150',
    );
    final response = await client
        .get(uri, headers: {'User-Agent': 'StudySpotMap/2.0 (Android)'})
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200)
      throw Exception('Routing service unavailable. Retry shortly.');
    return RoadRoute.parse(jsonDecode(response.body));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    clock = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    watch?.cancel();
    clock?.cancel();
    client.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) stop();
  }

  void stop() {
    watch?.cancel();
    watch = null;
    if (mounted) setState(() => tracking = false);
  }

  Future<void> guidance() async {
    if (tracking) {
      stop();
      return;
    }
    try {
      await locate();
      if (!mounted) return;
      setState(() => tracking = true);
      watch =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 3,
            ),
          ).listen(
            (fix) {
              if (mounted) {
                setState(() {
                  position = fix;
                  error = '';
                });
              }
            },
            onError: (Object e) {
              stop();
              if (mounted) setState(() => error = errorText(e));
            },
          );
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    }
  }

  Future<void> getRoute(bool gps) async {
    if (busy) return;
    if (lastRequest != null &&
        DateTime.now().difference(lastRequest!).inMilliseconds < 1200) {
      return;
    }
    stop();
    setState(() {
      busy = true;
      error = '';
      route = null;
      jeepLegs = [];
    });
    try {
      if (gps) {
        final fix = await locate();
        if (!mounted) return;
        if (fix.accuracy > 150) {
          throw Exception(
            'GPS is approximate. Enable precise location or choose a start on the map.',
          );
        }
        setState(() {
          position = fix;
          start = positionPoint(fix);
        });
      }
      if (start == null) throw Exception('Choose a starting point first.');
      final destination = widget.spot.point!;
      if (mode == 'Jeepney') {
        final result = await widget.api.request(
          'jeepney/journey?fromLat=${start!.latitude}&fromLon=${start!.longitude}&toLat=${destination.latitude}&toLon=${destination.longitude}',
        );
        if (result['available'] != true) {
          throw Exception(
            result['message'] ?? 'No verified jeepney journey available.',
          );
        }
        final legs = List<Map<String, dynamic>>.from(
          (result['legs'] as List).map((leg) => Map<String, dynamic>.from(leg)),
        );
        final points = <LatLng>[];
        final steps = <RouteStep>[];
        double total = 0;
        for (final leg in legs) {
          var path = (leg['points'] as List)
              .map(
                (p) =>
                    LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()),
              )
              .toList();
          if (path.length < 2) throw Exception('Incomplete verified journey.');
          double length = 0;
          if (leg['mode'] == 'walk' &&
              const Distance()(path.first, path.last) > 5) {
            final walking = await road(path.first, path.last, foot: true);
            if (const Distance()(walking.points.first, path.first) > 30 ||
                const Distance()(walking.points.last, path.last) > 30) {
              throw Exception(
                'A stop cannot be reached on mapped walking paths. Choose another destination.',
              );
            }
            path = walking.points;
            length = walking.distance;
            leg['instruction'] = (leg['instruction'] as String)
                .replaceAll(' (connector preview; follow accessible paths)', '')
                .replaceAll(' (connector preview)', '');
            leg['verification'] =
                'Mapped walking connection · FOSSGIS / OpenStreetMap';
          } else {
            for (int i = 1; i < path.length; i++) {
              length += const Distance()(path[i - 1], path[i]);
            }
          }
          leg['points'] = path.map((p) => [p.longitude, p.latitude]).toList();
          steps.add(RouteStep(leg['instruction'], length));
          points.addAll(path);
          total += length;
        }
        if (mounted) {
          setState(() {
            jeepLegs = legs;
            route = RoadRoute(points, steps, total, 0);
            choosing = false;
          });
        }
      } else {
        final foot = mode == 'Walk';
        final result = await road(start!, destination, foot: foot);
        if (mounted) {
          setState(() {
            route = result;
            choosing = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accurate =
        position != null &&
        position!.accuracy <= 75 &&
        DateTime.now().difference(position!.timestamp).inSeconds < 30;
    final current = route != null && accurate
        ? progress(route!, positionPoint(position!), position!.accuracy)
        : null;
    final arrived =
        current != null &&
        current.remaining < 25 &&
        position!.accuracy <= 30 &&
        const Distance()(positionPoint(position!), widget.spot.point!) < 25;
    final guide = arrived
        ? 'You are near the destination pin.'
        : current?.offRoute == true
        ? 'Away from route. Recalculate from GPS.'
        : current != null
        ? 'In ${distanceLabel(current.toNext)}: ${route!.steps[current.next].text}'
        : tracking
        ? 'Waiting for an accurate GPS fix…'
        : 'Route preview';
    final lines = jeepLegs.isNotEmpty
        ? jeepLegs
              .map(
                (leg) => Polyline(
                  points: (leg['points'] as List)
                      .map(
                        (p) => LatLng(
                          (p[1] as num).toDouble(),
                          (p[0] as num).toDouble(),
                        ),
                      )
                      .toList(),
                  color: leg['mode'] == 'walk'
                      ? StudyColors.walk
                      : StudyColors.forest,
                  strokeWidth: 5,
                ),
              )
              .toList()
        : route == null
        ? <Polyline>[]
        : [
            Polyline(
              points: route!.points,
              color: StudyColors.forest,
              strokeWidth: 6,
            ),
          ];
    return GradientPage(
      child: Scaffold(
        appBar: AppBar(
          title: Text('To ${widget.spot.name}'),
          backgroundColor: Colors.transparent,
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: chipRowLocal(
                ['Car', 'Motorcycle', 'Walk', 'Jeepney']
                    .map(
                      (value) => ChoiceChip(
                        avatar: StudyIcon(travelIcon(value), size: 19),
                        label: Text(value),
                        selected: mode == value,
                        onSelected: busy
                            ? null
                            : (_) {
                                stop();
                                setState(() {
                                  mode = value;
                                  route = null;
                                  jeepLegs = [];
                                  error = '';
                                });
                              },
                      ),
                    )
                    .toList(),
              ),
            ),
            if (mode == 'Motorcycle')
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Car-route approximation · motorcycle restrictions may differ.',
                ),
              ),
            Expanded(
              child: SpotMap(
                spots: [widget.spot],
                position: position,
                pin: choosing ? start : null,
                onPin: choosing && !busy
                    ? (point) => setState(() {
                        start = point;
                        route = null;
                      })
                    : null,
                lines: lines,
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .44,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    if (busy) const LinearProgressIndicator(),
                    if (error.isNotEmpty)
                      Text(
                        error,
                        style: const TextStyle(color: StudyColors.error),
                      ),
                    if (route == null && jeepLegs.isEmpty) ...[
                      Text(
                        choosing
                            ? 'Tap the map to choose your starting point.'
                            : mode == 'Jeepney'
                            ? 'Verified Batangas City routes only.'
                            : 'Route requests send start and destination coordinates to FOSSGIS.',
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            onPressed: busy ? null : () => getRoute(true),
                            child: const Text('Use GPS & route'),
                          ),
                          OutlinedButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    choosing = true;
                                    start = null;
                                  }),
                            child: const Text('Choose start on map'),
                          ),
                          if (start != null)
                            FilledButton(
                              onPressed: busy ? null : () => getRoute(false),
                              child: const Text('Get route'),
                            ),
                        ],
                      ),
                    ],
                    if (route != null) ...[
                      Text(
                        '${distanceLabel(route!.distance)}${mode == 'Motorcycle' || mode == 'Jeepney' ? '' : ' · about ${(route!.duration / 60).ceil()} min'}',
                        style: const TextStyle(fontSize: 20),
                      ),
                      Text(guide, semanticsLabel: guide),
                      if (position != null)
                        Text(
                          'GPS ±${position!.accuracy.ceil()} m${accurate ? '' : ' · approximate or stale'}',
                        ),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            onPressed: guidance,
                            child: Text(
                              tracking
                                  ? 'Pause guidance'
                                  : 'Start live guidance',
                            ),
                          ),
                          OutlinedButton(
                            onPressed: busy ? null : () => getRoute(true),
                            child: const Text('Recalculate'),
                          ),
                        ],
                      ),
                      ExpansionTile(
                        title: const Text('Directions'),
                        children: route!.steps
                            .map(
                              (step) => ListTile(
                                title: Text(step.text),
                                subtitle: Text(distanceLabel(step.distance)),
                              ),
                            )
                            .toList(),
                      ),
                      if (const Distance()(
                            route!.points.last,
                            widget.spot.point!,
                          ) >
                          20)
                        Text(
                          'Mapped path ends ${distanceLabel(const Distance()(route!.points.last, widget.spot.point!))} from the pin. Follow access signs for the final section.',
                        ),
                    ],
                    ...jeepLegs.map(
                      (leg) => ListTile(
                        leading: StudyIcon(
                          leg['mode'] == 'walk'
                              ? Icons.directions_walk
                              : Icons.directions_bus,
                        ),
                        title: Text(leg['instruction']),
                        subtitle: Text(leg['verification'] ?? ''),
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => launchUrl(
                            Uri.parse(
                              'https://routing.openstreetmap.de/about.html',
                            ),
                          ),
                          child: const Text('Routes © FOSSGIS / OSRM'),
                        ),
                        TextButton(
                          onPressed: () => launchUrl(
                            Uri.parse(
                              'https://www.openstreetmap.org/fixthemap',
                            ),
                          ),
                          child: const Text('Fix the map'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget chipRowLocal(List<Widget> children) => SizedBox(
  height: 52,
  child: ListView(
    scrollDirection: Axis.horizontal,
    children: children
        .map(
          (child) =>
              Padding(padding: const EdgeInsets.only(right: 8), child: child),
        )
        .toList(),
  ),
);
