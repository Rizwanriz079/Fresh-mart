import 'package:freshmart/delivery.dart';
import 'locations.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freshmart/main.dart';
import 'package:freshmart/store.dart';

void main() {
  loadDistricts();
  fetchStreetTiles = false;
  testWidgets('Render shop and customer screens', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await (FontLoader('Inter')
            ..addFont(rootBundle.load('assets/Inter_400Regular.ttf'))
            ..addFont(rootBundle.load('assets/Inter_700Bold.ttf')))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    final s = Store();
    Future<void> show(String label, Widget screen) async {
      for (final width in [390, 320, 768]) {
        tester.view.physicalSize = Size(
          width.toDouble(),
          width == 320 ? 640 : 844,
        );
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: FreshMart(s, start: screen),
          ),
        );
        if (label == '01-Welcome' && width == 390) {
          await tester.runAsync(() async {
            final context = tester.element(find.byType(Welcome));
            for (final name in ['market', 'splash']) {
              await precacheImage(AssetImage('assets/$name.png'), context);
            }
          });
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$label at $width');
        if (width == 390 && const bool.fromEnvironment('CAPTURE')) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject() as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            Directory('build/previews').createSync(recursive: true);
            File(
              'build/previews/$label.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    }

    await show('01-Welcome', const Welcome());
    await show('02-Owner', const Access(owner: true, register: true));
    s.signIn('owner@demo.in', registerName: 'Shop owner', asOwner: true);
    await show('03-Setup', const ShopForm());
    s.configure(
      'Tirur Fresh Market',
      'Main Road, Tirur',
      DeliveryZone(tirur, 5),
      demo: true,
    );
    await show('04-Dashboard', const Dashboard());
    await show('05-Product', ProductForm(item: s.products.first));
    s.signOut();
    await show('06-Login', const Access());
    await show('07-Register', const Access(register: true));
    await show('08-Code', const Verify('customer@demo.in', null, false, false));
    s.setDestination(nearby);
    await show('09-Location', const Location());
    await show('10-Home', const Market());
    await show('11-Categories', const Market(index: 1));
    await show('12-Search', const Catalogue());
    await show('13-Vegetables', const Catalogue(category: 'Vegetables'));
    s.favourites.add('1');
    await show('14-Detail', Detail(s.products.first));
    await show('15-Favourites', const Catalogue(likes: true));
    for (final p in s.products.take(3)) {
      s.change(p, 1);
    }
    s.signIn('9000000000', registerName: 'Aisha');
    await show('16-Cart', const Cart());
    await show('17-Coupons', const Coupons());
    s.accounts[s.user]['addresses'].add({
      'name': 'Aisha',
      'type': 'Home',
      'area': 'Tirur',
      'pin': nearby.toJson(),
      'street': '12, Main Road',
      'phone': s.user,
      'id': '1',
    });
    s.address = '1';
    await show('18-Addresses', const Addresses(checkout: true));
    await show('19-Address', const AddressForm());
    await show('20-Slots', const Slots());
    s.schedule(DateTime.now().add(const Duration(days: 1)));
    await show('21-Review', const Review());
    await show('22-Payment', const Payment());
    final o = s.checkout()!;
    await show('23-Confirmed', Confirmed(o));
    await show('24-Tracking', Tracking(o));
    await show('25-Orders', const Orders());
    await show('26-Summary', OrderDetails(o));
    await show('27-Profile', const Profile());
    await show('28-Help', Help(o));
    await show('29-Report', Report(o, 'Damaged item'));
    s.tickets.add({
      'stage': 1,
      'issue': 'Damaged item',
      'order': 1048,
      'user': s.user,
      'products': 'Tomato',
      'image': '',
      'messages': ['Customer • Two tomatoes arrived crushed.'],
    });
    await show('30-Requests', const Requests());
    await show('31-Chat', Thread(s.tickets.first));
    s.signOut();
    s.signIn('owner@demo.in');
    await show('33-Shop-settings', const ShopForm());
    await show('34-New-product', const ProductForm());
    await show('35-Manage-orders', const Orders());
    s.saveRider('Test rider', '9000000099');
    s.assign(o, s.riders.first);
    await show('36-Update-status', OrderDetails(o));
    await show('37-Respond', Thread(s.tickets.first));
    s.advance(o);
    s.advance(o);
    s.signOut();
    s.signIn('9000000000');
    await show('38-On-the-way', Tracking(o));
    await show('39-Returning-shopper', const Market());
    s.signOut();
    s.signIn('owner@demo.in');
    s.advance(o);
    s.signOut();
    s.signIn('9000000000');
    await show('32-Rewards', const Rewards());
    await show('41-Write-review', const ReviewEditor('1'));
    s.rate(
      '1',
      5,
      'Ripe tomatoes, packed carefully. They arrived without bruises.',
    );
    s.signOut();
    s.signIn('owner@demo.in');
    await show('42-Shop-reviews', const Reviews());
    s.reply(
      s.reviews.first,
      'Thanks for letting us know. We pack each order here in Tirur.',
    );
    s.signOut();
    s.signIn('9000000000');
    await show('43-Customer-reviews', const Reviews(productId: '1'));
    await show('44-My-reviews', const Reviews());
    s.setDestination(outside);
    await show('40-Outside-area', const Location());
  });
}
