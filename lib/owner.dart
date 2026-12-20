part of 'main.dart';

class ShopForm extends StatefulWidget {
  const ShopForm({super.key});
  @override
  State<ShopForm> createState() => _ShopFormState();
}

class _ShopFormState extends State<ShopForm> {
  late String name = context.store.shop['name'] ?? '';
  late final addressController = TextEditingController(
    text: context.store.shop['street'] ?? pin?.addressText ?? '',
  );
  String get street => addressController.text;
  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
  }

  late Pin? pin = context.store.zone?.store;
  late String district = pin?.district ?? 'Malappuram';
  late int radius = context.store.zone?.radius ?? 5;
  bool starter = false;
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final creating = s.shop.isEmpty;
    return page(
      creating ? 'Create your shop' : 'Shop settings',
      [
        panel(
          Column(
            children: [
              const Icon(Icons.storefront_rounded, color: green, size: 58),
              gap,
              title('Where do you deliver?'),
              gap,
              hint('Choose the district, then pin the shop entrance.'),
            ],
          ),
          color: mint,
        ),
        gap,
        field(
          'Shop name',
          (v) => name = v,
          initial: name,
          icon: Icons.store_outlined,
        ),
        PinAddressField(addressController, pin, shop: true),
        DropdownButtonFormField<String>(
          initialValue: district,
          decoration: const InputDecoration(labelText: 'Kerala district'),
          items: [
            for (final name in Districts.names)
              DropdownMenuItem(value: name, child: Text(name)),
          ],
          onChanged: (v) => setState(() {
            district = v!;
            if (pin?.district != district) {
              if (street == pin?.addressText) addressController.clear();
              pin = null;
            }
          }),
        ),
        gap,
        title('Delivery radius', 16),
        choices(
          ['5 km', '10 km'],
          '$radius km',
          (v) => setState(() => radius = int.parse(v.split(' ').first)),
        ),
        gap,
        if (pin != null) ...[hint('${pin!.label} • ${pin!.district}'), gap],
        action(
          pin == null ? 'Set shop pin' : 'Adjust shop pin',
          () async {
            final result = await Navigator.push<Pin>(
              context,
              MaterialPageRoute(
                builder: (_) => Location(
                  ownerDistrict: district,
                  initial: pin,
                  shopRadius: radius,
                ),
              ),
            );
            if (mounted && result != null)
              setState(() {
                if (street.trim().isEmpty || street == pin?.addressText)
                  addressController.text = result.addressText;
                pin = result;
              });
          },
          outline: true,
          icon: Icons.pin_drop_outlined,
        ),
        gap,
        if (creating)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include sample groceries'),
            subtitle: hint('Start with nine editable products'),
            value: starter,
            onChanged: (v) => setState(() => starter = v),
          ),
        if (creating)
          TextButton(
            onPressed: context.logout,
            child: const Text('Finish later'),
          ),
      ],
      bottom: action(creating ? 'Create shop' : 'Save changes', () {
        if (name.trim().isEmpty ||
            street.trim().isEmpty ||
            pin?.district != district)
          return context.note(
            'Enter shop details and confirm a pin in $district.',
          );
        s.configure(
          name.trim(),
          street.trim(),
          DeliveryZone(pin!, radius),
          demo: starter,
        );
        context.root(const Dashboard());
      }),
    );
  }
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (!s.admin) return page('Super admin', [hint('Owner access required')]);
    final active = s.orders.where((o) => o['stage'] < 3).toList();
    final sales = s.orders
        .where((o) => o['stage'] == 3)
        .fold<int>(0, (sum, o) => sum + (o['total'] as int));
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final management = panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title('Manage shop', 18),
          gap,
          action(
            'Add a product',
            () => context.open(const ProductForm()),
            icon: Icons.add,
          ),
          link(
            'Delivery team',
            Icons.delivery_dining,
            () => context.open(const DeliveryTeam()),
            '${s.availableRiders.length} available • ${s.riders.length} registered',
          ),
          link(
            'Add delivery rider',
            Icons.person_add_alt,
            () => context.open(const RiderForm()),
          ),
          link(
            'Orders',
            Icons.inventory_2_outlined,
            () => context.open(const Orders()),
            '${active.length} active • ${active.where((o) => o['rider'] == null).length} awaiting rider',
          ),
          link(
            'Product reviews',
            Icons.star_outline,
            () => context.open(const Reviews()),
          ),
          link(
            'Customer requests',
            Icons.support_agent,
            () => context.open(const Requests()),
          ),
          link(
            'Order discount',
            Icons.percent,
            () => context.open(const OrderOffer()),
            s.offerLabel,
          ),
          link(
            'Shop settings',
            Icons.tune,
            () => context.open(const ShopForm()),
            s.shop['street'],
          ),
          const Divider(),
          link('Shop as guest', Icons.shopping_bag_outlined, () {
            s.signOut();
            context.root(const Location());
          }, 'Signs out of super admin'),
        ],
      ),
    );
    final operations = [
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            section(
              'Active deliveries',
              more: 'All orders',
              tap: () => context.open(const Orders()),
            ),
            if (active.isEmpty) hint('New orders will appear here.'),
            for (final o in active.take(5))
              link(
                "#${o['id']} • ${o['name']}",
                o['mode'] == 'instant' ? Icons.bolt : Icons.schedule,
                () => context.open(OrderDetails(o)),
                "${o['slot']}\n${stages[o['stage']]} • ${o['rider']?['name'] ?? 'Assign rider'}",
              ),
          ],
        ),
      ),
      gap,
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            section('Inventory'),
            hint(
              '${s.products.length} products • ${s.products.where((p) => p.stock <= 5).length} with 5 or fewer left',
            ),
            gap,
            if (s.products.isEmpty)
              hint('Add your first product to open the shelves.'),
            for (final p in s.products)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: photo(p.image, width: 56, height: 48),
                title: title(p.name, 16),
                subtitle: hint('₹${p.price} / ${p.unit} • ${p.stock} left'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => context.open(ProductForm(item: p)),
              ),
          ],
        ),
      ),
    ];
    return Scaffold(
      backgroundColor: const Color(0xfff5f8f5),
      appBar: AppBar(
        title: const Text('Super admin'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: context.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1340),
            child: ListView(
              padding: EdgeInsets.all(wide ? 28 : 14),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: const LinearGradient(
                      colors: [Color(0xff003f30), green],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.storefront,
                        color: Colors.white,
                        size: 32,
                      ),
                      space,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.shop['name'],
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              "${s.shop['open'] ? 'Open' : 'Closed'} • ${s.zone?.store.district ?? 'Set shop pin'} • ${s.zone?.radius ?? 0} km",
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: s.shop['open'],
                        onChanged: (v) {
                          s.shop['open'] = v;
                          s.save();
                        },
                        activeThumbColor: Colors.white,
                      ),
                    ],
                  ),
                ),
                gap,
                LayoutBuilder(
                  builder: (_, size) {
                    final columns = wide ? 4 : 2;
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final stat in [
                          ('Delivered sales', '₹$sales'),
                          ('Active orders', '${active.length}'),
                          ('Auto discounts', '₹${s.automaticSavings}'),
                          ('Points redeemed', '₹${s.rewardsGiven}'),
                        ])
                          SizedBox(
                            width:
                                (size.maxWidth - 10 * (columns - 1)) / columns,
                            child: panel(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [hint(stat.$1), title(stat.$2, 21)],
                              ),
                              padding: 12,
                            ),
                          ),
                      ],
                    );
                  },
                ),
                gap,
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 320, child: management),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: operations,
                        ),
                      ),
                    ],
                  )
                else ...[
                  management,
                  gap,
                  ...operations,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProductForm extends StatefulWidget {
  final Product? item;
  const ProductForm({super.key, this.item});
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  late final p = widget.item;
  late String name = p?.name ?? '',
      category = p?.category ?? categories.first,
      unit = p?.unit ?? '1 kg',
      stock = p?.stock.toString() ?? '',
      price = p?.price.toString() ?? '',
      description = p?.description ?? '',
      image = p?.image ?? '';
  @override
  Widget build(BuildContext context) => page(
    p == null ? 'Add product' : 'Edit product',
    [
      photo(image.isEmpty ? category : image, height: 125),
      TextButton.icon(
        icon: const Icon(Icons.image_outlined),
        label: const Text('Choose product photo'),
        onPressed: () async {
          try {
            final path = await choosePhoto();
            if (mounted && path != null) setState(() => image = path);
          } catch (_) {
            if (context.mounted)
              context.note('Could not open photos. Check permissions.');
          }
        },
      ),
      gap,
      field('Product name', (v) => name = v, initial: name),
      DropdownButtonFormField<String>(
        initialValue: category,
        decoration: const InputDecoration(labelText: 'Category'),
        items: [
          for (final c in categories)
            DropdownMenuItem(value: c, child: Text(c)),
        ],
        onChanged: (v) => setState(() {
          category = v!;
          if (!image.startsWith('/')) image = '';
        }),
      ),
      gap,
      Row(
        children: [
          Expanded(
            child: field(
              'Price (₹)',
              (v) => price = v,
              initial: price,
              type: TextInputType.number,
            ),
          ),
          space,
          Expanded(child: field('Pack size', (v) => unit = v, initial: unit)),
        ],
      ),
      field(
        'Packs in stock',
        (v) => stock = v,
        initial: stock,
        type: TextInputType.number,
        help: 'Set to zero to mark as sold out',
      ),
      field(
        'Description',
        (v) => description = v,
        initial: description,
        lines: 3,
      ),
    ],
    bottom: action('Save product', () {
      final cost = int.tryParse(price), qty = int.tryParse(stock);
      if (name.trim().isEmpty ||
          unit.trim().isEmpty ||
          cost == null ||
          cost <= 0 ||
          qty == null ||
          qty < 0)
        return context.note('Check the name, pack size, price and stock.');
      context.store.publish(
        Product(
          p?.id ?? newId(),
          name.trim(),
          category,
          unit.trim(),
          cost,
          qty,
          image.isEmpty ? category : image,
          description.trim(),
        ),
      );
      context.back();
    }, icon: Icons.check),
  );
}

class OrderOffer extends StatefulWidget {
  const OrderOffer({super.key});
  @override
  State<OrderOffer> createState() => _OrderOfferState();
}

class _OrderOfferState extends State<OrderOffer> {
  late final initialMinimum = context.store.offerMinimum.toString();
  late final initialRate = context.store.offerRate.toString();
  late int minimum = int.parse(initialMinimum);
  late int rate = int.parse(initialRate);
  late bool points = context.store.pointsOnly;
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    if (!store.admin)
      return page('Order discount', [hint('Shop owner access required.')]);
    final valid =
        minimum >= 1 &&
        minimum <= 999999 &&
        rate >= 1 &&
        rate <= 100 &&
        minimum * rate >= 100;
    final saving = minimum * rate ~/ 100;
    return page(
      'Order discount',
      [
        title('When should customers save?'),
        gap,
        hint(
          'Use the value of items before delivery fees. The minimum itself qualifies.',
        ),
        gap,
        field(
          'Minimum order (₹)',
          (v) => setState(() => minimum = int.tryParse(v.trim()) ?? 0),
          initial: initialMinimum,
          type: TextInputType.number,
        ),
        field(
          'Discount (%)',
          (v) => setState(() => rate = int.tryParse(v.trim()) ?? 0),
          initial: initialRate,
          type: TextInputType.number,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Require reward points'),
          subtitle: Text(
            points
                ? 'Customers with 100+ points can redeem 10 points per ₹1, up to the discount limit.'
                : 'Apply automatically to every qualifying order. No points are spent.',
          ),
          value: points,
          onChanged: (v) => setState(() => points = v),
        ),
        gap,
        if (valid)
          panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title('Customer preview', 16),
                gap,
                hint('₹${minimum - 1} of items • No discount'),
                money('Items', minimum),
                money(points ? 'Maximum savings' : '$rate% off', -saving),
                const Divider(),
                money(
                  points ? 'With enough points' : 'After discount',
                  minimum - saving,
                  bold: true,
                ),
              ],
            ),
            color: mint,
          )
        else
          const Text(
            'Enter ₹1–999999 and 1–100% in whole numbers. The minimum order must save at least ₹1.',
            style: TextStyle(color: Colors.deepOrange),
          ),
        gap,
        hint(
          'Changes apply to new orders. Existing orders keep their original prices.',
        ),
      ],
      bottom: action(
        'Save discount',
        valid
            ? () {
                store.setOffer(
                  minimum: minimum,
                  rate: rate,
                  requirePoints: points,
                );
                context.back();
              }
            : null,
      ),
    );
  }
}
