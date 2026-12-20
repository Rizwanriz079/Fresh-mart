import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:freshmart/main.dart';
import 'package:freshmart/store.dart';
import 'package:freshmart/delivery.dart';
import 'locations.dart';

Store basket(int balance, [SharedPreferences? disk]) {
  final s = Store(disk);
  s.signIn('owner', registerName: 'Owner', asOwner: true);
  s.configure('Fresh', 'Street', DeliveryZone(tirur, 5));
  s.setOffer(minimum: 1000, rate: 10, requirePoints: true);
  s.publish(samples.first);
  s.signOut();
  s.signIn('buyer', registerName: 'Buyer');
  // A delivered order from the previous app version.
  s.orders.add({'id': 100, 'user': 'buyer', 'stage': 3, 'total': balance * 10});
  s.setDestination(nearby);
  s.accounts[s.user]['addresses'].add({'id': '1', 'pin': nearby.toJson()});
  s.address = '1';
  s.schedule(DateTime.now().add(const Duration(days: 1)));
  s.change(s.products.first, 25);
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  loadDistricts();
  test('Unlock, basket and coupon limits, no charge for an invalid order', () {
    final locked = basket(99)..useRewards(true);
    expect(locked.rewardDiscount, 0);
    final s = basket(100)..useRewards(true);
    expect(s.total, 990);
    s.slot = '';
    expect(s.checkout(), isNull);
    expect(s.points, 100);
    final rich = basket(2000)..useRewards(true);
    rich.change(rich.products.first, 5);
    expect(rich.rewardDiscount, 120);
    rich.coupon = 'FRESH10';
    rich.change(rich.products.first, -15);
    expect(rich.rewardDiscount, 0);
    expect(rich.total, 600);
    rich.useRewards(false);
    expect(rich.total, 600);
  });
  test(
    'Deduct once, persist balances, isolate accounts, earn after delivery',
    () async {
      SharedPreferences.setMockInitialValues({});
      final disk = await SharedPreferences.getInstance();
      final s = basket(1000, disk)..useRewards(true);
      final order = s.checkout()!;
      expect(order['total'], 900);
      expect(s.points, 0);
      expect(s.pendingPoints, 90);
      expect(s.checkout(), isNull);
      final restored = Store(disk)..signIn('buyer');
      expect(restored.points, 0);
      restored.signOut();
      restored.signIn('other', registerName: 'Other');
      expect(restored.pendingPoints, 0);
      expect(restored.points, 0);
      restored.signOut();
      restored.signIn('owner');
      expect(restored.rewardsGiven, 0);
      restored.saveRider('Test rider', '9000000099');
      restored.assign(restored.orders.first, restored.riders.first);
      for (int i = 0; i < 4; i++) {
        restored.advance(restored.orders.first);
      }
      expect(restored.rewardsGiven, 100);
      restored.signOut();
      restored.signIn('buyer');
      expect(restored.points, 90);
      expect(restored.pendingPoints, 0);
    },
  );
  testWidgets('Customer can preview savings and turn off redemption', (
    t,
  ) async {
    final s = basket(1000);
    await t.pumpWidget(FreshMart(s, start: const Cart()));
    await t.pumpAndSettle();
    final toggle = find.byType(SwitchListTile);
    await t.ensureVisible(toggle);
    await t.tap(toggle);
    await t.pumpAndSettle();
    expect(find.text('Reward savings'), findsOneWidget);
    expect(s.total, 900);
    expect(s.points, 1000);
    await t.tap(toggle);
    await t.pumpAndSettle();
    expect(s.total, 1000);
  });
}
