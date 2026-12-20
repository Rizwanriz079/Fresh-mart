part of 'main.dart';

// Street tiles are disabled by widget tests, which exercise real pin geometry.
bool fetchStreetTiles = true;
const tirurCentre = LatLng(10.914, 75.923);

// These are search starting points. Eligibility always uses the selected pin.
const _towns = {
  'Tirur': tirurCentre,
  'Calicut (Kozhikode)': LatLng(11.2588, 75.7804),
  'Tanur': LatLng(10.983, 75.875),
  'Wadakkanchery': LatLng(10.655, 76.244),
  'Kottakkal': LatLng(11.0, 75.99),
  'Malappuram': LatLng(11.051, 76.071),
  'Manjeri': LatLng(11.12, 76.12),
  'Thrissur': LatLng(10.5276, 76.2144),
  'Kochi': LatLng(9.9816, 76.2999),
  'Kannur': LatLng(11.8745, 75.3704),
};

// Coordinates remain authoritative. The address is an editable suggestion.
extension PinAddress on Pin {
  String get addressText {
    if (label == 'Current location' || label == 'Map pin' || label.isEmpty) {
      return "${district ?? 'Pinned location'} (${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)})";
    }
    return label;
  }
}

Future<Pin> describePin(LatLng point) async {
  final fallback = Pin('Map pin', point);
  try {
    final places = await geo
        .placemarkFromCoordinates(point.latitude, point.longitude)
        .timeout(const Duration(seconds: 5));
    for (final place in places) {
      final parts = <String>[];
      for (final part in [
        place.street,
        place.thoroughfare,
        place.subLocality,
        place.locality,
        place.postalCode,
      ]) {
        final text = part?.trim() ?? '';
        if (text.isNotEmpty &&
            !parts.join(', ').toLowerCase().contains(text.toLowerCase()))
          parts.add(text);
      }
      if (parts.isNotEmpty) return Pin(parts.join(', '), point);
    }
  } catch (_) {
    // GPS and district validation work even when the address service is offline.
  }
  return Pin(fallback.addressText, point);
}

class Location extends StatefulWidget {
  final String? ownerDistrict;
  final Pin? initial;
  final int shopRadius;
  final bool addressPicker;
  const Location({
    super.key,
    this.ownerDistrict,
    this.initial,
    this.shopRadius = 5,
    this.addressPicker = false,
  });
  @override
  State<Location> createState() => _LocationState();
}

class _LocationState extends State<Location> {
  final map = MapController();
  final search = TextEditingController();
  final searchFocus = FocusNode();
  bool approximate = false;
  bool resolving = false;
  int request = 0;
  String get query =>
      search.text.trim().toLowerCase().replaceFirst('thirur', 'tirur');
  Iterable<String> get matches =>
      _towns.keys.where((name) => name.toLowerCase().contains(query));
  void town(String name) => select(Pin(name, _towns[name]!), focus: true);
  void changePlace() {
    request++;
    resolving = false;
    setState(() {
      pin = null;
      warning = null;
      settings = edited = approximate = false;
      search.clear();
    });
    searchFocus.requestFocus();
  }

  bool get owner => widget.ownerDistrict != null;
  late Pin? pin = widget.initial ?? (owner ? null : context.store.destination);
  String? warning;
  bool busy = false, settings = false, edited = false, serviceOff = false;
  @override
  void dispose() {
    searchFocus.dispose();
    search.dispose();
    map.dispose();
    super.dispose();
  }

  Future<void> locatePin(
    LatLng point, {
    bool focus = false,
    bool coarse = false,
  }) async {
    select(Pin('Map pin', point), focus: focus, coarse: coarse);
    if (coarse) return;
    final current = ++request;
    setState(() => resolving = true);
    final named = await describePin(point);
    if (!mounted || current != request) return;
    setState(() {
      resolving = false;
      pin = named;
      search.text = named.label;
      if (named.label == Pin('Map pin', point).addressText) {
        warning =
            'Street name unavailable. Your exact pin is saved as coordinates. You can confirm it now.';
      }
    });
  }

