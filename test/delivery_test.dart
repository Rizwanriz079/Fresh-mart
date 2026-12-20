import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:freshmart/delivery.dart';
import 'locations.dart';

void main() {
  loadDistricts();
  Pin north(double km) => Pin(
    'Nearby',
    LatLng(
      tirur.point.latitude + km * 180 / (pi * 6371),
      tirur.point.longitude,
    ),
  );
  test('Same district is required even near a boundary', () {
    expect(Districts.names.length, 14);
    expect(tirur.district, 'Malappuram');
    expect(outside.district, 'Thrissur');
    expect(DeliveryZone(tirur, 10).issue(outside), contains('district'));
    // Walk the boundary between Malappuram and Thrissur with short test steps.
    var previous = tirur;
    bool crossed = false;
    for (int i = 1; i <= 60; i++) {
      final next = Pin(
        'Boundary',
        LatLng(
          10.914 + (10.655 - 10.914) * i / 60,
          75.923 + (76.244 - 75.923) * i / 60,
        ),
      );
      if (next.district != null &&
          previous.district != null &&
          next.district != previous.district) {
        expect(previous.kmTo(next), lessThan(5));
        expect(DeliveryZone(previous, 5).issue(next), contains('district'));
        crossed = true;
        break;
      }
      previous = next;
    }
    expect(crossed, true);
  });
  test('Exact radius included, 1 metre beyond rejected', () {
    for (final radius in [5, 10]) {
      final zone = DeliveryZone(tirur, radius);
      expect(zone.issue(null), isNotNull);
      expect(zone.issue(nearby), isNull);
      expect(zone.issue(north(radius.toDouble())), isNull);
      expect(zone.issue(north(radius + .001)), contains('radius'));
    }
    expect(DeliveryZone(tirur, 5).issue(north(7)), isNotNull);
    expect(DeliveryZone(tirur, 10).issue(north(7)), isNull);
  });
}
