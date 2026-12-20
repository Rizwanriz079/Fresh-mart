part of 'main.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/splash.png', fit: BoxFit.cover),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, bounds) => Column(
              children: [
                Expanded(
                  flex: 38,
                  child: FractionallySizedBox(
                    widthFactor: .7,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          photo('mark', height: 66),
                          const Text(
                            'FreshMart',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 43,
                              color: Color(0xff00461b),
                              letterSpacing: -2,
                            ),
                          ),
                          hint('Vegetables  •  Fruits  •  Groceries'),
                        ],
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 39),
                Expanded(
                  flex: 23,
                  child: Center(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          children: [
                            action(
                              'Get started',
                              () => context.open(const Access()),
                            ),
                            TextButton.icon(
                              onPressed: () => context.open(
                                Access(
                                  owner: true,
                                  register: context.store.owner.isEmpty,
                                ),
                              ),
                              icon: const Icon(Icons.storefront),
                              label: const Text(
                                'Super admin',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class Access extends StatefulWidget {
  final bool owner, register, checkout;
  const Access({
    super.key,
    this.owner = false,
    this.register = false,
    this.checkout = false,
  });
  @override
  State<Access> createState() => _AccessState();
}

class _AccessState extends State<Access> {
  late bool register = widget.register;
  bool mobile = true;
  String contact = '', name = '';
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return page(widget.owner ? 'Super admin' : '', [
      brand(53),
      gap,
      Center(
        child: title(
          register
              ? (widget.owner ? 'Register as owner' : 'Create account')
              : 'Log in',
          27,
        ),
      ),
      gap,
      Center(
        child: hint(
          widget.owner
              ? 'Manage your shop and deliveries'
              : 'Fresh groceries from your local shop',
        ),
      ),
      gap,
      Center(
        child: SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: true,
              label: Text('Mobile'),
              icon: Icon(Icons.phone_android),
            ),
            ButtonSegment(
              value: false,
              label: Text('Email'),
              icon: Icon(Icons.mail_outline),
            ),
          ],
          selected: {mobile},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() {
            mobile = v.first;
            contact = '';
          }),
        ),
      ),
      gap,
      gap,
      if (register)
        KeyedSubtree(
          key: const ValueKey('name'),
          child: field(
            'Full name',
            (v) => name = v,
            initial: name,
            icon: Icons.person_outline,
          ),
        ),
      KeyedSubtree(
        key: ValueKey(mobile),
        child: field(
          mobile ? '10-digit mobile number' : 'Email address',
          (v) => contact = v,
          initial: contact,
          type: mobile ? TextInputType.phone : TextInputType.emailAddress,
          icon: mobile ? Icons.phone_outlined : Icons.email_outlined,
        ),
      ),
      action('Send code', () {
        final id = keyOf(contact);
        if (register && name.trim().isEmpty)
          return context.note('Enter your name.');
        if (!(mobile
                ? RegExp(r'^\d{10}$')
                : RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$'))
            .hasMatch(id))
          return context.note('Check your contact details.');
        if (register && s.accounts.containsKey(id))
          return context.note('This account exists. Log in instead.');
        if (!register &&
            (!s.accounts.containsKey(id) || widget.owner != (s.owner == id)))
          return context.note('No matching account for this role.');
        context.open(
          Verify(
            id,
            register ? name.trim() : null,
            widget.owner,
            widget.checkout,
          ),
        );
      }),
      if (!widget.owner) ...[
        TextButton(
          onPressed: () => setState(() => register = !register),
          child: Text(
            register
                ? 'Already registered? Log in'
                : 'New to FreshMart? Register',
          ),
        ),
        if (!widget.checkout) ...[
          const Divider(),
          gap,
          action(
            'Continue as guest',
            () => context.root(const Location()),
            outline: true,
            icon: Icons.shopping_basket_outlined,
          ),
        ],
      ] else if (register) ...[
        gap,
        hint('One shop owner per demo installation.'),
      ],
      gap,
      Center(child: hint('Local demo • Please use test details.')),
    ]);
  }
}

class Verify extends StatelessWidget {
  final String id;
  final String? name;
  final bool owner, checkout;
  const Verify(this.id, this.name, this.owner, this.checkout, {super.key});
  @override
  Widget build(BuildContext context) {
    String value = '';
    return page('Verification', [
      const Icon(Icons.verified_user_rounded, color: green, size: 76),
      gap,
      Center(child: title('Enter code', 26)),
      gap,
      Center(child: hint('Verify $id')),
      gap,
      panel(
        const Center(
          child: Text(
            'Demo code   5 8 2 9 4 1',
            style: TextStyle(fontWeight: FontWeight.bold, color: green),
          ),
        ),
        color: mint,
      ),
      gap,
      TextField(
        maxLength: 6,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, letterSpacing: 10),
        keyboardType: TextInputType.number,
        onChanged: (v) => value = v,
      ),
      action('Verify & continue', () {
        if (value != '582941')
          return context.note('Enter the six-digit demo code.');
        final s = context.store;
        s.signIn(id, registerName: name, asOwner: owner);
        if (owner) {
          context.root(s.shop.isEmpty ? const ShopForm() : const Dashboard());
        } else if (checkout) {
          context.root(const Market(index: 3));
        } else {
          context.root(const Location());
        }
      }),
      TextButton(
        onPressed: () => context.note('Your demo code is 582941'),
        child: const Text('Resend code'),
      ),
      TextButton(onPressed: context.back, child: const Text('Change contact')),
    ]);
  }
}
