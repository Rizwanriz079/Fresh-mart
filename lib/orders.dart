part of 'main.dart';

class Confirmed extends StatelessWidget {
  final Json order;
  const Confirmed(this.order, {super.key});
  @override
  Widget build(BuildContext context) => page('', [
    const SizedBox(height: 40),
    TweenAnimationBuilder<double>(
      tween: Tween(begin: .2, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutBack,
      builder: (_, value, child) => Transform.scale(scale: value, child: child),
      child: const Icon(Icons.check_circle, color: green, size: 110),
    ),
    gap,
    Center(child: title('Order confirmed!', 26)),
    gap,
    panel(
      Column(
        children: [
          title("Order #${order['id']}"),
          gap,
          Text(order['slot']),
          gap,
          if (order['discount'] > 0)
            money('Order discount', -order['discount']),
          money('Total', order['total']),
          if (Store.spent(order) > 0)
            hint(
              "${Store.spent(order)} points used • ₹${order['rewardDiscount']} saved",
            ),
          hint('Earn ${Store.earned(order)} points after delivery'),
        ],
      ),
      color: mint,
    ),
    gap,
    RiderCard(order),
    gap,
    action('Track order', () => context.open(Tracking(order))),
    gap,
    action(
      'Continue shopping',
      () => context.root(const Market()),
      outline: true,
    ),
  ]);
}

class Orders extends StatelessWidget {
  final Widget? nav;
  const Orders({super.key, this.nav});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return page(s.admin ? 'Shop orders' : 'My orders', [
      if (s.user.isEmpty) ...[
        empty('Log in to see your orders.', Icons.inventory_2_outlined),
        action('Log in', () => context.open(const Access())),
      ] else if (s.myOrders.isEmpty)
        empty('Your orders will appear here.', Icons.inventory_2_outlined)
      else
        for (final done in [false, true])
          if (s.myOrders.any((o) => (o['stage'] == 3) == done)) ...[
            section(done ? 'Delivered' : 'Active orders'),
            for (final o in s.myOrders.where(
              (o) => (o['stage'] == 3) == done,
            )) ...[
              panel(
                link(
                  "Order #${o['id']}  •  ₹${o['total']}",
                  Icons.inventory_2_outlined,
                  () => context.open(OrderDetails(o)),
                  "${o['name']} • ${stages[o['stage']]}\n${o['slot']}",
                ),
                padding: 8,
                color: done ? Colors.white : mint,
              ),
              gap,
            ],
          ],
    ], nav: nav);
  }
}

class OrderDetails extends StatelessWidget {
  final Json order;
  const OrderDetails(this.order, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>(), o = order;
    final int stage = o['stage'];
    return page(
      "Order #${o['id']}",
      [
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title(stages[stage]),
              gap,
              Text(o['slot']),
              hint(addressLabel(o['address'])),
            ],
          ),
          color: mint,
        ),
        gap,
        RiderCard(o),
        gap,
        for (final item in o['items'])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: photo(item['image'], width: 54, height: 42),
            title: Text(item['name']),
            subtitle: hint("${item['qty']} × ${item['unit']}"),
            trailing: Text("₹${item['qty'] * item['price']}"),
          ),
        const Divider(),
        money('Delivery', o['delivery']),
        if (o['discount'] > 0) money('Order discount', -o['discount']),
        if (Store.spent(o) > 0)
          money('${Store.spent(o)} points used', -o['rewardDiscount']),
        money('Total', o['total'], bold: true),
        hint(
          "${Store.earned(o)} points ${o['stage'] == 3 ? 'earned' : 'pending delivery'}",
        ),
        hint(o['payment']),
        gap,
        if (!s.admin) ...[
          if (stage == 3)
            for (final row in o['items'])
              link(
                row['name'],
                Icons.star_border,
                () => context.open(Reviews(productId: row['id'])),
                s.ownReview(row['id']) == null
                    ? 'Rate this product'
                    : 'Edit my review',
              ),
          link('Track order', Icons.route, () => context.open(Tracking(o))),
          link('Get help', Icons.help_outline, () => context.open(Help(o))),
          gap,
          action('Buy again', () {
            int missed = 0;
            for (final row in o['items']) {
              final p = s.products.firstWhere((p) => p.id == row['id']);
              final qty = (row['qty'] as int).clamp(
                0,
                (p.stock - s.quantity(p)).clamp(0, p.stock),
              );
              if (qty < row['qty']) missed++;
              if (qty > 0) s.change(p, qty);
            }
            context.root(const Market(index: 3));
            if (missed > 0) context.note('Some items have limited stock.');
          }),
        ],
      ],
      bottom: s.admin && stage < 3
          ? stage == 1 && o['rider'] == null
                ? action(
                    'Assign rider to dispatch',
                    () => context.open(AssignRider(o)),
                  )
                : action('Mark as ${stages[stage + 1]}', () => s.advance(o))
          : null,
    );
  }
}

