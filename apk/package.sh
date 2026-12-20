source env.sh
test -s build/dex/classes.dex
cp build/base.apk build/unsigned.apk
zip -qj build/unsigned.apk build/dex/classes*.dex
zip -0q build/unsigned.apk lib/arm64-v8a/libapp.so lib/arm64-v8a/libflutter.so
"$bt/zipalign" -P 16 -f 4 build/unsigned.apk build/aligned.apk
if [ ! -e build/test-key.jks ];then
  keytool -genkeypair -keystore build/test-key.jks -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 3650 -storepass android -keypass android -dname "CN=FreshMart Test Build,O=Android,C=IN"
fi
"$bt/apksigner" sign --ks build/test-key.jks --ks-pass pass:android --key-pass pass:android --out FreshMart-v8-arm64.apk build/aligned.apk
"$bt/apksigner" verify --verbose FreshMart-v8-arm64.apk
"$bt/zipalign" -c -P 16 4 FreshMart-v8-arm64.apk
"$bt/aapt2" dump badging FreshMart-v8-arm64.apk |grep -E "package:|sdkVersion|launchable-activity|targetSdkVersion|native-code|uses-permission"
unzip -tqq FreshMart-v8-arm64.apk
