part of 'main.dart';

Widget money(String label, int value, {bool bold = false}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 5),
  child: Row(
    children: [
      Expanded(child: bold ? title(label, 17) : Text(label)),
      title('₹$value', bold ? 18 : 15),
    ],
  ),
);

class RedeemPoints extends StatelessWidget {
  const RedeemPoints({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (s.subtotal < s.offerMinimum)
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title('Add ₹${s.offerMinimum - s.subtotal} more', 16),
              hint(s.offerLabel),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: s.subtotal / s.offerMinimum),
            ],
          ),
          color: mint,
        ),
      );
    if (!s.pointsOnly) return const SizedBox.shrink();
    if (!s.customer) return hint('Log in to redeem reward points.');
    final saving = s.redeemable;
    final balance = s.points;
    final needed = Store.unlockPoints - balance;
    return Card(
      elevation: 0,
      color: mint,
      margin: const EdgeInsets.only(bottom: 12),
      child: SwitchListTile(
        title: Text(
          saving > 0
              ? 'Use ${saving * Store.pointsPerRupee} points • Save ₹$saving'
              : '$balance reward points',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          needed > 0
              ? 'Earn $needed more points to unlock rewards.'
              : '$balance points available. Save up to ${s.offerRate}% on items.',
        ),
        value: s.rewardDiscount > 0,
        onChanged: saving > 0 ? s.useRewards : null,
      ),
    );
  }
}

Widget bill(Store s) => panel(
  Column(
    children: [
      money('Items', s.subtotal),
      money('Delivery', s.delivery),
      if (s.discount > 0) money('${s.offerRate}% order discount', -s.discount),
      if (s.rewardDiscount > 0) money('Reward savings', -s.rewardDiscount),
      const Divider(),
      money('Total', s.total, bold: true),
      if (s.customer) hint('Earn ${s.newPoints} points after delivery'),
    ],
  ),
  color: mint,
);

class Cart extends StatelessWidget {
  final Widget? nav;
  const Cart({super.key, this.nav});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return page(
      'My cart',
      s.bag.isEmpty
          ? [
              empty('Your basket is empty.', Icons.shopping_cart_outlined),
              action('Shop groceries', () => context.root(const Market())),
            ]
          : [
              for (final p in s.bag) ...[
                Row(
                  children: [
                    photo(p.image, width: 65, height: 65),
                    space,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          title(p.name, 15),
                          hint(p.unit),
                          title('₹${p.price * s.quantity(p)}', 16),
                        ],
                      ),
                    ),
                    SizedBox(width: 116, child: counter(context, p)),
                  ],
                ),
                if (s.quantity(p) > p.stock)
                  hint('Only ${p.stock} left. Reduce this quantity.'),
                const Divider(height: 26),
              ],
              link(
                s.coupon.isEmpty ? 'Apply coupon' : s.coupon,
                Icons.local_offer_outlined,
                () => context.open(const Coupons()),
              ),
              const RedeemPoints(),
              bill(s),
              gap,
              if (!s.serves)
                link(
                  'Change location',
                  Icons.location_on_outlined,
                  () => context.open(const Location()),
                  'Delivery is unavailable here.',
                ),
              action(
                s.customer ? 'Proceed to checkout' : 'Log in to checkout',
                !s.serves || s.bag.any((p) => s.quantity(p) > p.stock)
                    ? null
                    : () => context.open(
                        s.customer
                            ? const Addresses(checkout: true)
                            : const Access(checkout: true),
                      ),
              ),
            ],
      nav: nav,
    );
  }
}

