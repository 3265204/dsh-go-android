#!/usr/bin/env bash
# Test only the side-by-side debug app after its first normal launch.
# Example: bash test/tool/run_native_device.sh -s emulator-5554
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
chat_only=false
if [[ ${1:-} == --phone-chat ]]; then
    chat_only=true
    shift
fi
device=("${ADB:-adb}" "$@")
package=app.littlefish.android.test
info=$("${device[@]}" shell dumpsys package "$package" | tr -d '\r')
grep -qE '^ +primaryCpuAbi=arm64-v8a$' <<<"$info" || { echo "Install the ARM64 side build first." >&2; exit 1; }
libraries=$(sed -n 's/^ *legacyNativeLibraryDir=//p' <<<"$info")
node="$libraries/arm64/libdshnode.so"
"${device[@]}" shell run-as "$package" test -x "$node"
root=files/runtime/rootfs
"${device[@]}" shell run-as "$package" test -f "$root/opt/dsh-app/search.patch.yml"
# Keep concurrent runs and interrupted copies away from one another.
scratch=$("${device[@]}" shell run-as "$package" mktemp -d cache/dsh-native-check-XXXXXX | tr -d '\r')
[[ $scratch =~ ^cache/dsh-native-check-[a-zA-Z0-9]+$ ]] || exit 1
trap '"${device[@]}" shell run-as "$package" rm -rf "$scratch"' EXIT
if [[ $chat_only == true ]]; then
    script=test_native_device.mjs
    "${device[@]}" shell -T run-as "$package" tee "$scratch/$script" < "$here/$script" >/dev/null
    "${device[@]}" shell run-as "$package" "$node" --expose-internals "$scratch/$script" --phone-chat
    exit
fi
for helper in test_native_plugins.mjs test_native_office.mjs; do
    "${device[@]}" shell -T run-as "$package" tee "$scratch/$helper" < "$here/$helper" >/dev/null
done
for script in test_native_model_listing.mjs test_native_session_paths.mjs test_native_phone.mjs test_native_commands.mjs test_native_device.mjs test_native_phone_bridge.mjs; do
    "${device[@]}" shell -T run-as "$package" tee "$scratch/$script" < "$here/$script" >/dev/null
    "${device[@]}" shell run-as "$package" "$node" --expose-internals "$scratch/$script" "$root"
done
for script in test_automatic_memory_context.mjs test_context_optimization.mjs; do
    "${device[@]}" shell -T run-as "$package" tee "$scratch/$script" < "$here/$script" >/dev/null
    "${device[@]}" shell run-as "$package" "$node" --expose-internals "$scratch/$script" "$root/opt/dsh"
done
