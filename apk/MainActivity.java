package com.example.freshmart;

import android.Manifest;
import android.app.Activity;
import android.content.*;
import android.content.pm.PackageManager;
import android.location.*;
import android.net.Uri;
import android.os.*;
import android.provider.Settings;
import java.io.*;
import java.util.*;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.Result;

/** Foreground-only Android bindings for the FreshMart test build. */
public final class MainActivity extends FlutterActivity {
    private Result permission, gallery, position;
    private LocationManager manager;
    private final Handler handler = new Handler(Looper.getMainLooper());

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        manager = (LocationManager)getSystemService(LOCATION_SERVICE);
        var messenger = engine.getDartExecutor().getBinaryMessenger();
        var prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE);
        new MethodChannel(messenger, "plugins.flutter.io/shared_preferences").setMethodCallHandler((call, result) -> {
            switch (call.method) {
                case "getAll": case "getAllWithParameters": result.success(prefs.getAll()); break;
                case "setString":
                    prefs.edit().putString(call.argument("key"),call.argument("value")).apply();
                    result.success(true); break;
                default: result.notImplemented();
            }
        });
        new MethodChannel(messenger, "plugins.flutter.io/path_provider").setMethodCallHandler((call,result) -> {
            File dir = call.method.contains("Cache") || call.method.contains("Temporary") ? getCacheDir() : getFilesDir();
            result.success(dir.getAbsolutePath());
        });
        new MethodChannel(messenger, "plugins.flutter.io/image_picker").setMethodCallHandler((call, result) -> {
            if (!call.method.equals("pickImage")) { result.notImplemented(); return; }
            if (gallery != null) {result.error("busy","Gallery already open",null);return;}
            gallery = result;
            try {startActivityForResult(new Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"),902);}
            catch(Exception e){gallery=null;result.error("photo","Gallery unavailable",null);}
        });
        new MethodChannel(messenger, "flutter.baseflow.com/geocoding").setMethodCallHandler((call, result) -> {
            if (call.method.equals("placemarkFromCoordinates")) {
                double lat = ((Number) call.argument("latitude")).doubleValue();
                double lon = ((Number) call.argument("longitude")).doubleValue();
                new Thread(() -> {
                    try {
                        List<Address> matches = new Geocoder(this).getFromLocation(lat, lon, 1);
                        List<Map<String, Object>> rows = new ArrayList<>();
                        if (matches != null) for (Address a : matches) {
                            Map<String, Object> row = new HashMap<>();
                            row.put("street", a.getMaxAddressLineIndex() >= 0 ? a.getAddressLine(0) : a.getThoroughfare());
                            row.put("thoroughfare", a.getThoroughfare());
                            row.put("subLocality", a.getSubLocality());
                            row.put("locality", a.getLocality());
                            row.put("subAdministrativeArea", a.getSubAdminArea());
                            row.put("administrativeArea", a.getAdminArea());
                            row.put("postalCode", a.getPostalCode());
                            rows.add(row);
                        }
                        handler.post(() -> result.success(rows));
                    } catch (Exception e) {
                        handler.post(() -> result.error("location","Address unavailable",null));
                    }
                }).start();
                return;
            }
            if (!call.method.equals("locationFromAddress")) {result.notImplemented();return;}
            String query = call.argument("address");
            new Thread(() -> {
                try {
                    List<Address> matches = new Geocoder(this).getFromLocationName(query,5);
                    List<Map<String,Object>> rows = new ArrayList<>();
                    if (matches!=null) for (Address address : matches) {
                        if (address.hasLatitude() && address.hasLongitude())
                            rows.add(coordinates(address.getLatitude(),address.getLongitude()));
                    }
                    handler.post(() -> result.success(rows));
                } catch (Exception e) { handler.post(() -> result.error("location","Search unavailable",null)); }
            }).start();
        });
        new MethodChannel(messenger, "flutter.baseflow.com/geolocator").setMethodCallHandler((call,result) -> {
            try {
                switch(call.method) {
                    case "checkPermission": result.success(permitted() ? 2 : 0);break;
                    case "requestPermission":
                        if(permission!=null){result.error("busy","Request in progress",null);return;}
                        permission=result;
                        requestPermissions(new String[]{Manifest.permission.ACCESS_FINE_LOCATION,Manifest.permission.ACCESS_COARSE_LOCATION},901);break;
                    case "isLocationServiceEnabled":
                        result.success(Build.VERSION.SDK_INT>=28 ? manager.isLocationEnabled() :
                            manager.isProviderEnabled("gps") || manager.isProviderEnabled("network"));break;
                    case "openLocationSettings": startActivity(new Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS));result.success(true);break;
                    case "openAppSettings": startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,Uri.parse("package:"+getPackageName())));result.success(true);break;
                    case "getCurrentPosition": requestFix(result);break;
                    default:result.notImplemented();
                }
            } catch(Exception e) {result.error("location","Cannot access location",null);}
        });
    }
    private boolean permitted() {
        return checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)==PackageManager.PERMISSION_GRANTED
            || checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION)==PackageManager.PERMISSION_GRANTED;
    }
    private Map<String,Object> coordinates(double lat,double lon){
        Map<String,Object> row=new HashMap<>();
        row.put("latitude",lat);row.put("longitude",lon);row.put("timestamp",System.currentTimeMillis());
        return row;
    }
    private Location best;
    private final Runnable timeout=()->finishFix(best);
    private final LocationListener listener=new LocationListener(){
        public void onLocationChanged(Location loc){
            if (position == null || !recent(loc)) return;
            consider(loc);
            if (loc.hasAccuracy() && loc.getAccuracy()<=100)finishFix(loc);
        }
        public void onProviderEnabled(String p){}
        public void onProviderDisabled(String p){}
        public void onStatusChanged(String p,int status,Bundle extras){}
    };
    private boolean recent(Location loc) {
        return loc != null && SystemClock.elapsedRealtimeNanos() - loc.getElapsedRealtimeNanos() < 60000000000L;
    }
    private void consider(Location loc) {
        if (best == null || (loc.hasAccuracy() && (!best.hasAccuracy() || loc.getAccuracy() < best.getAccuracy()))) best = loc;
    }
    private void requestFix(Result r){
        if (!permitted() || position!=null){r.error("location","Location unavailable",null);return;}
        best=null;position=r;
        boolean started=false;
        for (String provider: new String[]{"fused","gps","network"}) {
            try {
                if(manager.isProviderEnabled(provider)){
                    Location last = manager.getLastKnownLocation(provider);
                    if (recent(last)) consider(last);
                    manager.requestLocationUpdates(provider,1000,0,listener,Looper.getMainLooper());
                    started=true;
                }
            }catch(Exception ignored){}
        }
        if (best != null && best.hasAccuracy() && best.getAccuracy() <= 50 &&
            SystemClock.elapsedRealtimeNanos() - best.getElapsedRealtimeNanos() < 15000000000L) finishFix(best);
        else if (started) handler.postDelayed(timeout,10000);
        else finishFix(best);
    }
    private void finishFix(Location loc){
        if(position==null)return;
        handler.removeCallbacks(timeout);
        try { manager.removeUpdates(listener); } catch (SecurityException ignored) {}
        Result r=position;position=null;
        if(loc==null){r.error("location","No fix",null);return;}
        Map<String,Object> row=coordinates(loc.getLatitude(),loc.getLongitude());
        row.put("accuracy",loc.hasAccuracy()?(double)loc.getAccuracy():1000.0);
        r.success(row);
    }
    @Override protected void onStop(){finishFix(null);super.onStop();}
    @Override public void onRequestPermissionsResult(int code,String[] names,int[] values){
        super.onRequestPermissionsResult(code,names,values);
        if(code==901&&permission!=null){permission.success(permitted()?2:1);permission=null;}
    }
    @Override protected void onActivityResult(int code,int status,Intent data){
        super.onActivityResult(code,status,data);
        if(code!=902||gallery==null)return;
        Result r=gallery;gallery=null;
        if(status!=Activity.RESULT_OK||data==null||data.getData()==null){r.success(null);return;}
        new Thread(()->{
            try(InputStream in=getContentResolver().openInputStream(data.getData())){
                File dest=File.createTempFile("picked",".jpg",getCacheDir());
                try(OutputStream out=new FileOutputStream(dest)){
                    byte[] buf=new byte[16384];int read,total=0;
                    while((read=in.read(buf))!=-1){
                        if((total+=read)>32*1024*1024)throw new IOException();
                        out.write(buf,0,read);
                    }
                }
                handler.post(()->r.success(dest.getAbsolutePath()));
            }catch(Exception e){handler.post(()->r.error("photo","Could not open image",null));}
        }).start();
    }
}
