part of 'main.dart';

final radius = BorderRadius.circular(16);
const gap = SizedBox(height: 14), space = SizedBox(width: 10);

extension Routing on BuildContext {
  Store get store => read<Store>();
  void open(Widget screen) =>
      Navigator.push(this, MaterialPageRoute(builder: (_) => screen));
  void root(Widget screen) => Navigator.pushAndRemoveUntil(
    this,
    MaterialPageRoute(builder: (_) => screen),
    (_) => false,
  );
  void back() => Navigator.pop(this);
  void note(String message) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  void logout() {
    store.signOut();
    root(const Welcome());
  }
}

Widget title(String text, [double size = 21]) => Text(
  text,
  style: TextStyle(
    color: ink,
    fontSize: size,
    height: 1.22,
    letterSpacing: -.5,
    fontWeight: FontWeight.w800,
  ),
);
Widget hint(String text) => Text(
  text,
  style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xff55685c)),
);
Widget panel(Widget child, {Color color = Colors.white, double padding = 14}) =>
    Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: Border.all(color: color == Colors.white ? line : color),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
Widget action(
  String label,
  VoidCallback? onTap, {
  IconData icon = Icons.arrow_forward_rounded,
  bool outline = false,
}) => Container(
  decoration: BoxDecoration(
    borderRadius: radius,
    gradient: outline || onTap == null
        ? null
        : const LinearGradient(colors: [Color(0xff07963e), Color(0xff00683a)]),
  ),
  child: OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      side: outline ? const BorderSide(color: green) : BorderSide.none,
      backgroundColor: onTap == null ? line : Colors.transparent,
      foregroundColor: outline ? green : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        space,
        Icon(icon, size: 21),
      ],
    ),
  ),
);
Widget link(String name, IconData icon, VoidCallback tap, [String? sub]) =>
    ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon, color: green),
      title: title(name, 16),
      subtitle: sub == null ? null : hint(sub),
      trailing: const Icon(Icons.chevron_right),
      onTap: tap,
    );

// Preserve an address typed by the user when moving a pin. Let them explicitly
// replace it with the detected address when the two differ.
class PinAddressField extends StatelessWidget {
  final TextEditingController controller;
  final Pin? pin;
  final bool shop;
  const PinAddressField(
    this.controller,
    this.pin, {
    this.shop = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextFormField(
        controller: controller,
        minLines: 1,
        maxLines: 3,
        keyboardType: TextInputType.streetAddress,
        decoration: InputDecoration(
          labelText: shop ? 'Shop address' : 'House, street and landmark',
          prefixIcon: const Icon(Icons.place_outlined),
        ),
      ),
      if (pin != null)
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, value, child) => value.text.trim() == pin!.addressText
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: hint(
                    'Filled from your pin. Edit to add a building or landmark.',
                  ),
                )
              : TextButton(
                  onPressed: () => controller.text = pin!.addressText,
                  child: const Text('Use address from pin'),
                ),
        ),
      gap,
    ],
  );
}

Widget field(
  String label,
  ValueChanged<String> changed, {
  String initial = '',
  TextInputType? type,
  int lines = 1,
  IconData? icon,
  String? help,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: TextFormField(
    initialValue: initial,
    onChanged: changed,
    keyboardType: type,
    maxLines: lines,
    decoration: InputDecoration(
      labelText: label,
      helperText: help,
      prefixIcon: icon == null ? null : Icon(icon),
    ),
  ),
);
Widget section(String name, {String? more, VoidCallback? tap}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Row(
    children: [
      Expanded(child: title(name, 19)),
      if (tap != null)
        TextButton(onPressed: tap, child: Text(more ?? 'View all →')),
    ],
  ),
);
Widget page(
  String name,
  List<Widget> children, {
  Widget? bottom,
  List<Widget>? actions,
  Widget? nav,
}) => Scaffold(
  appBar: AppBar(title: Text(name), actions: actions),
  bottomNavigationBar:
      nav ??
      (bottom == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: bottom,
              ),
            )),
  body: SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
          children: children,
        ),
      ),
    ),
  ),
);
Widget empty(String text, IconData icon) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 32),
  child: Column(
    children: [
      CircleAvatar(
        radius: 38,
        backgroundColor: mint,
        child: Icon(icon, size: 36, color: green),
      ),
      gap,
      Text(text, textAlign: TextAlign.center),
    ],
  ),
);
Widget choices(
  Iterable<String> options,
  String current,
  ValueChanged<String> set,
) => Wrap(
  spacing: 8,
  children: [
    for (final x in options)
      ChoiceChip(
        label: Text(x),
        selected: x == current,
        showCheckmark: false,
        selectedColor: mint,
        onSelected: (_) => set(x),
      ),
  ],
);
Future<String?> choosePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1200,
    imageQuality: 85,
  );
  if (file == null) return null;
  final dest =
      '${(await getApplicationDocumentsDirectory()).path}/${newId()}.jpg';
  await file.saveTo(dest);
  return dest;
}