class Tracking extends StatelessWidget {
  final Json order;
  const Tracking(this.order, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final int stage = order['stage'];
    return page('Track order', [
      AreaPreview(stage: stage),
      gap,
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title("Order #${order['id']}"),
            gap,
            Row(
              children: [
                const Icon(Icons.storefront, color: green),
                Expanded(
                  child: LinearProgressIndicator(
                    value: stage / 3,
                    color: green,
                  ),
                ),
                const Icon(Icons.home, color: green),
              ],
            ),
            gap,
            Text("${s.shop['name']} → ${order['address']['area']}"),
            hint(order['slot']),
          ],
        ),
        color: mint,
      ),
      gap,
      RiderCard(order),
      gap,
      for (final (i, label) in stages.indexed)
        ListTile(
          leading: Icon(
            i <= stage ? Icons.check_circle : Icons.circle_outlined,
            color: i <= stage ? green : Colors.grey,
          ),
          title: title(label, 17),
          subtitle: i == stage ? hint('Current status') : null,
        ),
      gap,
      action(
        'Order details',
        () => context.open(OrderDetails(order)),
        outline: true,
      ),
      link('Need help?', Icons.help_outline, () => context.open(Help(order))),
    ]);
  }
}

class Profile extends StatelessWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return page('My account', [
      panel(
        ListTile(
          leading: const CircleAvatar(
            backgroundColor: green,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: title(s.name),
          subtitle: hint(s.user.isEmpty ? 'Guest shopping' : s.user),
        ),
        color: mint,
      ),
      gap,
      if (!s.customer)
        action('Log in or register', () => context.open(const Access())),
      link(
        'Favourites',
        Icons.favorite_border,
        () => context.open(const Catalogue(likes: true)),
      ),
      link(
        'Location',
        Icons.place_outlined,
        () => context.open(const Location()),
        s.area,
      ),
      if (s.customer) ...[
        link(
          'My orders',
          Icons.inventory_2_outlined,
          () => context.open(const Orders()),
        ),
        link(
          'Saved addresses',
          Icons.home_outlined,
          () => context.open(const Addresses()),
        ),
        link(
          'My reviews',
          Icons.star_outline,
          () => context.open(const Reviews()),
        ),
        link(
          'My rewards',
          Icons.stars_outlined,
          () => context.open(const Rewards()),
          '${s.points} points',
        ),
        link(
          'Help & refunds',
          Icons.help_outline,
          () => context.open(const Help()),
        ),
        link(
          'My support requests',
          Icons.support_agent,
          () => context.open(const Requests()),
        ),
      ],
      link(
        s.customer ? 'Log out' : 'Back to welcome',
        Icons.logout,
        context.logout,
      ),
    ]);
  }
}

class Rewards extends StatelessWidget {
  const Rewards({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    return page('My rewards', [
      panel(
        Column(
          children: [
            const Icon(Icons.stars_rounded, size: 54, color: green),
            title('${s.points} points', 28),
            hint('1 point per ₹10 spent on items after discounts.'),
            gap,
            if (s.pointsOnly) ...[
              LinearProgressIndicator(
                value: (s.points / Store.unlockPoints).clamp(0.0, 1.0),
              ),
              gap,
              title(
                s.points < Store.unlockPoints
                    ? '${Store.unlockPoints - s.points} more points to unlock'
                    : '₹${s.points ~/ Store.pointsPerRupee} in rewards',
                16,
              ),
            ],
            title(s.offerLabel, 16),
            if (s.pendingPoints > 0)
              hint('${s.pendingPoints} points pending delivery'),
            gap,
            hint(
              s.pointsOnly
                  ? 'Unlock at 100 points. Every 10 points saves ₹1. Delivery fees do not count towards the minimum.'
                  : 'This shop currently applies discounts automatically. Your points stay in your account until redemption is enabled.',
            ),
          ],
        ),
        color: mint,
      ),
      section('Points history'),
      if (s.myOrders.isEmpty) hint('Your first order will appear here.'),
      for (final o in s.myOrders) ...[
        if (Store.spent(o) > 0)
          ListTile(
            leading: const Icon(Icons.redeem, color: green),
            title: Text("Order #${o['id']} • ₹${o['rewardDiscount']} saved"),
            trailing: Text('−${Store.spent(o)} pts'),
          ),
        ListTile(
          leading: Icon(
            o['stage'] == 3 ? Icons.stars_rounded : Icons.schedule,
            color: green,
          ),
          title: Text("Order #${o['id']}"),
          subtitle: Text(o['stage'] == 3 ? 'Earned' : 'Pending delivery'),
          trailing: Text("+${Store.earned(o)} pts"),
        ),
      ],
      link(
        'Browse coupons',
        Icons.sell_outlined,
        () => context.open(const Coupons()),
      ),
    ]);
  }
}
