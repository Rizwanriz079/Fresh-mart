import 'package:freshmart/delivery.dart';
import 'locations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freshmart/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  loadDistricts();
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Owner inventory, guest merge, restricted checkout and tracking survive restart',
    () async {
      SharedPreferences.setMockInitialValues({});
      final disk = await SharedPreferences.getInstance();
      final s = Store(disk);
      expect(s.serves, false);
      s.signIn('owner@demo.in', registerName: 'Shop owner', asOwner: true);
      s.configure('Fresh Market', 'Main Road', DeliveryZone(tirur, 5));
      s.publish(samples.first);
      s.signOut();
      expect(() => s.publish(samples.last), throwsStateError);
      s.change(s.products.first, 15);
      expect(s.checkout(), isNull);
      s.signIn('9000000000', registerName: 'Customer');
      expect(s.subtotal, 600);
      s.setDestination(outside);
      s.accounts[s.user]['addresses'].add({
        'area': 'Tirur',
        'pin': nearby.toJson(),
        'id': '1',
      });
      s.address = '1';
      s.schedule(DateTime.now().add(const Duration(days: 1)));
      expect(s.checkout(), isNull);
      s.setDestination(nearby);
      s.address = '1';
      s.schedule(DateTime.now().add(const Duration(days: 1)));
      s.coupon = 'FRESH10';
      expect(s.total, 600);
      final order = s.checkout()!;
      expect(s.checkout(), isNull);
      expect(s.products.single.stock, 20);
      s.advance(order);
      expect(order['stage'], 0);
      s.signOut();
      final restored = Store(disk);
      restored.signIn('owner@demo.in');
      expect(restored.products.single.stock, 20);
      restored.saveRider('Test rider', '9000000099');
      restored.assign(restored.orders.first, restored.riders.first);
      for (int i = 0; i < 4; i++) {
        restored.advance(restored.orders.single);
      }
      restored.signOut();
      restored.signIn('9000000001', registerName: 'Another customer');
      expect(restored.myOrders, isEmpty);
      restored.signOut();
      restored.signIn('9000000000');
      expect(restored.myOrders.single['stage'], 3);
      expect(restored.points, 60);
      restored.rate('1', 4, 'Fresh');
      restored.rate('1', 5, 'Very fresh');
      expect(restored.reviews.length, 1);
      expect(
        () => restored.reply(restored.reviews.single, 'Hi'),
        throwsStateError,
      );
      restored.signOut();
      restored.signIn('owner@demo.in');
      restored.reply(restored.reviews.single, 'Thank you');
      final reopened = Store(disk);
      reopened.signIn('9000000001');
      expect(reopened.reviewsFor('1').single['reply'], 'Thank you');
      expect(() => reopened.rate('1', 2, 'No purchase'), throwsStateError);
    },
  );

  test(
    'Owner edits update the saved basket, pricing and delivery restrictions',
    () {
      final s = Store();
      s.signIn('owner', registerName: 'Owner', asOwner: true);
      s.configure('Local Market', 'Main Road', DeliveryZone(tirur, 5));
      s.publish(samples.first);
      s.signOut();
      s.signIn('buyer', registerName: 'Customer');
      s.setDestination(nearby);
      s.change(s.products.first, 3);
      s.favourites.add('1');
      s.save();
      s.signOut();
      s.signIn('owner');
      s.publish(
        const Product(
          '1',
          'Organic tomato',
          'Vegetables',
          '1 kg',
          55,
          2,
          'Tomato',
        ),
      );
      s.configure('Fresh Market', 'South Road', DeliveryZone(tanur, 5));
      s.signOut();
      s.signIn('buyer');
      expect(s.area, 'Tirur');
      expect(s.serves, false);
      expect(s.bag.single.name, 'Organic tomato');
      expect(s.subtotal, 165);
      expect(s.favourites, contains('1'));
      s.setDestination(tanur);
      s.accounts[s.user]['addresses'].add({
        'area': 'Tanur',
        'pin': tanur.toJson(),
        'id': '2',
      });
      s.address = '2';
      s.schedule(DateTime.now().add(const Duration(days: 1)));
      expect(s.checkout(), isNull);
      s.change(s.bag.single, -1);
      final order = s.checkout()!;
      expect(order['total'], 130);
      expect(() => s.rate('1', 4, 'Too early'), throwsStateError);
      s.signOut();
      s.signIn('owner');
      s.publish(samples.first);
      expect(order['items'][0]['price'], 55);
      expect(s.products.single.price, 40);
    },
  );
}
