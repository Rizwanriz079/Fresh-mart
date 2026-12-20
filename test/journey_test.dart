import 'package:flutter_map/flutter_map.dart';

import 'locations.dart';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freshmart/main.dart';
import 'package:freshmart/store.dart';

void main() {
  loadDistricts();
  fetchStreetTiles = false;
  testWidgets('Owner setup through guest checkout and order confirmation', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      await (FontLoader('Inter')
            ..addFont(rootBundle.load('assets/Inter_400Regular.ttf'))
            ..addFont(rootBundle.load('assets/Inter_700Bold.ttf')))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    final s = Store();
    await t.pumpWidget(FreshMart(s));
    Future<void> tap(String label) async {
      final finder = find.text(label).first;
      await t.ensureVisible(finder);
      await t.pumpAndSettle();
      await t.tap(finder);
      await t.pumpAndSettle();
    }

    Future<void> enter(int index, String input) async {
      await t.enterText(find.byType(TextField).at(index), input);
      await t.pumpAndSettle();
    }

    await tap('Super admin');
    await enter(0, 'Shop owner');
    await enter(1, '9000000001');
    await tap('Send code');
    await enter(0, '582941');
    await tap('Verify & continue');
    await enter(0, 'Tirur Market');
    await enter(1, 'Main Road');
    Future<void> pinCentre() async {
      final map = find.byType(FlutterMap);
      await t.ensureVisible(map);
      await t.pumpAndSettle();
      await t.tap(map);
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle();
    }

    await tap('Set shop pin');
    await pinCentre();
    await tap('Confirm shop pin');
    await tap('Include sample groceries');
    await tap('Create shop');
    expect(s.admin, true);
    expect(s.shop['street'], 'Main Road');
    expect(s.products.length, 9);
    // Inventory follows the management and active delivery panels on phones.
    await t.scrollUntilVisible(
      find.text('Tomato'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tap('Tomato');
    await enter(0, 'Local tomato');
    await enter(1, '55');
    await tap('Save product');
    // Scroll back from the inventory to the shop controls.
    await t.scrollUntilVisible(
      find.text('Shop as guest'),
      -240,
      scrollable: find.byType(Scrollable).first,
    );
    await tap('Shop as guest');
    // Simulate native GPS responses while exercising the actual Flutter UI.
    var fix = outside;
    var allowed = false;
    var precise = false;
    var enabled = false;
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      switch (call.method) {
        case 'isLocationServiceEnabled':
          return enabled;
        case 'checkPermission':
          return allowed ? 2 : 1;
        case 'getCurrentPosition':
          return {
            'latitude': fix.point.latitude,
            'longitude': fix.point.longitude,
            'accuracy': precise ? 6.0 : 800.0,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          };
        default:
          return null;
      }
    });
    await tap('Use my current location');
    expect(find.text('Open location settings'), findsOneWidget);
    enabled = true;
    await tap('Use my current location');
    expect(find.text('Open app settings'), findsOneWidget);
    allowed = true;
    await tap('Use my current location');
    expect(find.text('Approximate location'), findsOneWidget);
    expect(find.text('Confirm delivery pin'), findsNothing);
    await pinCentre();
    expect(find.text('Delivery unavailable'), findsOneWidget);
    expect(s.serves, isFalse);
    precise = true;
    fix = nearby;
    await tap('Use my current location');
    await tap('Confirm delivery pin');
    await tap('Shop now  →');
    await tap('Local tomato');
    expect(find.text('₹55  /  1 kg'), findsOneWidget);
    await tap('Add');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.shopping_cart_outlined).first);
    await t.pumpAndSettle();
    await tap('Log in to checkout');
    await tap('New to FreshMart? Register');
    await enter(0, 'Customer');
    await enter(1, '9000000002');
    await tap('Send code');
    await enter(0, '582941');
    await tap('Verify & continue');
    await tap('Proceed to checkout');
    await tap('Add address');
    await enter(2, 'Hill Street');
    await tap('Save address');
    await tap('Choose delivery time');
    await tap('Scheduled delivery');
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    await tap('${tomorrow.day}/${tomorrow.month}/${tomorrow.year}');
    await tap('10:00 – 12:00');
    await tap('Continue to payment');
    await tap('Place order  •  ₹75');
    expect(s.orders.single['total'], 75);
    await tap('Track order');
    expect(find.text('Current status'), findsOneWidget);
  });
}