class Coupons extends StatelessWidget {
  const Coupons({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    String code = '';
    void apply(String value) {
      if (!offers.containsKey(value) || s.subtotal < 200)
        return context.note('Invalid code or minimum spend not reached.');
      if (value == 'FREEDEL' && s.subtotal >= 500)
        return context.note('Delivery is already free.');
      s.coupon = value;
      s.save();
      context.back();
    }

    return page('Coupons', [
      hint(s.offerLabel),
      gap,
      field('Enter code', (v) => code = v.trim().toUpperCase()),
      action('Apply', () => apply(code)),
      gap,
      for (final e in offers.entries)
        link(e.key, Icons.sell_outlined, () => apply(e.key), e.value),
      if (s.coupon.isNotEmpty)
        TextButton(
          onPressed: () {
            s.coupon = '';
            s.save();
            context.back();
          },
          child: const Text('Remove coupon'),
        ),
    ]);
  }
}

String addressLabel(Json a) {
  final street = a['street'] as String;
  final area = a['area'] as String;
  final address = street.toLowerCase().contains(area.toLowerCase())
      ? street
      : '$street, $area';
  return "$address\n${a['name']} • ${a['phone']}";
}

class Addresses extends StatelessWidget {
  final bool checkout;
  const Addresses({super.key, this.checkout = false});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return page(
      'Saved addresses',
      [
        hint('Delivering in ${s.area}'),
        gap,
        if (s.addresses.isEmpty)
          empty('Add your first delivery address.', Icons.home_outlined),
        for (final a in s.addresses) ...[
          panel(
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: title(a['type'], 17),
              subtitle: hint(addressLabel(a)),
              trailing: IconButton(
                onPressed: () => context.open(AddressForm(item: a)),
                icon: const Icon(Icons.edit_outlined),
              ),
              onTap: () {
                final saved = Pin.read(a['pin']);
                final reason = s.problem(saved);
                if (reason != null)
                  return context.note(
                    '$reason. Edit the address to check its pin.',
                  );
                s.setDestination(saved);
                s.address = a['id'];
                s.save();
                if (checkout) context.open(const Slots());
              },
            ),
            color: s.address == a['id'] ? mint : Colors.white,
          ),
          gap,
        ],
        action(
          'Add address',
          () => context.open(const AddressForm()),
          outline: true,
          icon: Icons.add,
        ),
      ],
      bottom: checkout
          ? action(
              'Choose delivery time',
              s.address.isEmpty ? null : () => context.open(const Slots()),
            )
          : null,
    );
  }
}

class AddressForm extends StatefulWidget {
  final Json? item;
  const AddressForm({super.key, this.item});
  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  late final a = widget.item;
  late final addressController = TextEditingController(
    text: a?['street'] ?? place?.addressText ?? '',
  );
  String get street => addressController.text;
  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
  }

  late Pin? place = a == null ? context.store.destination : Pin.read(a?['pin']);
  late String name = a?['name'] ?? context.store.name,
      phone =
          a?['phone'] ??
          (context.store.user.contains('@') ? '' : context.store.user),
      type = a?['type'] ?? 'Home';
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return page(
      'Delivery address',
      [
        choices(
          ['Home', 'Office', 'Other'],
          type,
          (v) => setState(() => type = v),
        ),
        gap,
        field('Full name', (v) => name = v, initial: name),
        field(
          'Mobile number',
          (v) => phone = v,
          initial: phone,
          type: TextInputType.phone,
        ),
        PinAddressField(addressController, place),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title(s.problem(place) ?? 'Delivery available', 16),
              if (place != null)
                hint(
                  '${place!.label} • ${place!.district} • ${place!.point.latitude.toStringAsFixed(5)}, ${place!.point.longitude.toStringAsFixed(5)}',
                ),
              TextButton.icon(
                onPressed: () async {
                  final picked = await Navigator.push<Pin>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          Location(initial: place, addressPicker: true),
                    ),
                  );
                  if (mounted && picked != null)
                    setState(() {
                      if (street.trim().isEmpty || street == place?.addressText)
                        addressController.text = picked.addressText;
                      place = picked;
                    });
                },
                icon: const Icon(Icons.pin_drop_outlined),
                label: const Text('Check or move delivery pin'),
              ),
            ],
          ),
          color: mint,
        ),
      ],
      bottom: action('Save address', () {
        if (name.trim().isEmpty ||
            !RegExp(r'^\d{10}$').hasMatch(phone) ||
            street.trim().isEmpty)
          return context.note('Enter your name, address and 10-digit mobile.');
        final reason = s.problem(place);
        if (reason != null) return context.note(reason);
        s.setDestination(place);
        final id = a?['id'] ?? newId();
        s.accounts[s.user]['addresses'] = [
          {
            'id': id,
            'name': name,
            'phone': phone,
            'street': street,
            'area': s.area,
            'pin': place!.toJson(),
            'type': type,
          },
          ...s.addresses.where((row) => row['id'] != id),
        ];
        s.address = id;
        s.save();
        context.back();
      }),
    );
  }
}

