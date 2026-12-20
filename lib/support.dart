part of 'main.dart';

class Help extends StatefulWidget {
  final Json? order;
  const Help([this.order, Key? key]) : super(key: key);
  @override
  State<Help> createState() => _HelpState();
}

class _HelpState extends State<Help> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final o = widget.order ?? s.myOrders.firstOrNull;
    return page('Help & refunds', [
      brand(),
      gap,
      Center(child: title('How can we help?', 24)),
      gap,
      field(
        'Search for help',
        (v) => setState(() => search = keyOf(v)),
        icon: Icons.search,
      ),
      if (o == null)
        empty('Place an order to get help with an item.', Icons.help_outline)
      else ...[
        panel(
          link(
            "Order #${o['id']}",
            Icons.inventory_2_outlined,
            () => context.open(const Orders()),
            "${stages[o['stage']]} • ₹${o['total']}",
          ),
          color: mint,
          padding: 6,
        ),
        section('Order help'),
        for (final issue in [
          'Missing item',
          'Damaged item',
          'Wrong item',
          'Payment issue',
          'Refund request',
          'Other',
        ])
          if (keyOf(issue).contains(search))
            link(
              issue,
              Icons.help_outline,
              () => context.open(Report(o, issue)),
            ),
      ],
      gap,
      action(
        'My support requests',
        () => context.open(const Requests()),
        outline: true,
      ),
    ]);
  }
}

class Report extends StatefulWidget {
  final Json order;
  final String issue;
  const Report(this.order, this.issue, {super.key});
  @override
  State<Report> createState() => _ReportState();
}

class _ReportState extends State<Report> {
  final selected = <String>{};
  String detail = '', image = '';
  @override
  Widget build(BuildContext context) => page(
    widget.issue,
    [
      title("Order #${widget.order['id']}"),
      section('Select affected products'),
      for (final p in widget.order['items'])
        CheckboxListTile(
          secondary: photo(p['image'], width: 48, height: 40),
          title: Text(p['name']),
          value: selected.contains(p['name']),
          onChanged: (v) => setState(() {
            if (!selected.add(p['name'])) selected.remove(p['name']);
          }),
        ),
      if (image.isNotEmpty) photo(image, height: 110),
      TextButton.icon(
        onPressed: () async {
          try {
            final path = await choosePhoto();
            if (mounted && path != null) setState(() => image = path);
          } catch (_) {
            if (context.mounted) context.note('Photo unavailable.');
          }
        },
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Attach a photo'),
      ),
      gap,
      field('Tell us what happened', (v) => detail = v, lines: 4),
    ],
    bottom: action('Submit request', () {
      if (detail.trim().isEmpty || selected.isEmpty)
        return context.note('Choose an item and describe the issue.');
      final s = context.store;
      final ticket = <String, dynamic>{
        'user': s.user,
        'order': widget.order['id'],
        'issue': widget.issue,
        'products': selected.join(', '),
        'image': image,
        'stage': 0,
        'messages': ['Customer • $detail'],
      };
      s.tickets.insert(0, ticket);
      s.save();
      context.root(const Market(index: 2));
      context.open(Thread(ticket));
    }),
  );
}

const progress = ['Received', 'Under review', 'Resolved'];

class Requests extends StatelessWidget {
  const Requests({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>(),
        rows = s.tickets.where((t) => s.admin || t['user'] == s.user);
    return page('Support requests', [
      if (rows.isEmpty) empty('No open requests.', Icons.support_agent),
      for (final t in rows)
        link(
          "${t['issue']} • #${t['order']}",
          Icons.forum_outlined,
          () => context.open(Thread(t)),
          progress[t['stage']],
        ),
    ]);
  }
}

class Thread extends StatefulWidget {
  final Json ticket;
  const Thread(this.ticket, {super.key});
  @override
  State<Thread> createState() => _ThreadState();
}

class _ThreadState extends State<Thread> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>(), t = widget.ticket;
    return page('Request details', [
      panel(
        Column(
          children: [
            const Icon(
              Icons.assignment_turned_in_outlined,
              size: 54,
              color: green,
            ),
            gap,
            title(progress[t['stage']]),
            hint("Order #${t['order']} • ${t['issue']}"),
            Text(t['products']),
          ],
        ),
        color: mint,
      ),
      gap,
      if (t['image'] != '') photo(t['image'], height: 150),
      if (s.admin && t['stage'] < 2)
        action('Mark as ${progress[t['stage'] + 1]}', () {
          t['stage']++;
          s.save();
        }),
      section('Support chat'),
      for (final m in t['messages']) ...[panel(Text(m)), gap],
      if (t['stage'] < 2)
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Write a message',
            suffixIcon: IconButton(
              icon: const Icon(Icons.send, color: green),
              onPressed: () {
                if (controller.text.trim().isEmpty) return;
                t['messages'].add(
                  "${s.admin ? 'Shop' : 'Customer'} • ${controller.text.trim()}",
                );
                controller.clear();
                s.save();
              },
            ),
          ),
        ),
    ]);
  }
}
