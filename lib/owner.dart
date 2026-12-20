part of 'main.dart';

class ShopForm extends StatefulWidget {
  const ShopForm({super.key});
  @override
  State<ShopForm> createState() => _ShopFormState();
}

class _ShopFormState extends State<ShopForm> {
  late String name = context.store.shop['name'] ?? '',
      street = context.store.shop['street'] ?? '';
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
        field(
          'Shop address',
          (v) => street = v,
          initial: street,
          icon: Icons.place_outlined,
        ),

        DropdownButtonFormField<String>(
          initialValue: district,
          decoration: const InputDecoration(labelText: 'Kerala district'),
          items: [
            for (final name in Districts.names)
              DropdownMenuItem(value: name, child: Text(name)),
          ],
          onChanged: (v) => setState(() {
            district = v!;
            if (pin?.district != district) pin = null;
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
            if (mounted && result != null) setState(() => pin = result);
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
    final pending = s.orders.where((o) => o['stage'] < 3).length;
    final sales = s.orders
        .where((o) => o['stage'] == 3)
        .fold<int>(0, (n, o) => n + (o['total'] as int));
    return page(
      'Super admin',
      [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(colors: [Color(0xff004d2a), green]),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.storefront, color: Colors.white, size: 32),
                  space,
                  Expanded(
                    child: Text(
                      s.shop['name'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 21,
                      ),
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
              Text(
                "${s.shop['open'] ? 'Open' : 'Closed'}  •  ${s.zone == null ? 'Set shop pin' : '${s.zone!.store.district} • ${s.zone!.radius} km'}",
                style: const TextStyle(color: Colors.white),
              ),
              gap,
              const Divider(color: Colors.white30),
              gap,
              Wrap(
                spacing: 28,
                runSpacing: 12,
                children: [
                  for (final stat in [
                    '₹$sales\nDelivered',
                    '$pending\nActive',
                    '${s.products.length}\nProducts',
                  ])
                    Text(
                      stat,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        height: 1.6,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        gap,
        action(
          'Add a product',
          () => context.open(const ProductForm()),
          icon: Icons.add,
        ),
        link(
          'Orders',
          Icons.inventory_2_outlined,
          () => context.open(const Orders()),
          'Pack and update deliveries',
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
          'Shop settings',
          Icons.tune,
          () => context.open(const ShopForm()),
          s.shop['street'],
        ),
        link('Shop as guest', Icons.shopping_bag_outlined, () {
          s.signOut();
          context.root(const Location());
        }, 'Signs out of super admin'),
        section('Inventory'),
        if (s.products.isEmpty)
          empty(
            'Add your first product to open the shelves.',
            Icons.local_grocery_store_outlined,
          ),
        for (final p in s.products)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: photo(p.image, width: 60, height: 50),
            title: title(p.name, 16),
            subtitle: hint('₹${p.price} / ${p.unit}  •  ${p.stock} left'),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => context.open(ProductForm(item: p)),
          ),
      ],
      actions: [
        IconButton(onPressed: context.logout, icon: const Icon(Icons.logout)),
      ],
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
