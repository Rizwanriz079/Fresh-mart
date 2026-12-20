set -e
cd "$(dirname "$0")"
sdk=$(realpath ../sdk/bin/cache)
engine=$sdk/artifacts/engine
mkdir -p lib/arm64-v8a
"$sdk/dart-sdk/bin/dartaotruntime" "$engine/linux-x64/frontend_server_aot.dart.snapshot" --sdk-root "$engine/common/flutter_patched_sdk_product/" --target=flutter --aot --tfa -Ddart.vm.product=true -Ddart.vm.profile=false -DFLUTTER_WEB_AUTO_DETECT=false --packages="$(realpath ../freshmart/.dart_tool/package_config.json)" --output-dill=app.dill --link-platform entry.dart >compile.log 2>&1
"$engine/android-arm64-release/linux-x64/gen_snapshot" --deterministic --snapshot_kind=app-aot-elf --elf=lib/arm64-v8a/libapp.so --strip app.dill >>compile.log 2>&1