class Slots extends StatefulWidget {
  const Slots({super.key});
  @override
  State<Slots> createState() => _SlotsState();
}

class _SlotsState extends State<Slots> {
  bool scheduling = false;
  final now = DateTime.now();
  late int day = now.hour >= 18 ? 1 : 0;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final days = [
      for (int i = 0; i < 5; i++) DateTime(now.year, now.month, now.day + i),
    ];
    String date(DateTime d) => '${d.day}/${d.month}/${d.year}';
    return page('Delivery time', [
      title('How soon do you need it?'),
      gap,
      panel(
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bolt, color: green, size: 32),
          title: title('Instant delivery', 17),
          subtitle: hint(
            s.availableRiders.isEmpty
                ? 'No rider available right now. Choose a scheduled slot.'
                : 'As soon as possible • A rider is available',
          ),
          enabled: s.availableRiders.isNotEmpty,
          trailing: const Icon(Icons.chevron_right),
          onTap: s.availableRiders.isEmpty
              ? null
              : () {
                  s.chooseInstant();
                  context.open(const Review());
                },
        ),
        color: s.availableRiders.isEmpty ? Colors.white : mint,
      ),
      gap,
      panel(
        link(
          'Scheduled delivery',
          Icons.calendar_today_outlined,
          () => setState(() => scheduling = true),
          'Pick a day and a two-hour window',
        ),
        color: scheduling ? mint : Colors.white,
      ),
      if (scheduling) ...[
        section('Choose a day'),
        choices(
          days.map(date),
          date(days[day]),
          (v) => setState(() => day = days.indexWhere((d) => date(d) == v)),
        ),
        gap,
        section('Available slots'),
        if (day == 0 && now.hour >= 18)
          hint('No more slots today. Please choose another day.'),
        for (final h in [8, 10, 14, 16, 18])
          if (day > 0 || h > now.hour)
            link('$h:00 – ${h + 2}:00', Icons.schedule, () {
              final start = DateTime(now.year, now.month, now.day + day, h);
              if (!start.isAfter(DateTime.now()))
                return context.note('This time has passed. Pick another slot.');
              s.schedule(start);
              context.open(const Review());
            }),
      ],
    ]);
  }
}

class Review extends StatelessWidget {
  const Review({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (!s.ready)
      return page('Checkout', [hint('Check your cart and address.')]);
    return page(
      'Checkout',
      [
        section('Deliver to'),
        panel(
          Text(
            addressLabel(s.addresses.firstWhere((a) => a['id'] == s.address)),
          ),
        ),
        link(
          s.slot,
          s.instant ? Icons.bolt : Icons.schedule,
          context.back,
          s.instant
              ? 'Rider assigned when you place the order.'
              : 'The shop will assign a rider before dispatch.',
        ),
        section('Order summary'),
        for (final p in s.bag)
          money('${s.quantity(p)} × ${p.name}', s.quantity(p) * p.price),
        gap,
        const RedeemPoints(),
        bill(s),
      ],
      bottom: action(
        'Continue to payment',
        () => context.open(const Payment()),
      ),
    );
  }
}

class Payment extends StatelessWidget {
  const Payment({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return page(
      'Payment',
      [
        hint(s.slot),
        gap,
        hint('Demo checkout. No money will be collected.'),
        gap,
        for (final method in [
          'Cash on delivery',
          'UPI • Demo',
          'Credit / debit card • Demo',
        ])
          ListTile(
            leading: Icon(
              method == s.payment ? Icons.check_circle : Icons.circle_outlined,
              color: green,
            ),
            title: Text(method),
            onTap: () {
              s.payment = method;
              s.save();
            },
          ),
        gap,
        bill(s),
      ],
      bottom: action(
        'Place order  •  ₹${s.total}',
        s.ready
            ? () {
                final order = s.checkout();
                if (order != null) {
                  context.root(Confirmed(order));
                } else {
                  context.note('Check your delivery time and cart again.');
                  context.back();
                }
              }
            : null,
      ),
    );
  }
}
