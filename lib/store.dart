import 'delivery.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;
const categories = [
  'Vegetables',
  'Fruits',
  'Dairy',
  'Bakery',
  'Staples',
  'Drinks',
  'Snacks',
  'Other',
];
const stages = ['Confirmed', 'Packed', 'Out for delivery', 'Delivered'];
const offers = {
  'FRESH10': '10% off from ₹500',
  'FREEDEL': 'Free delivery from ₹200',
};
String newId() => DateTime.now().microsecondsSinceEpoch.toString();
String keyOf(String input) => input.trim().toLowerCase();

class Product {
  final String id, name, category, unit, image, description;
  final int price, stock;
  const Product(
    this.id,
    this.name,
    this.category,
    this.unit,
    this.price,
    this.stock,
    this.image, [
    this.description = '',
  ]);
  Product withStock(int value) =>
      Product(id, name, category, unit, price, value, image, description);
  Json toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'unit': unit,
    'price': price,
    'stock': stock,
    'image': image,
    'description': description,
  };
  factory Product.read(Json row) => Product(
    row['id'],
    row['name'],
    row['category'],
    row['unit'],
    row['price'],
    row['stock'],
    row['image'],
    row['description'],
  );
}

const samples = [
  Product(
    '1',
    'Tomato',
    'Vegetables',
    '1 kg',
    40,
    35,
    'Tomato',
    'Juicy, ripe tomatoes for salads and everyday cooking.',
  ),
  Product('2', 'Red onion', 'Vegetables', '1 kg', 30, 28, 'Onion'),
  Product('3', 'Fresh milk', 'Dairy', '1 L', 54, 14, 'Milk'),
  Product('4', 'Carrot', 'Vegetables', '1 kg', 60, 25, 'Carrot'),
  Product('5', 'Apple & orange', 'Fruits', '1 kg', 145, 18, 'Fruits'),
  Product('6', 'Croissant', 'Bakery', '2 pcs', 80, 9, 'Bakery'),
  Product('7', 'Mixed lentils', 'Staples', '500 g', 90, 16, 'Staples'),
  Product('8', 'Orange juice', 'Drinks', '1 L', 110, 8, 'Drinks'),
  Product('9', 'Potato chips', 'Snacks', '150 g', 45, 30, 'Snacks'),
];

/// Local demo data. Accounts are identified by a contact and simulated OTP.
/// Keep checkout checks here so every screen uses the same pricing and stock.
class Store extends ChangeNotifier {
  Store([this.disk]) {
    final raw = disk?.getString('market.v1');
    if (raw != null) {
      final Json data = jsonDecode(raw);
      shop = data['shop'];
      owner = data['owner'];
      final pin = Pin.read(shop['pin']);
      if (pin?.district != null) zone = DeliveryZone(pin!, shop['radius']);
      accounts = data['accounts'];
      orders = List<Json>.from(data['orders']);
      tickets = List<Json>.from(data['tickets']);
      reviews = List<Json>.from(data['reviews'] ?? []);
      products = [for (final row in data['products']) Product.read(row)];
    }
  }
  final SharedPreferences? disk;
  String owner = '',
      user = '',
      coupon = '',
      slot = '',
      address = '',
      payment = 'Cash on delivery';
  Json shop = {}, accounts = {};
  List<Product> products = [];
  List<Json> orders = [], tickets = [], reviews = [];
  Map<String, int> cart = {};
  Set<String> favourites = {};
  bool get admin => user.isNotEmpty && user == owner;
  bool get customer => user.isNotEmpty && !admin;
  String get name => accounts[user]?['name'] ?? 'Guest';

  DeliveryZone? zone;
  Pin? destination;
  String get area => destination?.label ?? 'Choose location';
  String? problem(Pin? pin) {
    if (zone == null) return 'The shop needs a location pin';
    if (shop['open'] != true) return 'Shop closed';
    return zone!.issue(pin);
  }

  bool get serves => problem(destination) == null;
  bool acceptsAddress(Json row) {
    final pin = Pin.read(row['pin']);
    return pin != null &&
        pin.point == destination?.point &&
        problem(pin) == null;
  }

  List<Json> get myOrders =>
      orders.where((o) => admin || o['user'] == user).toList();
  List<Json> get addresses =>
      List<Json>.from(accounts[user]?['addresses'] ?? []);
  int get points => myOrders
      .where((o) => o['stage'] == 3)
      .fold<int>(0, (sum, o) => sum + (o['total'] as int) ~/ 10);
  void save() {
    if (user.isNotEmpty) {
      accounts[user]['cart'] = cart;
      if (customer) accounts[user]['destination'] = destination?.toJson();
      accounts[user]['favourites'] = favourites.toList();
    }
    disk?.setString(
      'market.v1',
      jsonEncode({
        'shop': shop,
        'owner': owner,

        'accounts': accounts,
        'products': products,
        'orders': orders,
        'tickets': tickets,
        'reviews': reviews,
      }),
    );
    notifyListeners();
  }

