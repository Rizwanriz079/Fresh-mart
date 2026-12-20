source env.sh
mkdir -p build/java build/classes build/dex assets/flutter_assets
cp -r ../freshmart/build/unit_test_assets/. assets/flutter_assets/
rm -f assets/flutter_assets/NativeAssetsManifest.json
unzip -oq "$engine/flutter.jar" 'lib/*' -d .
cp "$engine/flutter.jar" build/embedding.jar
zip -qd build/embedding.jar 'lib/*'
sed -e 's/".MainActivity"/"com.example.freshmart.MainActivity"/' -e 's/label="FreshMart"/label="FreshMart 8"/' -e 's/<manifest /<manifest package="com.example.freshmart.location" /' -e '/android:name="${applicationName}"/d' ../freshmart/android/app/src/main/AndroidManifest.xml >build/AndroidManifest.xml
for f in core-1.15.0 activity-1.9.3 lifecycle-runtime-2.6.2 window-1.2.0;do
 unzip -oq deps/$f.aar 'res/*' -d build/$f
 "$bt/aapt2" compile --dir build/$f/res -o build/$f.zip
done
"$bt/aapt2" compile --dir ../freshmart/android/app/src/main/res -o build/app.zip
"$bt/aapt2" link -I "$platform" --manifest build/AndroidManifest.xml --min-sdk-version 26 --target-sdk-version 36 --version-code 8 --version-name 1.0.8 --auto-add-overlay --java build/java --extra-packages androidx.core:androidx.activity:androidx.lifecycle.runtime:androidx.window -A assets -o build/base.apk -R build/core-1.15.0.zip -R build/activity-1.9.3.zip -R build/lifecycle-runtime-2.6.2.zip -R build/window-1.2.0.zip -R build/app.zip
