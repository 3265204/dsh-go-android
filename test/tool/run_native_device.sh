#!/usr/bin/env bash
# Test only the side-by-side debug app after its first normal launch.
# Example: bash test/tool/run_native_device.sh -s emulator-5554
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
device=("${ADB:-adb}" "$@")
package=dsh.go.android.test
info=$("${device[@]}" shell dumpsys package "$package" | tr -d '\r')
grep -qE '^ +primaryCpuAbi=arm64-v8a$' <<<"$info" || { echo "Install the ARM64 side build first." >&2; exit 1; }
libraries=$(sed -n 's/^ *legacyNativeLibraryDir=//p' <<<"$info")
node="$libraries/arm64/libdshnode.so"
"${device[@]}" shell run-as "$package" test -x "$node"
root=files/runtime/rootfs
"${device[@]}" shell run-as "$package" test -f "$root/opt/dsh-app/search.patch.yml"
for script in test_native_model_listing.mjs test_native_session_paths.mjs test_native_phone.mjs test_native_device.mjs test_native_phone_bridge.mjs; do
    "${device[@]}" shell -T run-as "$package" tee "cache/$script" < "$here/$script" >/dev/null
    "${device[@]}" shell run-as "$package" "$node" --expose-internals "cache/$script" "$root"
done
for script in test_automatic_memory_context.mjs test_context_optimization.mjs; do
    "${device[@]}" shell -T run-as "$package" tee "cache/$script" < "$here/$script" >/dev/null
    "${device[@]}" shell run-as "$package" "$node" --expose-internals "cache/$script" "$root/opt/dsh"
done
