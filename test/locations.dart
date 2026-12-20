import 'dart:io';
import 'package:freshmart/delivery.dart';
import 'package:latlong2/latlong.dart';

void loadDistricts() =>
    Districts.load(File('assets/kerala.geojson').readAsStringSync());
Pin get tirur => Pin('Tirur', const LatLng(10.914, 75.923));
Pin get nearby => Pin('Tirur', const LatLng(10.932, 75.934));
Pin get tanur => Pin('Tanur', const LatLng(10.983, 75.875));
Pin get outside => Pin('Wadakkanchery', const LatLng(10.655, 76.244));
