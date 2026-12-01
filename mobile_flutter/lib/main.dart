import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data.dart';
import 'navigation.dart';
import 'design.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: StudyColors.cream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const StudySpotApp());
}

class StudySpotApp extends StatelessWidget {
  const StudySpotApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'StudySpot Map',
    debugShowCheckedModeBanner: false,
    theme: studyTheme(),
    home: const Home(),
  );
}

class GradientPage extends StatelessWidget {
  final Widget child;
  const GradientPage({super.key, required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: StudyColors.cream),
    child: child,
  );
}

Future<Position> locate() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw Exception('Enable Location in Android settings.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw Exception('Allow location permission in Android app settings.');
  }
  if (permission == LocationPermission.denied) {
    throw Exception(
      'Location permission was denied. You can still browse spots.',
    );
  }
  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 25),
    ),
  );
}

LatLng positionPoint(Position position) =>
    LatLng(position.latitude, position.longitude);
String errorText(Object error) =>
    error.toString().replaceFirst('Exception: ', '');

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final api = Api();
  final search = TextEditingController();
  List<Spot> spots = [];
  Set<int> saved = {}, needs = {};
  String type = 'All', error = '';
  int tab = 0;
  bool loading = true, gpsBusy = false, bookmarksReady = false;
  Position? position;
  Timer? clock;
  final prefs = SharedPreferencesAsync();
  @override
  void initState() {
    super.initState();
    load();
    readSaved();
    clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    clock?.cancel();
    search.dispose();
    api.client.close();
    super.dispose();
  }

  Future<void> readSaved() async {
    final existing = await prefs.getStringList('saved_spots');
    if (existing != null) {
      if (mounted)
        setState(() {
          saved = existing.map(int.tryParse).whereType<int>().toSet();
          bookmarksReady = true;
        });
      return;
    }
    try {
      final legacy = await const MethodChannel(
        'studyspot/migration',
      ).invokeMethod<String>('legacyBookmarks');
      final values = legacy == null ? [] : jsonDecode(legacy);
      final ids = values is List
          ? values.whereType<num>().map((v) => v.toInt()).toSet()
          : <int>{};
      await prefs.setStringList('saved_spots', ids.map((id) => '$id').toList());
      if (mounted)
        setState(() {
          saved = ids;
          bookmarksReady = true;
        });
    } catch (_) {
      /* Retry migration at the next launch if WebView storage is temporarily unavailable. */
    }
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final result = await api.spots();
      if (mounted) setState(() => spots = result);
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<bool> toggleSaved(Spot spot) async {
    if (!bookmarksReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bookmarks are still loading. Reopen the app if this persists.',
          ),
        ),
      );
      return false;
    }
    final next = {...saved};
    if (!next.remove(spot.id)) next.add(spot.id);
    try {
      await prefs.setStringList(
        'saved_spots',
        next.map((id) => '$id').toList(),
      );
      if (mounted) setState(() => saved = next);
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bookmark could not be saved: ${errorText(e)}'),
          ),
        );
      }
      return false;
    }
  }

  Future<void> gps() async {
    setState(() => gpsBusy = true);
    try {
      final fix = await locate();
      if (mounted) setState(() => position = fix);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(e))));
      }
    } finally {
      if (mounted) setState(() => gpsBusy = false);
    }
  }

  Position? get freshPosition =>
      position != null &&
          DateTime.now().difference(position!.timestamp).inMinutes < 5
      ? position
      : null;
  void details(Spot spot) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpotDetails(
          spot: spot,
          api: api,
          saved: saved.contains(spot.id),
          bookmark: () => toggleSaved(spot),
          position: freshPosition,
        ),
      ),
    );
    if (mounted) load();
  }

  @override
  Widget build(BuildContext context) {
    final visible =
        spots
            .where(
              (spot) => tab == 3
                  ? saved.contains(spot.id)
                  : (type == 'All' || spot.type == type) &&
                        '${spot.name} ${spot.type}'.toLowerCase().contains(
                          search.text.toLowerCase().trim(),
                        ),
            )
            .toList()
          ..sort((a, b) => b.score(needs).compareTo(a.score(needs)));
    return GradientPage(
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              BrandMark(size: 36),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'StudySpot',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.transparent,
          actions: [
            IconButton(
              onPressed: loading ? null : load,
              tooltip: 'Refresh shared spots',
              icon: const StudyIcon(Icons.refresh),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: gpsBusy ? null : gps,
                    icon: const StudyIcon(Icons.my_location),
                    label: Text(
                      gpsBusy
                          ? 'Finding location…'
                          : freshPosition == null
                          ? 'Use my location'
                          : 'Refresh location',
                    ),
                  ),
                  if (freshPosition != null)
                    Expanded(
                      child: Text(
                        '±${freshPosition!.accuracy.ceil()} m',
                        textAlign: TextAlign.end,
                      ),
                    ),
                ],
              ),
            ),
            if (loading) const LinearProgressIndicator(),
            if (error.isNotEmpty)
              MaterialBanner(
                content: Text(error),
                actions: [
                  TextButton(onPressed: load, child: const Text('Retry')),
                ],
              ),
            Expanded(
              child: switch (tab) {
                1 => SpotMap(
                  spots: spots,
                  position: freshPosition,
                  onSpot: details,
                ),
                2 => AddSpot(
                  api: api,
                  position: freshPosition,
                  onAdded: () {
                    setState(() => tab = 0);
                    load();
                  },
                ),
                _ => RefreshIndicator(
                  onRefresh: load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (tab == 0) ...[
                        const Text(
                          'Find your place to focus.',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: search,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            prefixIcon: StudyIcon(Icons.search),
                            hintText: 'Search spots or place types',
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text('What do you need?'),
                        chipRow(
                          criteria
                              .asMap()
                              .entries
                              .map(
                                (e) => FilterChip(
                                  label: Text(e.value),
                                  selected: needs.contains(e.key),
                                  onSelected: (yes) => setState(() {
                                    yes
                                        ? needs.add(e.key)
                                        : needs.remove(e.key);
                                  }),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 12),
                        const Text('Type of place'),
                        chipRow(
                          ['All', ...placeTypes]
                              .map(
                                (value) => ChoiceChip(
                                  avatar: StudyIcon(placeIcon(value), size: 19),
                                  label: Text(value),
                                  selected: type == value,
                                  onSelected: (_) =>
                                      setState(() => type = value),
                                ),
                              )
                              .toList(),
                        ),
                      ] else
                        const Text(
                          'Saved spots',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      const SizedBox(height: 12),
                      Text('${visible.length} spots'),
                      ...visible.map(
                        (spot) => SpotCard(
                          spot: spot,
                          needs: needs,
                          saved: saved.contains(spot.id),
                          position: freshPosition,
                          onTap: () => details(spot),
                          bookmark: () => toggleSaved(spot),
                        ),
                      ),
                      if (visible.isEmpty && !loading && error.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 35),
                          child: Column(
                            children: [
                              StudyIcon(
                                tab == 3
                                    ? Icons.bookmark_border
                                    : Icons.place_outlined,
                                size: 42,
                              ),
                              Text(
                                tab == 3
                                    ? 'Your saved spots will appear here.'
                                    : spots.isEmpty
                                    ? 'Add the first study spot.'
                                    : 'No spots match',
                              ),
                              if (tab == 0 && spots.isNotEmpty)
                                TextButton(
                                  onPressed: () => setState(() {
                                    search.clear();
                                    needs.clear();
                                    type = 'All';
                                  }),
                                  child: const Text('Clear filters'),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              },
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (value) => setState(() => tab = value),
          destinations: const [
            NavigationDestination(
              icon: StudyIcon(Icons.explore_outlined),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: StudyIcon(Icons.map_outlined),
              label: 'Map',
            ),
            NavigationDestination(
              icon: StudyIcon(Icons.add_location_alt_outlined),
              label: 'Add spot',
            ),
            NavigationDestination(
              icon: StudyIcon(Icons.bookmark_border),
              selectedIcon: StudyIcon(Icons.bookmark),
              label: 'Saved',
            ),
          ],
        ),
      ),
    );
  }
}

Widget chipRow(List<Widget> chips) => SizedBox(
  height: 52,
  child: ListView.separated(
    scrollDirection: Axis.horizontal,
    itemCount: chips.length,
    separatorBuilder: (_, _) => const SizedBox(width: 8),
    itemBuilder: (_, index) => chips[index],
  ),
);

class SpotCard extends StatelessWidget {
  final Spot spot;
  final Set<int> needs;
  final bool saved;
  final Position? position;
  final VoidCallback onTap, bookmark;
  const SpotCard({
    super.key,
    required this.spot,
    this.needs = const {},
    required this.saved,
    this.position,
    required this.onTap,
    required this.bookmark,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StudyIcon(placeIcon(spot.type), size: 20),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          spot.type,
                          style: const TextStyle(
                            color: StudyColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    spot.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    spot.allDay
                        ? 'Open 24 hours'
                        : '${timeLabel(spot.opens)} – ${timeLabel(spot.closes)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    spot.isOpen(DateTime.now()) ? 'Open now' : 'Closed',
                    style: const TextStyle(
                      color: StudyColors.forest,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  if (position != null && spot.point != null)
                    Text(
                      '${distanceLabel(Geolocator.distanceBetween(position!.latitude, position!.longitude, spot.point!.latitude, spot.point!.longitude))} away · straight-line',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScoreRing(
                  value: spot.score(needs),
                  count: spot.ratings.length,
                  compact: true,
                ),
                IconButton(
                  onPressed: bookmark,
                  tooltip: saved ? 'Remove bookmark' : 'Save spot',
                  icon: StudyIcon(
                    saved ? Icons.bookmark : Icons.bookmark_border,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class SpotMap extends StatefulWidget {
  final List<Spot> spots;
  final Position? position;
  final LatLng? pin;
  final String? pinType;
  final ValueChanged<LatLng>? onPin;
  final ValueChanged<Spot>? onSpot;
  final List<Polyline> lines;
  const SpotMap({
    super.key,
    this.spots = const [],
    this.position,
    this.pin,
    this.pinType,
    this.onPin,
    this.onSpot,
    this.lines = const [],
  });
  @override
  State<SpotMap> createState() => _SpotMapState();
}

class _SpotMapState extends State<SpotMap> {
  final controller = MapController();
  bool ready = false;
  void frame() {
    if (!ready) return;
    final points = [
      ...widget.spots.where((s) => s.point != null).map((s) => s.point!),
      ...widget.lines.expand((line) => line.points),
      if (widget.pin != null) widget.pin!,
    ];
    if (points.isNotEmpty) {
      controller.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(48),
          maxZoom: 17,
        ),
      );
    } else if (widget.position != null)
      controller.move(positionPoint(widget.position!), 16);
  }

  @override
  void didUpdateWidget(covariant SpotMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.position != oldWidget.position &&
        widget.position != null &&
        ready) {
      controller.move(positionPoint(widget.position!), 17);
    }
    if (widget.lines != oldWidget.lines && widget.lines.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => frame());
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      FlutterMap(
        mapController: controller,
        options: MapOptions(
          initialCenter:
              widget.pin ??
              (widget.position == null
                  ? const LatLng(12.8797, 121.774)
                  : positionPoint(widget.position!)),
          initialZoom: widget.pin != null || widget.position != null ? 16 : 6,
          minZoom: 3,
          maxZoom: 19,
          onMapReady: () {
            ready = true;
            frame();
          },
          onTap: (_, point) => widget.onPin?.call(point),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'app.studyspot.map',
            maxZoom: 19,
          ),
          PolylineLayer(polylines: widget.lines),
          MarkerLayer(
            markers: [
              ...widget.spots
                  .where((s) => s.point != null)
                  .map(
                    (spot) => Marker(
                      point: spot.point!,
                      width: 52,
                      height: 52,
                      child: SpotMarker(
                        name: spot.name,
                        type: spot.type,
                        onTap: widget.onSpot == null
                            ? null
                            : () => widget.onSpot!(spot),
                      ),
                    ),
                  ),
              if (widget.pin != null)
                Marker(
                  point: widget.pin!,
                  width: 52,
                  height: 52,
                  child: widget.pinType != null
                      ? SpotMarker(name: 'New spot', type: widget.pinType!)
                      : const StudyIcon(
                          Icons.add_location_alt,
                          color: StudyColors.gold,
                          size: 40,
                        ),
                ),
              if (widget.position != null)
                Marker(
                  point: positionPoint(widget.position!),
                  child: const StudyIcon(
                    Icons.my_location,
                    color: StudyColors.gps,
                    size: 28,
                  ),
                ),
            ],
          ),
          RichAttributionWidget(
            attributions: [
              TextSourceAttribution(
                'OpenStreetMap contributors',
                onTap: () => launchUrl(
                  Uri.parse('https://www.openstreetmap.org/copyright'),
                ),
              ),
            ],
          ),
        ],
      ),
      Positioned(
        top: 10,
        right: 10,
        child: FilledButton.tonal(
          onPressed: frame,
          child: const Text('Show spots'),
        ),
      ),
    ],
  );
}

class AddSpot extends StatefulWidget {
  final Api api;
  final Position? position;
  final VoidCallback onAdded;
  const AddSpot({
    super.key,
    required this.api,
    required this.onAdded,
    this.position,
  });
  @override
  State<AddSpot> createState() => _AddSpotState();
}

class _AddSpotState extends State<AddSpot> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  LatLng? pin;
  String type = placeTypes.first, error = '';
  int opens = 480, closes = 1260;
  bool allDay = false, busy = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    if (pin == null) {
      setState(() => error = 'Choose a map pin.');
      return;
    }
    if (!allDay && opens == closes) {
      setState(() => error = 'Choose different times or enable Open 24 hours.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.api.request(
        'spots',
        body: {
          'name': name.text.trim(),
          'type': type,
          'opensMinute': opens,
          'closesMinute': closes,
          'open24Hours': allDay,
          'latitude': pin!.latitude,
          'longitude': pin!.longitude,
        },
      );
      if (mounted) widget.onAdded();
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Add a study spot',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: name,
          enabled: !busy,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Name'),
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Enter a name.' : null,
        ),
        const SizedBox(height: 10),
        const Text('Pan and zoom, then tap to pin the spot.'),
        const SizedBox(height: 8),
        SizedBox(
          height: 260,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SpotMap(
              position: widget.position,
              pin: pin,
              pinType: type,
              onPin: busy ? null : (value) => setState(() => pin = value),
            ),
          ),
        ),
        if (pin != null)
          Text(
            '${pin!.latitude.toStringAsFixed(6)}, ${pin!.longitude.toStringAsFixed(6)}',
          ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: type,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Type of place'),
          items: placeTypes
              .map(
                (value) => DropdownMenuItem(value: value, child: Text(value)),
              )
              .toList(),
          onChanged: busy ? null : (value) => setState(() => type = value!),
        ),
        SwitchListTile(
          title: const Text('Open 24 hours'),
          value: allDay,
          onChanged: busy ? null : (value) => setState(() => allDay = value),
        ),
        if (!allDay)
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final value = await pickTime(context, opens, 'Opens');
                          if (value != null) setState(() => opens = value);
                        },
                  child: Text('Opens ${timeLabel(opens)}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final value = await pickTime(
                            context,
                            closes,
                            'Closes',
                          );
                          if (value != null) setState(() => closes = value);
                        },
                  child: Text('Closes ${timeLabel(closes)}'),
                ),
              ),
            ],
          ),
        const Text(
          'Hours use Philippine time. A closing time earlier than opening is the next day.',
          style: TextStyle(fontSize: 12),
        ),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              error,
              style: const TextStyle(color: StudyColors.error),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Saving…' : 'Add spot'),
        ),
      ],
    ),
  );
}

