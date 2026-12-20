import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freshmart/main.dart';
import 'package:freshmart/delivery.dart';
import 'package:freshmart/store.dart';
import 'package:latlong2/latlong.dart';

import 'locations.dart';

void main() {
  loadDistricts();
  fetchStreetTiles = false;
  final calicut = Pin('Kozhikode', const LatLng(11.259, 75.781));
  for (final shop in [tirur, calicut]) {
    testWidgets('Calicut from ${shop.label} and switching town', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 720);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final store = Store()
        ..shop = {'name': 'Demo', 'open': true}
        ..zone = DeliveryZone(shop, 5);
      await t.pumpWidget(FreshMart(store, start: const Location()));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'kozhikode');
      await t.pumpAndSettle();
      await t.tap(find.text('Calicut (Kozhikode)'));
      await t.pumpAndSettle();
      expect(find.text('Calicut (Kozhikode) • Kozhikode'), findsOneWidget);
      if (shop == calicut) {
        expect(find.text('Delivery available'), findsOneWidget);
        await t.tap(find.text('Confirm delivery pin'));
        await t.pumpAndSettle();
        expect(store.serves, isTrue);
      } else {
        expect(find.text('Outside Malappuram district'), findsOneWidget);
        expect(find.text('Confirm delivery pin'), findsNothing);
        await t.tap(find.text('Choose another location'));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'thirur');
        await t.testTextInput.receiveAction(TextInputAction.search);
        await t.pumpAndSettle();
        expect(find.text('Delivery available'), findsOneWidget);
      }
    });
  }
}
