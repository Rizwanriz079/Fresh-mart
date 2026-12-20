part of 'main.dart';

// Street tiles are disabled by widget tests, which exercise real pin geometry.
bool fetchStreetTiles = true;
const tirurCentre = LatLng(10.914, 75.923);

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
  bool get owner => widget.ownerDistrict != null;
  late Pin? pin = widget.initial ?? (owner ? null : context.store.destination);
  String? warning;
  bool busy = false, settings = false, edited = false, serviceOff = false;
  @override
  void dispose() {
    search.dispose();
    map.dispose();
    super.dispose();
  }

  void select(Pin value, {bool focus = false}) {
    if (!mounted) return;
    setState(() {
      pin = value;
      warning = null;
      settings = false;
      edited = false;
      search.clear();
    });
    if (focus)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) map.move(value.point, 15);
      });
  }

  Future<void> lookup({bool gps = false}) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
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
            timeLimit: Duration(seconds: 18),
          ),
        );
        if (!mounted) return;
        final point = LatLng(pos.latitude, pos.longitude);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) map.move(point, 16);
        });
        if (pos.accuracy > 100) {
          warning = 'GPS is approximate. Tap the exact entrance to confirm.';
          return;
        }
        select(Pin('Current location', point));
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
      warning = 'Could not locate this address. Try again or tap the map.';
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
    final valid = chosen != null && error == null && !busy && !edited;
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
            enabled: !busy,
            onChanged: (v) => setState(() {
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
          TextButton.icon(
            onPressed: busy ? null : () => lookup(gps: true),
            icon: const Icon(Icons.my_location),
            label: const Text('Use my current location'),
          ),
          Column(
            children: [
              if (busy) const LinearProgressIndicator(),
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
            ],
          ),
          ClipRRect(
            borderRadius: radiusCorners,
            child: SizedBox(
              height: 252,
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
                      : 11,
                  minZoom: 5,
                  maxZoom: 19,
                  onTap: (_, point) {
                    if (!busy) select(Pin('Map pin', point));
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
            'Tap the exact entrance. A town search may point to the town centre.',
          ),
          gap,
          if (chosen != null && !edited)
            panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title(
                    error ??
                        (owner ? 'Shop pin in district' : 'Delivery available'),
                    17,
                  ),
                  hint(
                    "${chosen.label} • ${chosen.district ?? 'Outside Kerala'}",
                  ),
                  if (!owner)
                    Text(
                      '${zone!.store.kmTo(chosen).toStringAsFixed(2)} km from shop',
                    ),
                  hint(
                    '${chosen.point.latitude.toStringAsFixed(5)}, ${chosen.point.longitude.toStringAsFixed(5)}',
                  ),
                ],
              ),
              color: valid ? mint : const Color(0xfffff1db),
            ),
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
        owner
            ? 'Confirm shop pin'
            : valid
            ? 'Confirm delivery pin'
            : chosen == null || edited
            ? 'Select a location'
            : 'Delivery unavailable',
        valid
            ? () {
                if (picking) {
                  Navigator.pop(context, chosen);
                } else {
                  s.setDestination(chosen);
                  context.root(const Market());
                }
              }
            : null,
      ),
    );
  }
}

final radiusCorners = BorderRadius.circular(18);
