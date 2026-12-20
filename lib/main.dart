import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'delivery.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'store.dart';
part 'components.dart';
part 'owner.dart';
part 'riders.dart';
part 'access.dart';
part 'location.dart';
part 'catalog.dart';
part 'checkout.dart';
part 'orders.dart';
part 'reviews.dart';
part 'support.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Districts.load(await rootBundle.loadString("assets/kerala.geojson"));
  runApp(FreshMart(Store(await SharedPreferences.getInstance())));
}

const green = Color(0xff00783b),
    ink = Color(0xff102619),
    mint = Color(0xffe9f8e7),
    line = Color(0xffdfe8e0);

class FreshMart extends StatelessWidget {
  final Store store;
  final Widget? start;
  const FreshMart(this.store, {super.key, this.start});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: store,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FreshMart',
      theme: ThemeData(
        fontFamily: 'Inter',
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            fontSize: 19,
            color: ink,
            fontWeight: FontWeight.bold,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xfff8faf8),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: const BorderSide(color: line),
          ),
          border: OutlineInputBorder(borderRadius: radius),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: mint,
          height: 70,
        ),
      ),
      home: start ?? const Welcome(),
    ),
  );
}
