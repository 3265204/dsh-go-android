#!/usr/bin/env bash
# 日常调试：Debug 构建，不走 AOT，明显快于 release。
set -euo pipefail
cd "$(dirname "$0")"
python3 tool/l10n_merge.py --no-gen
"${FLUTTER:-flutter}" build apk --debug --flavor arm64 --target-platform android-arm64 "$@"
