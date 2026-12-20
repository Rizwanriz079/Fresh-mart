import 'package:geocoding_android/geocoding_android.dart';
import 'package:freshmart/main.dart' as app;
Future<void> main() async {
 GeocodingAndroid.registerWith();
 await app.main();
}
