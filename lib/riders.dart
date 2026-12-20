part of 'main.dart';

class DeliveryTeam extends StatelessWidget {
  const DeliveryTeam({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (!s.admin) return page('Delivery team', [hint('Owner access required')]);
    return page(
      'Delivery team',
      [
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title('${s.availableRiders.length} available now'),
              hint(
                'Instant orders take one available rider. Scheduled orders can be assigned when you start packing.',
              ),
            ],
          ),
          color: mint,
        ),
        gap,
        if (s.riders.isEmpty)
          empty(
            'Add your first delivery rider to enable instant orders.',
            Icons.delivery_dining,
          ),
        for (final rider in s.riders) ...[
          panel(
            Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: mint,
                    child: Icon(Icons.delivery_dining, color: green),
                  ),
                  title: title(rider['name'], 17),
                  subtitle: Text(rider['phone']),
                  trailing: IconButton(
                    tooltip: 'Edit rider',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => context.open(RiderForm(rider: rider)),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(rider['active'] ? 'On duty' : 'Off duty'),
                  value: rider['active'],
                  onChanged: (value) => s.setDuty(rider, value),
                ),
                if (s.taskFor(rider) case final task?)
                  link(
                    "Delivering #${task['id']}",
                    Icons.local_shipping_outlined,
                    () => context.open(OrderDetails(task)),
                    task['slot'],
                  )
                else
                  hint(
                    rider['active']
                        ? 'Available for orders'
                        : 'Unavailable for new orders',
                  ),
              ],
            ),
          ),
          gap,
        ],
      ],
      bottom: action(
        'Add delivery rider',
        () => context.open(const RiderForm()),
        icon: Icons.person_add_alt,
      ),
    );
  }
}

class RiderForm extends StatefulWidget {
  final Json? rider;
  const RiderForm({super.key, this.rider});
  @override
  State<RiderForm> createState() => _RiderFormState();
}

class _RiderFormState extends State<RiderForm> {
  late String name = widget.rider?['name'] ?? '',
      phone = widget.rider?['phone'] ?? '';
  @override
  Widget build(BuildContext context) => page(
    widget.rider == null ? 'Add delivery rider' : 'Edit rider',
    [
      field(
        'Rider name',
        (v) => name = v,
        initial: name,
        icon: Icons.person_outline,
      ),
      field(
        'Work mobile number',
        (v) => phone = v,
        initial: phone,
        type: TextInputType.phone,
        icon: Icons.phone_outlined,
      ),
      hint(
        'Use a 10-digit work number. The assigned customer can see it during delivery. New riders start on duty.',
      ),
    ],
    bottom: action('Save rider', () {
      final error = context.store.saveRider(
        name,
        phone,
        existing: widget.rider,
      );
      if (error != null) {
        context.note(error);
        return;
      }
      context.back();
    }),
  );
}

class RiderCard extends StatelessWidget {
  final Json order;
  const RiderCard(this.order, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    final Json? rider = order['rider'];
    final done = order['stage'] == 3;
    if (done && rider == null) return const SizedBox.shrink();
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delivery_dining, color: green, size: 32),
            title: title(rider?['name'] ?? 'Rider pending', 16),
            subtitle: rider == null
                ? hint(
                    s.admin
                        ? 'Assign a rider before dispatch.'
                        : 'Your rider will appear here once assigned.',
                  )
                : done
                ? hint('Delivered by this rider')
                : SelectableText("Delivery rider • ${rider['phone']}"),
          ),
          if (s.admin && !done)
            TextButton.icon(
              onPressed: () => context.open(AssignRider(order)),
              icon: const Icon(Icons.swap_horiz),
              label: Text(rider == null ? 'Assign rider' : 'Change rider'),
            ),
        ],
      ),
    );
  }
}

class AssignRider extends StatelessWidget {
  final Json order;
  const AssignRider(this.order, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Store>();
    if (!s.admin) return page('Assign rider', [hint('Owner access required')]);
    return page("Assign • #${order['id']}", [
      section('Available riders'),
      if (s.availableRiders.isEmpty)
        hint('No free riders. Add a rider or switch one on duty.'),
      for (final rider in s.availableRiders)
        link(rider['name'], Icons.delivery_dining, () {
          if (s.assign(order, rider))
            context.back();
          else
            context.note('This rider is no longer available.');
        }, rider['phone']),
      gap,
      link(
        'Manage delivery team',
        Icons.people_outline,
        () => context.open(const DeliveryTeam()),
      ),
    ]);
  }
}
