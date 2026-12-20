import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:freshmart/main.dart';
import 'package:freshmart/store.dart';
import 'package:freshmart/delivery.dart';
import 'locations.dart';

Store owner([SharedPreferences? disk]) {
  final s = Store(disk)..signIn('owner', registerName: 'Owner', asOwner: true);
  s.configure('Market', 'Main street', DeliveryZone(tirur, 5), demo: true);
  return s;
}

void customer(Store s) {
  s.signOut();
  s.signIn('buyer', registerName: 'Buyer');
  s.setDestination(nearby);
  s.accounts[s.user]['addresses'].add({
    'id': '1',
    'pin': nearby.toJson(),
    'street': 'Street',
    'area': 'Area',
    'name': 'Buyer',
    'phone': '9000000011',
  });
  s.address = '1';
  s.change(s.products.first, 1);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  loadDistricts();
  test(
    'Instant allocation, busy rider, restart, reassignment and release',
    () async {
      SharedPreferences.setMockInitialValues({});
      final disk = await SharedPreferences.getInstance();
      final s = owner(disk);
      expect(s.saveRider('A', '123'), isNotNull);
      expect(s.saveRider('A', '9000000001'), isNull);
      expect(s.saveRider('B', '9000000001'), isNotNull);
      s.setDuty(s.riders.first, false);
      expect(s.availableRiders, isEmpty);
      s.setDuty(s.riders.first, true);
      customer(s);
      expect(() => s.saveRider('B', '9000000002'), throwsStateError);
      s.chooseInstant();
      final o = s.checkout()!;
      expect(o['mode'], 'instant');
      expect(o['rider']['name'], 'A');
      s.change(s.products.first, 1);
      s.address = '1';
      s.chooseInstant();
      expect(s.checkout(), isNull);
      final r = Store(disk)..signIn('owner');
      expect(r.availableRiders, isEmpty);
      r.saveRider('B', '9000000002');
      final task = r.orders.first;
      expect(r.assign(task, r.riders.last), true);
      expect(r.availableRiders.single['name'], 'A');
      for (var i = 0; i < 3; i++) {
        r.advance(task);
      }
      expect(r.availableRiders.length, 2);
      expect(r.assign(task, r.riders.first), false);
      r.saveRider('Updated', '9000000002', existing: r.riders.last);
      expect(task['rider']['name'], 'B');
    },
  );
  test(
    'Scheduled order works without riders. Dispatch requires assignment',
    () {
      final s = owner();
      customer(s);
      s.chooseInstant();
      expect(s.checkout(), isNull);
      expect(() => s.schedule(DateTime(2020)), throwsArgumentError);
      s.schedule(DateTime.now().add(const Duration(days: 1)));
      final order = s.checkout()!;
      expect(order['mode'], 'scheduled');
      expect(order['rider'], isNull);
      s.signOut();
      s.signIn('owner');
      s.advance(order);
      s.advance(order);
      expect(order['stage'], 1);
      s.saveRider('Rider', '9000000001');
      s.assign(order, s.riders.single);
      s.advance(order);
      expect(order['stage'], 2);
    },
  );
  testWidgets(
    'Wide dashboard adds rider and customer selects instant delivery',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1280, 900);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final s = owner();
      Future<void> show(Widget page) async {
        await t.pumpWidget(FreshMart(s, key: UniqueKey(), start: page));
        await t.pumpAndSettle();
      }

      Future<void> tap(String label) async {
        final f = find.text(label);
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await show(const Dashboard());
      expect(
        t.getTopLeft(find.text('Active deliveries')).dx,
        greaterThan(t.getTopLeft(find.text('Manage shop')).dx),
      );
      await tap('Add delivery rider');
      await t.enterText(find.byType(TextField).first, 'Rider One');
      await t.enterText(find.byType(TextField).last, '9000000001');
      await tap('Save rider');
      expect(s.availableRiders.length, 1);
      await tap('Delivery team');
      expect(find.text('Rider One'), findsOneWidget);
      customer(s);
      t.view.physicalSize = const Size(390, 844);
      await show(const Slots());
      await tap('Instant delivery');
      await tap('Continue to payment');
      await tap('Place order  •  ₹${s.total}');
      expect(find.text('Rider One'), findsOneWidget);
      await tap('Track order');
      expect(find.text('Rider One'), findsOneWidget);
    },
  );
}
