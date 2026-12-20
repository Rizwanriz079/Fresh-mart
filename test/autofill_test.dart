import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding_android/geocoding_android.dart';
import 'package:freshmart/main.dart';
import 'package:freshmart/store.dart';
import 'locations.dart';

void main() {
  loadDistricts();
  fetchStreetTiles = false;
  test('Address summary lists the detected street only once', () {
    expect(
      addressLabel({
        'street': 'Main Road, Tirur',
        'area': 'Main Road, Tirur',
        'name': 'Buyer',
        'phone': '123',
      }),
      'Main Road, Tirur\nBuyer • 123',
    );
  });
  const geocoder = MethodChannel('flutter.baseflow.com/geocoding');
  const gps = MethodChannel('flutter.baseflow.com/geolocator');
  for (final offline in [false, true]) {
    testWidgets('GPS fills shop address and customer form, offline=$offline', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 900);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      GeocodingAndroid.registerWith();
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(gps, (call) async {
        switch (call.method) {
          case 'isLocationServiceEnabled':
            return true;
          case 'checkPermission':
            return 2;
          case 'getCurrentPosition':
            return {
              'latitude': tirur.point.latitude,
              'longitude': tirur.point.longitude,
              'accuracy': 5.0,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            };
          default:
            throw StateError(call.method);
        }
      });
      int lookups = 0;
      messenger.setMockMethodCallHandler(geocoder, (call) async {
        expect(call.method, 'placemarkFromCoordinates');
        expect(call.arguments['latitude'], tirur.point.latitude);
        lookups++;
        if (offline) throw PlatformException(code: 'offline');
        return [
          {
            'street': 'Station Road, Tirur',
            'locality': 'Tirur',
            'postalCode': '676101',
          },
        ];
      });
      final s = Store()..signIn('owner', registerName: 'Owner', asOwner: true);
      await t.pumpWidget(FreshMart(s, start: const ShopForm()));
      await t.pumpAndSettle();
      Future<void> tap(String label) async {
        final target = find.text(label);
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        await t.tap(target);
        await t.pumpAndSettle();
      }

      await t.enterText(find.byType(TextField).first, 'Demo');
      await tap('Set shop pin');
      await tap('Use my current location');
      final expected = offline
          ? 'Malappuram (10.91400, 75.92300)'
          : 'Station Road, Tirur, 676101';
      expect(lookups, 1);
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        expected,
      );
      await tap('Confirm shop pin');
      expect(
        t.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        expected,
      );
      await tap('Create shop');
      expect(s.shop['street'], expected);
      expect(s.zone!.store.point, tirur.point);
      s.signOut();
      s.signIn('9000000000', registerName: 'Customer');
      s.setDestination(s.zone!.store);
      await t.pumpWidget(
        FreshMart(s, key: UniqueKey(), start: const AddressForm()),
      );
      await t.pumpAndSettle();
      expect(
        t.widget<TextField>(find.byType(TextField).at(2)).controller!.text,
        expected,
      );
    });
  }
}