  void select(Pin value, {bool focus = false, bool coarse = false}) {
    if (!mounted) return;
    searchFocus.unfocus();
    setState(() {
      request++;
      resolving = false;
      approximate = coarse;
      pin = value;
      warning = null;
      settings = false;
      edited = false;
      search.text = value.label == "Map pin" ? "" : value.label;
    });
    if (focus)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) map.move(value.point, coarse ? 13 : 15);
      });
  }

  Future<void> lookup({bool gps = false}) async {
    if (busy) return;
    if (!gps && query.isNotEmpty && matches.length == 1) {
      town(matches.first);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      request++;
      resolving = false;
      busy = true;
      approximate = false;
      serviceOff = false;
      warning = null;
      settings = false;
      pin = null;
    });
    try {
      if (gps) {
        if (!await Geolocator.isLocationServiceEnabled()) {
          serviceOff = true;
          warning = 'Turn on device location or tap the map.';
          settings = true;
          return;
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied)
          permission = await Geolocator.requestPermission();
        if (permission != LocationPermission.always &&
            permission != LocationPermission.whileInUse) {
          settings = true;
          warning =
              'Location permission is off. Search or tap the map instead.';
          return;
        }
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 13),
          ),
        );
        if (!mounted) return;
        final point = LatLng(pos.latitude, pos.longitude);
        await locatePin(
          point,
          focus: true,
          coarse: pos.accuracy > 100 || pos.accuracy <= 0,
        );
      } else {
        final text = search.text.trim();
        if (text.isEmpty) {
          warning = 'Enter an address or tap the map.';
          return;
        }
        final query = text.toLowerCase() == 'thirur' ? 'Tirur' : text;
        final matches = await geo
            .locationFromAddress('$query, Kerala, India')
            .timeout(const Duration(seconds: 12));
        if (matches.isEmpty) {
          warning = 'No match. Tap the correct point on the map.';
          return;
        }
        final result = matches.first;
        select(
          Pin(text, LatLng(result.latitude, result.longitude)),
          focus: true,
        );
      }
    } catch (_) {
      warning = gps
          ? 'No GPS fix. Try again near a window, select a town or tap the map.'
          : 'No address found. Try a nearby town or tap the map.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>(), zone = s.zone;
    final chosen = pin;
    final centre = owner ? chosen : zone?.store;
    final radius = owner ? widget.shopRadius : zone?.radius;
    final error = owner
        ? (chosen?.district == widget.ownerDistrict
              ? null
              : 'Choose a pin in ${widget.ownerDistrict}')
        : s.problem(chosen);
    final valid =
        chosen != null &&
        error == null &&
        !approximate &&
        !busy &&
        !resolving &&
        !edited;
    final picking = owner || widget.addressPicker;
    return page(
      owner ? 'Pin your shop' : 'Delivery location',
      [
        if (!owner && zone == null) ...[
          empty(
            'The owner must set a shop pin in Shop settings first.',
            Icons.storefront,
          ),
          action('Back to welcome', context.logout),
        ] else ...[
          title(
            owner ? '${widget.ownerDistrict} • $radius km' : s.shop['name'],
            20,
          ),
          if (!owner)
            hint('${zone!.store.district} district • $radius km from the shop'),
          gap,
          TextField(
            controller: search,
            focusNode: searchFocus,
            enabled: !busy && !resolving,
            onChanged: (v) => setState(() {
              settings = false;
              edited = v.trim().isNotEmpty;
              warning = null;
            }),
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => lookup(),
            decoration: InputDecoration(
              hintText: 'Search a place or address',
              suffixIcon: IconButton(
                tooltip: 'Find address',
                icon: const Icon(Icons.search),
                onPressed: () => lookup(),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!busy && edited)
                for (final name in matches.take(3))
                  ListTile(
                    leading: const Icon(Icons.place_outlined, color: green),
                    title: Text(name),
                    trailing: const Icon(Icons.north_west, size: 18),
                    onTap: () => town(name),
                  )
              else if (!busy && chosen == null)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final name in _towns.keys.take(2))
                      ActionChip(
                        label: Text(name),
                        onPressed: () => town(name),
                      ),
                  ],
                ),
              TextButton.icon(
                onPressed: busy ? null : () => lookup(gps: true),
                icon: const Icon(Icons.my_location),
                label: const Text('Use my current location'),
              ),
              if (busy || resolving) const LinearProgressIndicator(),
              if (resolving) hint('Finding the address for your pin…'),
              if (warning != null)
                Text(
                  warning!,
                  style: const TextStyle(color: Colors.deepOrange),
                ),
              if (settings)
                TextButton(
                  onPressed: () => serviceOff
                      ? Geolocator.openLocationSettings()
                      : Geolocator.openAppSettings(),
                  child: Text(
                    serviceOff ? 'Open location settings' : 'Open app settings',
                  ),
                ),
              if (chosen != null && !edited && !resolving) ...[
                panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title(
                        resolving
                            ? 'Locating pin…'
                            : approximate
                            ? 'Approximate location'
                            : owner
                            ? error ?? 'Shop pin in district'
                            : valid
                            ? 'Delivery available'
                            : 'Delivery unavailable',
                        17,
                      ),
                      hint(
                        "${chosen.label} • ${chosen.district ?? 'Outside Kerala'}",
                      ),
                      if (!owner)
                        Text(
                          '${zone!.store.kmTo(chosen).toStringAsFixed(1)} km from shop',
                        ),
                      if (approximate)
                        const Text(
                          'Tap your exact entrance on the map to check this pin.',
                        )
                      else if (!owner && error != null)
                        Text(error)
                      else if (_towns.containsKey(chosen.label))
                        const Text(
                          'Town centre selected. Tap the map to adjust the pin.',
                        ),
                    ],
                  ),
                  color: valid ? mint : const Color(0xfffff1db),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
          ClipRRect(
            borderRadius: radiusCorners,
            child: SizedBox(
              height: 274,
              child: FlutterMap(
                mapController: map,
                options: MapOptions(
                  initialCenter:
                      chosen?.point ??
                      centre?.point ??
                      (widget.ownerDistrict == 'Malappuram'
                          ? tirurCentre
                          : Districts.centre(widget.ownerDistrict!)),
                  initialZoom: chosen != null
                      ? 14
                      : owner
                      ? 8
                      : radius == 10
                      ? 10.4
                      : 11.4,
                  minZoom: 5,
                  maxZoom: 19,
                  onTap: (_, point) {
                    if (!busy) locatePin(point);
                  },
                ),
                children: [
                  if (fetchStreetTiles)
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.freshmart',
                      maxNativeZoom: 19,
                    ),
                  if (centre != null && radius != null)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: centre.point,
                          radius: radius * 1000.0,
                          useRadiusInMeter: true,
                          color: green.withValues(alpha: .13),
                          borderColor: green,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      if (!owner && centre != null)
                        Marker(
                          point: centre.point,
                          width: 34,
                          height: 34,
                          child: const CircleAvatar(
                            backgroundColor: green,
                            child: Icon(
                              Icons.storefront,
                              color: Colors.white,
                              size: 21,
                            ),
                          ),
                        ),
                      if (chosen != null)
                        Marker(
                          point: chosen.point,
                          width: 42,
                          height: 42,
                          alignment: Alignment.topCenter,
                          child: Icon(
                            Icons.location_pin,
                            color: valid ? green : Colors.deepOrange,
                            size: 42,
                          ),
                        ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.topRight,
                    child: Card(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final step in [1, -1])
                            IconButton(
                              icon: Icon(step > 0 ? Icons.add : Icons.remove),
                              onPressed: () => map.move(
                                map.camera.center,
                                map.camera.zoom + step,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Align(
                    alignment: Alignment.bottomRight,
                    child: ColoredBox(
                      color: Colors.white,
                      child: Text(
                        ' © OpenStreetMap contributors • ODbL ',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          gap,
          hint(
            'Tap the map to move your pin. The green circle shows the shop’s delivery radius.',
          ),
          gap,
          if (!picking) ...[
            TextButton(
              onPressed: busy
                  ? null
                  : () {
                      s.setDestination(null);
                      context.root(const Market());
                    },
              child: const Text('Browse without delivery'),
            ),
            if (!Navigator.canPop(context))
              TextButton(
                onPressed: context.logout,
                child: const Text('Back to welcome'),
              ),
          ],
        ],
      ],
      bottom: action(
        valid
            ? (owner ? 'Confirm shop pin' : 'Confirm delivery pin')
            : resolving
            ? 'Finding address…'
            : busy
            ? 'Finding location…'
            : edited
            ? 'Search for this place'
            : chosen == null
            ? 'Search for a location'
            : 'Choose another location',
        valid
            ? () {
                if (picking) {
                  Navigator.pop(context, chosen);
                } else {
                  s.setDestination(chosen);
                  context.root(const Market());
                }
              }
            : busy || resolving || (!owner && zone == null)
            ? null
            : edited
            ? () => lookup()
            : changePlace,
      ),
    );
  }
}

final radiusCorners = BorderRadius.circular(18);
