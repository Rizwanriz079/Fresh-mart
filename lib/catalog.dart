part of 'main.dart';

class Market extends StatefulWidget {
  final int index;
  const Market({super.key, this.index = 0});
  @override
  State<Market> createState() => _MarketState();
}

class _MarketState extends State<Market> {
  late int index = widget.index;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final nav = NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home, color: green),
          label: 'Home',
        ),
        const NavigationDestination(
          icon: Icon(Icons.grid_view_rounded),
          label: 'Categories',
        ),
        const NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          label: 'Orders',
        ),
        NavigationDestination(
          icon: Badge(
            isLabelVisible: s.cart.isNotEmpty,
            label: Text('${s.cart.length}'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
          label: 'Cart',
        ),
      ],
    );
    if (index == 1)
      return page('Categories', [
        categoryGrid(context, large: true),
        gap,
        action('Browse all products', () => context.open(const Catalogue())),
      ], nav: nav);
    if (index == 2) return Orders(nav: nav);
    if (index == 3) return Cart(nav: nav);
    final active = s.myOrders.where((o) => o['stage'] < 3).firstOrNull;
    final previous = {
      for (final o in s.myOrders)
        for (final item in o['items']) item['id'],
    };
    final again = s.products.where((p) => previous.contains(p.id)).toList();
    return Scaffold(
      bottomNavigationBar: nav,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: photo('brand', height: 39),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Favourites',
                      onPressed: () =>
                          context.open(const Catalogue(likes: true)),
                      icon: const Icon(Icons.favorite_border),
                    ),
                    IconButton(
                      tooltip: 'Account',
                      onPressed: () => context.open(const Profile()),
                      icon: const Icon(Icons.person_outline),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => context.open(const Location()),
                        child: Row(
                          children: [
                            const Icon(Icons.place, color: green, size: 20),
                            Expanded(
                              child: Text(
                                ' ${s.area} ⌄',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => setState(() => index = 3),
                      icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                      label: Text('Cart  ₹${s.subtotal}'),
                    ),
                  ],
                ),
                if (!s.serves)
                  panel(
                    Text("${s.problem(s.destination)} • Browse only"),
                    color: const Color(0xfffff2cb),
                  ),
                if (active != null)
                  panel(
                    link(
                      'Order #${active['id']}',
                      Icons.delivery_dining,
                      () => context.open(Tracking(active)),
                      stages[active['stage']],
                    ),
                    color: mint,
                    padding: 4,
                  ),
                gap,
                InkWell(
                  onTap: () => context.open(const Catalogue()),
                  child: panel(
                    Row(
                      children: [
                        const Icon(Icons.search),
                        space,
                        Expanded(
                          child: hint('Search groceries, fruits, vegetables…'),
                        ),
                      ],
                    ),
                    padding: 12,
                  ),
                ),
                gap,
                const OfferBanner(),
                section(
                  'Shop by category',
                  tap: () => setState(() => index = 1),
                ),
                categoryGrid(context),
                if (again.isNotEmpty) ...[
                  section('Buy again'),
                  productGrid(context, again.take(4)),
                ],
                section(
                  'Fresh picks',
                  tap: () => context.open(const Catalogue()),
                ),
                productGrid(context, s.products.take(10)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OfferBanner extends StatelessWidget {
  const OfferBanner({super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: radius,
    child: Container(
      color: const Color(0xffeffbdf),
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: .59,
                heightFactor: 1,
                child: ClipRect(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: photo('hero', height: 220),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xffeffbdf),
                    const Color(0xffeffbdf),
                    const Color(0xffeffbdf).withValues(alpha: 0),
                  ],
                  stops: const [0, .43, .61],
                ),
              ),
            ),
          ),
          FractionallySizedBox(
            widthFactor: .6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 18, 4, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fresh picks,\ndelivered.',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 25,
                      letterSpacing: -1.1,
                      height: 1.04,
                      color: Color(0xff00451a),
                    ),
                  ),
                  gap,
                  const Text(
                    '10% off from ₹500\nUse FRESH10',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  FilledButton(
                    onPressed: () => context.open(const Catalogue()),
                    child: const Text('Shop now  →'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

const tints = [
  0xffe9fbdc,
  0xffffe1df,
  0xffd9efff,
  0xffffefcb,
  0xfffff1d9,
  0xffd8f1ff,
  0xffffe4e4,
  0xffe2f6ec,
];
Widget categoryGrid(BuildContext context, {bool large = false}) =>
    LayoutBuilder(
      builder: (context, b) {
        final cols = large
            ? 2
            : b.maxWidth < 310
            ? 3
            : 4;
        return Wrap(
          spacing: 8,
          runSpacing: 9,
          children: [
            for (final (i, c) in categories.indexed)
              InkWell(
                onTap: () => context.open(Catalogue(category: c)),
                child: Container(
                  width: (b.maxWidth - 8 * (cols - 1)) / cols,
                  decoration: BoxDecoration(
                    color: Color(tints[i]),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 3,
                  ),
                  child: Column(
                    children: [
                      photo(c, height: large ? 92 : 49),
                      const SizedBox(height: 5),
                      FittedBox(child: title(c, large ? 16 : 12)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
Widget heart(BuildContext context, Product p) {
  final s = context.watch<Store>();
  final liked = s.favourites.contains(p.id);
  return IconButton(
    tooltip: 'Favourite',
    icon: Icon(
      liked ? Icons.favorite : Icons.favorite_border,
      color: liked ? Colors.red : ink,
      size: 21,
    ),
    onPressed: () {
      if (!s.favourites.add(p.id)) s.favourites.remove(p.id);
      s.save();
    },
  );
}

Widget counter(BuildContext context, Product p) {
  final s = context.watch<Store>(), q = s.quantity(p);
  if (q == 0)
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: green),
        padding: EdgeInsets.zero,
      ),
      onPressed: p.stock == 0 ? null : () => s.change(p, 1),
      icon: const Icon(Icons.add, size: 18),
      label: Text(p.stock == 0 ? 'Sold out' : 'Add'),
    );
  return Container(
    decoration: BoxDecoration(color: green, borderRadius: radius),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          constraints: const BoxConstraints(minWidth: 36),
          onPressed: () => s.change(p, -1),
          icon: const Icon(Icons.remove, color: Colors.white, size: 18),
        ),
        Flexible(
          child: Text(
            '$q',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          constraints: const BoxConstraints(minWidth: 36),
          onPressed: q >= p.stock ? null : () => s.change(p, 1),
          icon: Icon(
            Icons.add,
            color: q >= p.stock ? Colors.white38 : Colors.white,
            size: 18,
          ),
        ),
      ],
    ),
  );
}

Widget productGrid(BuildContext context, Iterable<Product> items) =>
    items.isEmpty
    ? empty('No products here yet.', Icons.shopping_basket_outlined)
    : LayoutBuilder(
        builder: (context, b) {
          final count = b.maxWidth > 600
              ? 3
              : b.maxWidth < 270
              ? 1
              : 2;
          return Wrap(
            spacing: 10,
            runSpacing: 12,
            children: [
              for (final p in items)
                SizedBox(
                  width: (b.maxWidth - 10 * (count - 1)) / count,
                  child: panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Stack(
                          children: [
                            InkWell(
                              onTap: () => context.open(Detail(p)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  gap,
                                  photo(p.image, height: 95),
                                  const SizedBox(height: 6),
                                  Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  hint('₹${p.price} / ${p.unit}'),
                                ],
                              ),
                            ),
                            Positioned(
                              right: -6,
                              top: -7,
                              child: heart(context, p),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        counter(context, p),
                      ],
                    ),
                    padding: 10,
                  ),
                ),
            ],
          );
        },
      );

class Catalogue extends StatefulWidget {
  final String category;
  final bool likes;
  const Catalogue({super.key, this.category = 'All', this.likes = false});
  @override
  State<Catalogue> createState() => _CatalogueState();
}

class _CatalogueState extends State<Catalogue> {
  late String filter = widget.category;
  String query = '', sort = 'Newest';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final items = s.products
        .where(
          (p) =>
              (!widget.likes || s.favourites.contains(p.id)) &&
              (filter == 'All' || p.category == filter) &&
              keyOf('${p.name} ${p.category}').contains(query),
        )
        .toList();
    if (sort != 'Newest')
      items.sort(
        (a, b) => sort == 'Price ↑'
            ? a.price.compareTo(b.price)
            : b.price.compareTo(a.price),
      );
    return page(
      widget.likes ? 'Favourites' : 'Shop groceries',
      [
        field(
          'Search products',
          (v) => setState(() => query = keyOf(v)),
          icon: Icons.search,
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: choices(
            ['All', ...categories],
            filter,
            (v) => setState(() => filter = v),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            title(
              items.length == 1 ? '1 result' : '${items.length} results',
              16,
            ),
            DropdownButton(
              value: sort,
              items: [
                for (final v in ['Newest', 'Price ↑', 'Price ↓'])
                  DropdownMenuItem(value: v, child: Text(v)),
              ],
              onChanged: (v) => setState(() => sort = v!),
            ),
          ],
        ),
        gap,
        productGrid(context, items),
      ],
      actions: [
        IconButton(
          onPressed: () => context.open(const Cart()),
          icon: const Icon(Icons.shopping_cart_outlined),
        ),
      ],
    );
  }
}

class Detail extends StatelessWidget {
  final Product initial;
  const Detail(this.initial, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final item = s.product(initial.id);
    return page(
      item.category,
      [
        photo(item.image, height: 250),
        gap,
        title(item.name, 27),
        hint(
          item.description.isEmpty
              ? '${item.category} from ${s.shop['name']}'
              : item.description,
        ),
        gap,
        title('₹${item.price}  /  ${item.unit}'),
        gap,
        panel(Text('${item.stock} packs available • ${s.area}'), color: mint),
        gap,
        section('Quantity'),
        counter(context, item),
        gap,
        link(
          'Customer reviews',
          Icons.star_border,
          () => context.open(Reviews(productId: item.id)),
          reviewSummary(s, item.id),
        ),
        section('You may also like'),
        productGrid(
          context,
          s.products
              .where((p) => p.id != item.id && p.category == item.category)
              .take(2),
        ),
      ],
      actions: [heart(context, item)],
      bottom: action(
        'View cart  •  ₹${s.subtotal}',
        () => context.open(const Cart()),
        icon: Icons.shopping_cart_outlined,
      ),
    );
  }
}