  void signIn(String contact, {String? registerName, bool asOwner = false}) {
    final id = keyOf(contact);
    if (registerName != null) {
      if (accounts.containsKey(id) || asOwner && owner.isNotEmpty)
        throw StateError('Account already exists');
      accounts[id] = <String, dynamic>{'name': registerName, 'addresses': []};
      if (asOwner) owner = id;
    }
    if (!accounts.containsKey(id)) throw StateError('Register first');
    final guestBag = user.isEmpty ? cart : <String, int>{};
    final guestLikes = user.isEmpty ? favourites : <String>{};
    destination = id == owner
        ? null
        : (user.isEmpty ? destination : null) ??
              Pin.read(accounts[id]['destination']);
    user = id;
    cart = Map<String, int>.from(accounts[id]['cart'] ?? {});
    favourites = Set<String>.from(accounts[id]['favourites'] ?? []);
    if (customer) {
      favourites.addAll(guestLikes);
      for (final p in products.where((p) => guestBag.containsKey(p.id))) {
        final q = (quantity(p) + guestBag[p.id]!).clamp(0, p.stock);
        if (q > 0) cart[p.id] = q;
      }
    }
    save();
  }

  void signOut() {
    destination = null;
    user = '';
    cart = {};
    favourites = {};
    clearCheckout();
    save();
  }

  void clearCheckout() {
    address = '';
    slot = '';
    coupon = '';
    payment = 'Cash on delivery';
  }

  void setDestination(Pin? value) {
    destination = value;
    clearCheckout();
    save();
  }

  void configure(
    String title,
    String street,
    DeliveryZone delivery, {
    bool demo = false,
  }) {
    if (!admin) throw StateError('Owner only');
    shop = {
      'name': title,
      'street': street,
      'pin': delivery.store.toJson(),
      'radius': delivery.radius,
      'open': shop['open'] ?? true,
    };
    if (demo && products.isEmpty) products = [...samples];
    zone = delivery;
    save();
  }

  void publish(Product p) {
    if (!admin) throw StateError('Owner only');
    products.removeWhere((item) => item.id == p.id);
    products.insert(0, p);
    save();
  }

  int quantity(Product p) => cart[p.id] ?? 0;
  void change(Product p, int delta) {
    final q = quantity(p) + delta;
    if (q <= 0) {
      cart.remove(p.id);
    } else if (q <= p.stock || delta < 0) {
      cart[p.id] = q;
    }
    save();
  }

  List<Product> get bag => products.where((p) => quantity(p) > 0).toList();
  int get subtotal => bag.fold(0, (s, p) => s + quantity(p) * p.price);
  int get discount =>
      coupon == 'FRESH10' && subtotal >= 500 ? subtotal ~/ 10 : 0;
  int get delivery =>
      subtotal >= 500 || coupon == 'FREEDEL' && subtotal >= 200 ? 0 : 20;
  int get total => subtotal - discount + delivery;
  bool get ready =>
      customer &&
      serves &&
      bag.isNotEmpty &&
      bag.every((p) => quantity(p) <= p.stock) &&
      addresses.any((a) => a['id'] == address && acceptsAddress(a)) &&
      slot.isNotEmpty;
  Json? checkout() {
    if (!ready) return null;
    final order = <String, dynamic>{
      'id': 1048 + orders.length,
      'user': user,
      'name': name,
      'address': addresses.firstWhere((a) => a['id'] == address),
      'slot': slot,
      'payment': payment,
      'total': total,
      'discount': discount,
      'delivery': delivery,
      'stage': 0,
      'date': DateTime.now().toIso8601String(),
      'items': [
        for (final p in bag) {...p.toJson(), 'qty': quantity(p)},
      ],
    };
    products = [for (final p in products) p.withStock(p.stock - quantity(p))];
    orders.insert(0, order);
    cart = {};
    clearCheckout();
    save();
    return order;
  }

  void advance(Json order) {
    if (!admin || order['stage'] >= 3) return;
    order['stage']++;
    save();
  }

  Product product(String id) => products.firstWhere((p) => p.id == id);

  List<Json> reviewsFor(String id) =>
      reviews.where((r) => r['product'] == id).toList();

  bool canReview(String id) =>
      customer &&
      myOrders.any(
        (o) =>
            o['stage'] == 3 &&
            (o['items'] as List).any((row) => row['id'] == id),
      );

  Json? ownReview(String id) =>
      reviewsFor(id).where((r) => r['author'] == user).firstOrNull;

  void rate(String id, int stars, String comment) {
    if (!canReview(id)) throw StateError('Delivered purchase required');
    if (stars < 1 || stars > 5 || comment.trim().isEmpty)
      throw ArgumentError('Check rating and comment');
    final previous = ownReview(id);
    reviews.remove(previous);
    reviews.insert(0, {
      'product': id,
      'author': user,
      'stars': stars,
      'comment': comment.trim(),
      'reply': previous?['reply'] ?? '',
    });
    save();
  }

  void reply(Json review, String message) {
    if (!admin || !reviews.contains(review))
      throw StateError('Shop owner required');
    review['reply'] = message.trim();
    save();
  }
}
