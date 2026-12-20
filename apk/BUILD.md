# FreshMart ARM64 test build

FreshMart 8 uses the same Android application ID as versions 4 through 7. The distributed test APK uses the v4 test key for an in-place upgrade. The signing key is excluded from this archive.

The test APK includes the Flutter screens, delivery rules and local demo data logic from the repository. It was assembled directly with the Flutter compiler and Android SDK instead of Gradle. MainActivity.java handles the platform calls used by the app via Flutter method channels. Android provides foreground GPS/network locations, address lookup, a gallery picker and private storage. Selected gallery images are copied without resizing and limited to 32 MB. The standard Gradle build uses the upstream plugins, so native behavior can differ. Use test details only.

## Rebuild on Linux x64

For a GitHub checkout, copy this apk folder outside the checkout, beside the repository folder freshmart. For a source ZIP, keep the extracted folders side by side. Put Flutter 3.50.3 in sdk, and the Android SDK in android-sdk. Build Tools 36.0.0, platform android-36, JDK 21, curl, zip, unzip and ARM64 GNU strip are required. Run flutter precache --android and flutter pub get in the project, followed by flutter test to build its asset bundle. Confirm build/unit_test_assets contains the project's fonts, assets and shaders.

Run these commands from the apk folder.

```sh
(cd deps && xargs -n1 bash grab <libraries && sha256sum -c checksums.txt)
for f in deps/*.aar; do unzip -p "$f" classes.jar > "${f%.aar}.jar"; done
bash aot.sh
bash resources.sh
aarch64-linux-gnu-strip --strip-unneeded lib/arm64-v8a/libflutter.so
bash dex.sh
bash package.sh
```

The signing script creates a local disposable test key. Keep it for subsequent test builds if you want to update an installed copy. No signing key is included here. A different key will require uninstalling the previous copy first, which removes local demo data. This APK is intended for Android 8.0 or later on ARM64 and is not a Play Store release.