// Source rectangles in the supplied FreshMart artwork. Controls are native widgets.
const sprites = <String, Rect>{
  'brand': Rect.fromLTWH(41, 14, 189, 51),
  'mark': Rect.fromLTWH(41, 14, 56, 51),
  'hero': Rect.fromLTWH(548, 152, 568, 296),
  'Tomato': Rect.fromLTWH(67, 746, 200, 130),
  'Onion': Rect.fromLTWH(368, 745, 192, 132),
  'Milk': Rect.fromLTWH(642, 742, 203, 131),
  'Carrot': Rect.fromLTWH(903, 746, 245, 126),
  'Vegetables': Rect.fromLTWH(41, 534, 126, 86),
  'Fruits': Rect.fromLTWH(188, 533, 123, 87),
  'Dairy': Rect.fromLTWH(334, 533, 112, 87),
  'Bakery': Rect.fromLTWH(477, 534, 117, 86),
  'Staples': Rect.fromLTWH(614, 535, 119, 85),
  'Drinks': Rect.fromLTWH(754, 533, 123, 87),
  'Snacks': Rect.fromLTWH(895, 533, 122, 87),
};
Widget photo(String key, {double height = 84, double? width}) {
  Widget fallback() =>
      const Icon(Icons.shopping_basket_outlined, color: green, size: 34);
  final r = sprites[key];
  return SizedBox(
    height: height,
    width: width,
    child: r == null
        ? (key.startsWith('/')
              ? ClipRRect(
                  borderRadius: radius,
                  child: Image.file(
                    File(key),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => fallback(),
                  ),
                )
              : fallback())
        : FittedBox(
            fit: BoxFit.contain,
            child: ClipPath(
              clipper: const {"Tomato", "Onion", "Milk", "Carrot"}.contains(key)
                  ? _ProductClip()
                  : null,
              child: SizedBox(
                width: r.width,
                height: r.height,
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: 1536,
                  maxWidth: 1536,
                  minHeight: 1024,
                  maxHeight: 1024,
                  child: Transform.translate(
                    offset: -r.topLeft,
                    child: Image.asset('assets/market.png', fit: BoxFit.fill),
                  ),
                ),
              ),
            ),
          ),
  );
}

Widget brand([double h = 40]) => Center(child: photo('brand', height: h));

class _ProductClip extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..lineTo(s.width - 43, 0)
    ..lineTo(s.width - 43, 32)
    ..lineTo(s.width, 32)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..close();
  @override
  bool shouldReclip(_ProductClip oldClip) => false;
}

class AreaPreview extends StatelessWidget {
  final int? stage;
  const AreaPreview({super.key, this.stage});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: radius,
    child: SizedBox(
      height: 158,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _StreetIllustration(stage != null)),
          if (stage == null)
            const Center(child: Icon(Icons.location_on, size: 50, color: green))
          else ...[
            const Align(
              alignment: Alignment(-.85, .57),
              child: CircleAvatar(
                backgroundColor: green,
                child: Icon(Icons.storefront, color: Colors.white),
              ),
            ),
            const Align(
              alignment: Alignment(.85, -.58),
              child: CircleAvatar(
                backgroundColor: Color(0xffffbf52),
                child: Icon(Icons.home, color: ink),
              ),
            ),
            if (stage == 2)
              const Center(
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.delivery_dining, color: green),
                ),
              ),
          ],
          const Positioned(
            left: 8,
            bottom: 6,
            child: Text(
              'Illustration • No GPS',
              style: TextStyle(fontSize: 10, backgroundColor: Colors.white),
            ),
          ),
        ],
      ),
    ),
  );
}

class _StreetIllustration extends CustomPainter {
  final bool tracking;
  _StreetIllustration(this.tracking);
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..color = const Color(0xffe5efde);
    c.drawRect(Offset.zero & size, p);
    p.color = const Color(0xffb1dfa6);
    c.drawOval(Rect.fromLTWH(-25, -25, w * .4, 95), p);
    c.drawOval(Rect.fromLTWH(w * .6, 105, w * .4, 90), p);
    p
      ..color = const Color(0xffb2def2)
      ..strokeWidth = 22;
    c.drawLine(Offset(w * .72, -5), Offset(w * .47, h + 5), p);
    p
      ..color = Colors.white
      ..strokeWidth = 6;
    for (double x = -55; x < w + 80; x += 60) {
      c.drawLine(Offset(x, 0), Offset(x + 58, h), p);
    }
    for (double y = 22; y < h + 80; y += 45) {
      c.drawLine(Offset(0, y), Offset(w, y - 62), p);
    }
    if (tracking) {
      final route = Path()
        ..moveTo(w * .12, h * .72)
        ..lineTo(w * .42, h * .72)
        ..lineTo(w * .58, h * .28)
        ..lineTo(w * .88, h * .28);
      p
        ..color = green
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 5;
      c.drawPath(route, p);
    }
  }

  @override
  bool shouldRepaint(_StreetIllustration oldDelegate) =>
      tracking != oldDelegate.tracking;
}
