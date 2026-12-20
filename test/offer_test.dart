import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:freshmart/main.dart';
import 'package:freshmart/store.dart';
import 'package:freshmart/delivery.dart';
import 'locations.dart';

Store shop([SharedPreferences? disk]) {
  final s = Store(disk);
  s.signIn('owner', registerName: 'Owner', asOwner: true);
  s.configure('Market', 'Street', DeliveryZone(tirur, 5));
  s.publish(
    const Product('1', 'Grocery', 'Staples', '1 pack', 1, 5000, 'Tomato'),
  );
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  loadDistricts();
  test('₹999, ₹1000 and ₹1500. No code bypass or double discount', () {
    final s = shop()..signOut();
    final p = s.products.single;
    s.change(p, 999);
    s.coupon = 'FRESH10';
    expect(s.total, 999);
    s.change(p, 1);
    expect(s.total, 900);
    s.signIn('buyer', registerName: 'Buyer');
    s.useRewards(true);
    expect(s.rewardDiscount, 0);
    expect(s.total, 900);
    s.change(p, 500);
    expect(s.total, 1350);
    s.change(p, -501);
    expect(s.total, 999);
    expect(
      () => s.setOffer(minimum: 1, rate: 100, requirePoints: false),
      throwsStateError,
    );
  });
  test(
    'Owner edits survive shop changes and restart. Fees never qualify.',
    () async {
      SharedPreferences.setMockInitialValues({});
      final disk = await SharedPreferences.getInstance();
      final s = shop(disk);
      expect(
        () => s.setOffer(minimum: 0, rate: 10, requirePoints: false),
        throwsArgumentError,
      );
      expect(
        () => s.setOffer(minimum: 200, rate: 101, requirePoints: false),
        throwsArgumentError,
      );
      s.setOffer(minimum: 400, rate: 15, requirePoints: false);
      s.configure('New', 'Street', DeliveryZone(tirur, 10));
      s.signOut();
      final r = Store(disk);
      r.change(r.products.single, 399);
      expect(r.total, 419);
      r.change(r.products.single, 1);
      expect(r.total, 360);
    },
  );
  testWidgets('Super admin saves minimum, percentage and points requirement', (
    t,
  ) async {
    final s = shop();
    await t.pumpWidget(FreshMart(s, start: const OrderOffer()));
    await t.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, '1500');
    await t.enterText(fields.last, '12');
    await t.pumpAndSettle();
    await t.tap(find.byType(SwitchListTile));
    await t.pumpAndSettle();
    await t.tap(find.text('Save discount'));
    await t.pumpAndSettle();
    expect(s.offerMinimum, 1500);
    expect(s.offerRate, 12);
    expect(s.pointsOnly, true);
  });
}
