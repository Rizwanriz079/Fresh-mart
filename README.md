# FreshMart

A single-shop Flutter frontend for Android and iOS. The demo keeps accounts, shop settings, products, customer baskets, orders and support requests on one installation. It starts empty. Use fictional contact details.

## Run

Use Flutter stable with the mobile toolchain installed. Tested with Flutter 3.50.3 and Dart 3.14.3 in the Flutter test runner. Android needs the Android SDK. iOS needs Xcode on macOS.

```sh
cd freshmart
flutter pub get
flutter run
```

## Walk through a Tirur delivery

1. Tap **Super admin** and register the owner using a test number such as 9000000001. Enter **582941** for every demo verification.
2. Enter the shop name. Leave the address blank to fill it from the pin. Choose Malappuram and either 5 km or 10 km. Tap **Set shop pin**, search for Tirur or use your current location, tap the exact entrance and confirm. Enable **Include sample groceries** to try nine starter products.
3. Use **Add a product** or tap an inventory row to edit the picture, category, pack size, stock, price or description. A stock of zero shows Sold out. The dashboard switch pauses orders.
4. Tap **Shop as guest**. Choose a delivery pin by GPS, address search or a map tap. Confirm the entrance. Search for items, mark favourites and add items to the cart. Tap the location to test a different area. Anyone outside the permitted district or radius can browse only.
5. Choose **Log in to checkout** and register a separate customer number such as 9000000002. Your guest basket merges into that account. Proceed to checkout, save an address, choose instant delivery with a free rider or schedule a future delivery slot and confirm a demo payment.
6. From Home, open the person icon and log out. Sign back in using **Super admin** and the original number. Open Orders, choose the order and advance its status. Assign a rider before dispatch. Sign back in as the customer to see tracking and rewards.
7. In order details, use **Get help** to report an affected item. The owner can respond and resolve requests under Customer requests. Support messages stay on this device.

## Local demo rules

- There is one owner and one shop per installation. Clear the app's storage to reset the demo. Signed-in baskets and favourites survive sign-out. Guest selections last for the session.
- Delivery uses the selected pin. The street text supplies directions, and is not independently geocoded at checkout. The separate order tracking illustration represents owner-updated status, with no live rider tracking.
- Prices are in whole rupees. Standard delivery is ₹20, free from ₹500. The order discount defaults to 10% from ₹1,000. FREEDEL waives delivery from ₹200. Points accrue when the owner marks a delivery complete.
- No messages, payments or refunds are sent. Authentication is simulated. SharedPreferences stores demo data in plain local storage. Images selected from the gallery are copied into the app documents directory. Avoid real personal, payment or business information.
- Before releasing, provide server-side identity and authorization, shared inventory, transactional orders, real serviceability checks and payment verification. Configure production package IDs, icons and signing.

## Code guide

| File under lib | Responsibility |
| --- | --- |
| main.dart | Startup, Provider and Material theme |
| store.dart | Product model, local persistence and ChangeNotifier business rules |
| components.dart | Shared fields, buttons, cards, navigation, artwork and route illustration |
| owner.dart | Shop creation, inventory and dashboard |
| access.dart | Welcome, registration, login and verification |
| location.dart | Map, GPS, permission handling and address search |
| delivery.dart | Kerala district lookup, distance and radius eligibility |
| catalog.dart | Navigation, search, categories, favourites and product detail |
| checkout.dart | Cart, offers, addresses, slots and payment |
| orders.dart | Orders, status updates, tracking, account and rewards |
| support.dart | Item reports, photos, requests and local chat |

The artwork uses the supplied FreshMart homepage as a sprite sheet plus a newly generated splash photograph. Prices, labels, buttons and navigation are Flutter widgets. Inter is bundled with its license.

## Verify

```sh
flutter test
flutter test --dart-define=CAPTURE=true test/screens_test.dart
```

The first command runs the state, tap-through and layout tests. The second exports 390-pixel-wide logical screen views at 2× resolution to build/previews. Layout checks also exercise 320 and 768 logical pixels. The screenshots show the initial viewport. Scroll for more content in the app. These tests do not exercise native gallery permissions or replace physical-device testing.

## Customer reviews and owner edits

Open a delivered order, choose a product, and select Write a review. Choose 1–5 stars and enter a comment. Each customer has one editable review per purchased product. My account → My reviews shows that customer's submissions. Everyone on the same installation can see the average rating and comments in Product details → Customer reviews. Super admin → Product reviews lets the owner reply.

Inventory is shared by product ID. To check an edit, open the inventory row for Tomato, change its name and price, save, then select Shop as guest and search for the new name. Saved baskets use current prices and available stock. A placed order stores its own receipt so later price changes do not rewrite it. Moving the shop or shrinking its radius may disable checkout for previously saved pins. Customers can choose a supported area using the location selector.

All sync in this build is on one installation. Two phones do not share inventory, orders or reviews.


## Delivery zone and device checks

