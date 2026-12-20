import 'dart:convert';
import 'dart:math' as math;
import 'package:latlong2/latlong.dart';

/// The district is always derived from coordinates, never from typed text.
class Pin {
  final String label;
  final LatLng point;
  final String? district;
  Pin(this.label, this.point) : district = Districts.lookup(point);
  Map<String, dynamic> toJson() => {
    'label': label,
    'lat': point.latitude,
    'lon': point.longitude,
  };
  static Pin? read(dynamic data) {
    if (data is! Map || data['lat'] is! num || data['lon'] is! num) return null;
    return Pin(
      data['label'] ?? 'Pinned location',
      LatLng(data['lat'].toDouble(), data['lon'].toDouble()),
    );
  }

  double kmTo(Pin other) {
    const radians = math.pi / 180;
    final a = point, b = other.point;
    final h =
        math.pow(math.sin((b.latitude - a.latitude) * radians / 2), 2) +
        math.cos(a.latitude * radians) *
            math.cos(b.latitude * radians) *
            math.pow(math.sin((b.longitude - a.longitude) * radians / 2), 2);
    return 12742.0 * math.asin(math.sqrt(h.clamp(0, 1)));
  }
}

class Districts {
  static final _shapes = <String, List<_Polygon>>{};
  static List<String> get names => _shapes.keys.toList()..sort();
  static void load(String geojson) {
    _shapes.clear();
    for (final feature in jsonDecode(geojson)['features']) {
      final name = (feature['properties']['name'] as String).replaceFirst(
        ' district',
        '',
      );
      final geom = feature['geometry'];
      final coords = geom['coordinates'];
      _shapes[name] = [
        for (final rings in geom['type'] == 'Polygon' ? [coords] : coords)
          _Polygon(rings),
      ];
    }
  }

  static LatLng centre(String district) {
    final polygon = _shapes[district]!.reduce(
      (a, b) => a.rings.first.length > b.rings.first.length ? a : b,
    );
    return LatLng(
      (polygon.south + polygon.north) / 2,
      (polygon.east + polygon.west) / 2,
    );
  }

  static String? lookup(LatLng point) {
    for (final entry in _shapes.entries) {
      if (entry.value.any((polygon) => polygon.contains(point)))
        return entry.key;
    }
    return null;
  }
}

class _Polygon {
  final List rings;
  double west = 180, east = -180, south = 90, north = -90;
  _Polygon(this.rings) {
    for (final pair in rings.first) {
      final double x = pair[0].toDouble(), y = pair[1].toDouble();
      west = math.min(west, x);
      east = math.max(east, x);
      south = math.min(south, y);
      north = math.max(north, y);
    }
  }
  bool contains(LatLng p) {
    final x = p.longitude, y = p.latitude;
    if (x < west || x > east || y < south || y > north) return false;
    // Even–odd ray crossing also excludes interior holes.
    bool inside = false;
    for (final ring in rings) {
      var prev = ring.last;
      for (final next in ring) {
        if ((prev[1] > y) != (next[1] > y) &&
            x <
                (next[0] - prev[0]) * (y - prev[1]) / (next[1] - prev[1]) +
                    prev[0])
          inside = !inside;
        prev = next;
      }
    }
    return inside;
  }
}

class DeliveryZone {
  final Pin store;
  final int radius;
  DeliveryZone(this.store, this.radius) {
    if (store.district == null || !const [5, 10].contains(radius))
      throw ArgumentError('Invalid service zone');
  }
  String? issue(Pin? destination) {
    if (destination == null) return 'Choose a delivery pin';
    if (destination.district != store.district)
      return 'Outside ${store.district} district';
    if (store.kmTo(destination) > radius + 1e-9)
      return 'Outside the $radius km radius';
    return null;
  }
}