Future<int?> pickTime(BuildContext context, int initial, String title) {
  int hour = initial ~/ 60 % 12, minute = initial % 60, period = initial ~/ 720;
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 270,
        height: 180,
        child: Row(
          children: [
            Expanded(
              child: ListWheelScrollView.useDelegate(
                itemExtent: 42,
                controller: FixedExtentScrollController(
                  initialItem: hour == 0 ? 11 : hour - 1,
                ),
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (i) => hour = (i + 1) % 12,
                childDelegate: ListWheelChildListDelegate(
                  children: List.generate(
                    12,
                    (i) => Center(
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Text(':'),
            Expanded(
              child: ListWheelScrollView.useDelegate(
                itemExtent: 42,
                controller: FixedExtentScrollController(initialItem: minute),
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (i) => minute = i,
                childDelegate: ListWheelChildListDelegate(
                  children: List.generate(
                    60,
                    (i) => Center(
                      child: Text(
                        i.toString().padLeft(2, '0'),
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListWheelScrollView.useDelegate(
                itemExtent: 42,
                controller: FixedExtentScrollController(initialItem: period),
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (i) => period = i,
                childDelegate: ListWheelChildListDelegate(
                  children: const [
                    Center(child: Text('AM')),
                    Center(child: Text('PM')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, hour * 60 + minute + period * 720),
          child: const Text('Set time'),
        ),
      ],
    ),
  );
}

class SpotDetails extends StatefulWidget {
  final Spot spot;
  final Api api;
  final bool saved;
  final Future<bool> Function() bookmark;
  final Position? position;
  const SpotDetails({
    super.key,
    required this.spot,
    required this.api,
    required this.saved,
    required this.bookmark,
    this.position,
  });
  @override
  State<SpotDetails> createState() => _SpotDetailsState();
}

class _SpotDetailsState extends State<SpotDetails> {
  late Spot spot = widget.spot;
  late bool saved = widget.saved;
  Future<void> refresh() async {
    try {
      final all = await widget.api.spots();
      if (mounted) {
        setState(() => spot = all.firstWhere((s) => s.id == spot.id));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(e))));
      }
    }
  }

  Future<void> submit(bool rating) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReviewForm(spot: spot, api: widget.api, rating: rating),
    );
    if (done == true) refresh();
  }

  @override
  Widget build(BuildContext context) => GradientPage(
    child: Scaffold(
      appBar: AppBar(
        title: Text(spot.name),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: saved ? 'Remove bookmark' : 'Save spot',
            onPressed: () async {
              final success = await widget.bookmark();
              if (mounted && success) setState(() => saved = !saved);
            },
            icon: StudyIcon(saved ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(spot.type),
            Text(
              spot.allDay
                  ? 'Open 24 hours'
                  : '${timeLabel(spot.opens)} – ${timeLabel(spot.closes)} · Philippine time',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: ScoreRing(
                  value: spot.score(),
                  count: spot.ratings.length,
                ),
              ),
            ),
            if (spot.point != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 180,
                child: SpotMap(spots: [spot], position: widget.position),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NavigationPage(spot: spot, api: widget.api),
                  ),
                ),
                icon: const StudyIcon(Icons.directions),
                label: const Text('Navigate here'),
              ),
            ],
            const SizedBox(height: 20),
            const Text('Ratings', style: TextStyle(fontSize: 22)),
            ...criteria.asMap().entries.map(
              (entry) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(entry.value),
                subtitle: LinearProgressIndicator(
                  value: spot.average(entry.key) / 5,
                ),
                trailing: Text(scoreLabel(spot.average(entry.key))),
              ),
            ),
            const Text('Reviews', style: TextStyle(fontSize: 22)),
            ...spot.ratings
                .where((r) => (r['review'] as String? ?? '').isNotEmpty)
                .map(
                  (r) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(r['review']),
                    ),
                  ),
                ),
            if (spot.ratings.every(
              (r) => (r['review'] as String? ?? '').isEmpty,
            ))
              const Text('Be the first to leave a review.'),
            if (spot.reports.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Reported issues'),
              ...spot.reports.map(
                (r) => ListTile(
                  title: Text(r['category']),
                  subtitle: Text(r['details']),
                  trailing: Text(r['status']),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => submit(true),
              child: const Text('Rate and review'),
            ),
            OutlinedButton(
              onPressed: () => submit(false),
              child: const Text('Report an issue'),
            ),
          ],
        ),
      ),
    ),
  );
}

class ReviewForm extends StatefulWidget {
  final Spot spot;
  final Api api;
  final bool rating;
  const ReviewForm({
    super.key,
    required this.spot,
    required this.api,
    required this.rating,
  });
  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final scores = List.filled(6, 0);
  final text = TextEditingController();
  String issue = issueTypes.first, error = '';
  bool busy = false;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (widget.rating && scores.contains(0)) {
      setState(() => error = 'Rate all six criteria.');
      return;
    }
    if (!widget.rating && text.text.trim().isEmpty) {
      setState(() => error = 'Describe the issue.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.api.request(
        'spots/${widget.spot.id}/${widget.rating ? 'ratings' : 'reports'}',
        body: widget.rating
            ? {'scores': scores, 'review': text.text.trim()}
            : {'category': issue, 'details': text.text.trim()},
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.rating ? 'Rate ${widget.spot.name}' : 'Report an issue',
              style: const TextStyle(fontSize: 22),
            ),
            if (widget.rating)
              ...criteria.asMap().entries.map(
                (entry) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.value),
                    Row(
                      children: List.generate(
                        5,
                        (i) => IconButton(
                          tooltip: '${entry.value} ${i + 1} of 5',
                          onPressed: busy
                              ? null
                              : () => setState(() => scores[entry.key] = i + 1),
                          icon: StudyIcon(
                            i < scores[entry.key]
                                ? Icons.star
                                : Icons.star_border,
                            color: StudyColors.gold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                initialValue: issue,
                items: issueTypes
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: busy ? null : (s) => setState(() => issue = s!),
              ),
            TextField(
              controller: text,
              enabled: !busy,
              maxLength: 1000,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: widget.rating ? 'Review (optional)' : 'Details',
              ),
            ),
            if (error.isNotEmpty)
              Text(error, style: const TextStyle(color: StudyColors.error)),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(busy ? 'Saving…' : 'Submit'),
            ),
          ],
        ),
      ),
    ),
  );
}