- This build supports all 14 Kerala districts. An address qualifies when its pin falls in the store district and the straight-line distance is at most the configured radius. The check runs again before order creation. Moving the shop pin does not move existing customer pins. A town or postcode search returns a suggested location. Confirm the precise destination on the map.
- When upgrading from a version without coordinates, set the store pin in Shop settings. Select a delivery pin and edit any old addresses to attach their own pins. Earlier text-only addresses cannot authorize checkout.
- On a physical phone, check GPS with location on, off and denied. Current location requests foreground access only. A reported accuracy worse than 100 m requires manual pin placement. The built-in town list supports offline suggestions including Calicut (Kozhikode) and Tirur (Thirur). Other addresses use the operating system geocoder. Online street maps and address lookup may require internet service. Map tiles reveal the visible region to the tile service. Saved pins are stored locally with the account or order. Sign out after testing.
- Try a delivery 7 km from the store within its district. It should be unavailable at 5 km and available at 10 km. A different district always fails. The widget tests disable online tiles and simulate GPS. Physical GPS accuracy, native permissions, geocoding and live tile delivery still need device checks.
- For production, revalidate pins, distance and district on a server. Refresh district polygons before relying on administrative boundaries and use an appropriate tile service for expected volume. The demo uses public OpenStreetMap tiles with flutter_map. Review https://operations.osmfoundation.org/policies/tiles/ and set your own application ID and user agent before distribution.

## Map data attribution

Map and boundary data © OpenStreetMap contributors, available under the Open Database License (ODbL) at https://www.openstreetmap.org/copyright and https://opendatacommons.org/licenses/odbl/1-0/. The included assets/kerala.geojson is a machine-readable extract of 14 district features from the 25 June 2021 Open Data Kerala snapshot at https://github.com/opendatakerala/kl_district. The extract is provided under ODbL. The polygons may differ from newer district boundaries.

## Order discounts in version 6

Open Super Admin → Order discount. Set the minimum item value in rupees and the discount percentage. The preview shows the price at the threshold. Save the rule to apply it to current carts and future orders on the same device. Placed orders retain their original prices.

By default, ₹999 receives no discount, ₹1,000 saves ₹100 and ₹1,500 saves ₹150. Delivery fees never count towards eligibility. The app rounds discounts down to whole rupees. The earlier FRESH10 code is retired. FREEDEL only affects delivery fees.

Turn on **Require reward points** to replace the automatic discount with an optional redemption on qualifying orders. Both the configured minimum and a balance of 100 points are required. Ten points save ₹1 up to the configured percentage. For ₹1,000 of items at 10%, 1,000 points save ₹100 and 500 points save ₹50. The customer confirms redemption in the cart or checkout.

Customers earn one point per complete ₹10 of discounted item value when an order is delivered. Earlier orders keep their balances. Profile → My rewards shows pending and available points. The dashboard separates automatic discounts and redeemed rewards for delivered orders. All data is local to the demo installation.

## Address autofill in version 7

Select a district, tap Set shop pin → Use my current location, and confirm the pin. Android looks up a street address from the coordinates. This lookup may send coordinates to the device’s geocoding provider. The GPS pin stays in place even if the lookup returns a nearby street. If an address is unavailable after five seconds, the app fills in the district and coordinates. Inaccurate readings still require a map tap. Shop and customer address fields are editable and preserve manual details. Tap Use address from pin to replace a manual entry. The shop name is entered separately.

The autofill tests simulate both Android geocoding responses and an offline provider. Check the actual street on a device before saving. The shop radius and district checks continue to use the selected coordinates.

## Delivery team and checkout in version 8

The Super Admin dashboard uses two columns from 900 logical pixels. A phone has the same controls in a single scrollable view. Open **Add delivery rider** and enter a name and a 10-digit work number. Use test numbers only. **Delivery team** lets you edit riders, set duty status and open their active orders. Taking a rider off duty prevents new assignments and leaves an existing task in place until reassignment or delivery.

Customers select an address and then **Choose delivery time**.

- **Instant delivery** is available when at least one on-duty rider is free. One rider is assigned when the customer places the order. The first available rider in registration order is selected. The app checks availability again at checkout.
- **Scheduled delivery** opens the date and time selector, including when no rider is available. This is a booking request. It does not reserve future rider capacity. The shop assigns a rider from the order details before dispatch.
- Each rider can hold one active assignment. Change rider from the order details or mark the order delivered to free the rider. Confirmation, order details and tracking show the assignment or a pending message. The rider's work number appears during active delivery.

The dispatch rules are in lib/dispatch.dart. Team management and assignment screens are in lib/riders.dart. This is a local demo with no remote dispatch, background GPS or cross-device updates. To test both roles, sign out and change accounts on the same installation. Run `flutter test` for the automated suite. For normal Flutter development run commands from the directory containing pubspec.yaml. The optional Android test build adapter is documented in apk/BUILD.md.
