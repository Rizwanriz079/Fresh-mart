part of 'store.dart';

extension Dispatch on Store {
  Json? taskFor(Json rider) => orders
      .where((o) => o['stage'] != 3 && o['rider']?['id'] == rider['id'])
      .firstOrNull;
  List<Json> get availableRiders =>
      riders.where((r) => r['active'] == true && taskFor(r) == null).toList();

  String? saveRider(String name, String phone, {Json? existing}) {
    if (!admin || existing != null && !riders.contains(existing))
      throw StateError('Owner only');
    name = name.trim();
    phone = phone.replaceAll(RegExp(r'[\s-]'), '');
    if (name.isEmpty || !RegExp(r'^\d{10}$').hasMatch(phone))
      return 'Enter a name and 10-digit mobile number.';
    if (riders.any((r) => r != existing && r['phone'] == phone))
      return 'This number is already registered.';
    final rider = existing ?? <String, dynamic>{'id': newId(), 'active': true};
    rider.addAll({'name': name, 'phone': phone});
    if (existing == null) riders.add(rider);
    // Keep delivered receipts unchanged when the team changes.
    final active = taskFor(rider);
    if (active != null) active['rider'] = Json.from(rider);
    save();
    return null;
  }

  void setDuty(Json rider, bool active) {
    if (!admin || !riders.contains(rider)) throw StateError('Owner only');
    rider['active'] = active;
    save();
  }

  bool assign(Json order, Json rider) {
    if (!admin ||
        !orders.contains(order) ||
        order['stage'] == 3 ||
        !availableRiders.contains(rider))
      return false;
    order['rider'] = Json.from(rider);
    save();
    return true;
  }

  bool get timingValid => instant
      ? availableRiders.isNotEmpty
      : scheduledAt?.isAfter(DateTime.now()) == true;
  void chooseInstant() {
    instant = true;
    scheduledAt = null;
    slot = 'Instant delivery • As soon as possible';
    save();
  }

  void schedule(DateTime start) {
    if (!start.isAfter(DateTime.now()))
      throw ArgumentError('Choose a future slot');
    instant = false;
    scheduledAt = start;
    slot =
        'Scheduled • ${start.day}/${start.month}/${start.year} • ${start.hour}:00 – ${start.hour + 2}:00';
    save();
  }
}
