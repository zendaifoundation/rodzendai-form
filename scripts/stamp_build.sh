#!/usr/bin/env bash
# ติด build id ให้ build/web หลัง `flutter build web` เพื่อให้ผู้ใช้ได้เวอร์ชันใหม่ทันทีหลัง deploy
#
#   1. เขียน build/web/build.json  → {"build_id": "..."}  (หน้าเว็บ poll ไฟล์นี้)
#   2. แทน __BUILD_ID__ ใน index.html → หน้าเว็บรู้ว่าตัวเองคือ build ไหน
#   3. ต่อ ?v=<build_id> ให้ flutter_bootstrap.js และ main.dart.js
#      → URL ใหม่ทุก deploy ทำให้ browser ไม่ใช้ไฟล์เก่าที่ cache ไว้
#
# Usage: ./scripts/stamp_build.sh [build_dir]   (default: build/web)
set -euo pipefail

cd "$(dirname "$0")/.."
BUILD_DIR="${1:-build/web}"

[ -f "$BUILD_DIR/index.html" ]          || { echo "Error: $BUILD_DIR/index.html not found" >&2; exit 1; }
[ -f "$BUILD_DIR/flutter_bootstrap.js" ] || { echo "Error: $BUILD_DIR/flutter_bootstrap.js not found" >&2; exit 1; }

# 1.0.26+318 → 1.0.26-318-20261214T070000Z  (ไม่มี + เพื่อใช้ใน query string ได้ตรง ๆ)
VERSION="$(grep -E '^version:' pubspec.yaml | head -1 | awk '{print $2}' | tr '+' '-')"
BUILD_ID="${VERSION}-$(date -u +%Y%m%dT%H%M%SZ)"

# sed -i แบบใช้ได้ทั้ง macOS และ Linux
sed_inplace() {
  local file="$1"; shift
  sed "$@" "$file" > "$file.tmp" && mv "$file.tmp" "$file"
}

printf '{"build_id":"%s"}\n' "$BUILD_ID" > "$BUILD_DIR/build.json"

sed_inplace "$BUILD_DIR/index.html" \
  -e "s|__BUILD_ID__|${BUILD_ID}|g" \
  -e "s|src=\"flutter_bootstrap.js\"|src=\"flutter_bootstrap.js?v=${BUILD_ID}\"|"

sed_inplace "$BUILD_DIR/flutter_bootstrap.js" \
  -e "s|\"mainJsPath\":\"main.dart.js\"|\"mainJsPath\":\"main.dart.js?v=${BUILD_ID}\"|"

# ตรวจว่าแทนครบ ถ้า Flutter เปลี่ยน format ในอนาคตจะได้รู้ทันที
grep -q "flutter_bootstrap.js?v=${BUILD_ID}" "$BUILD_DIR/index.html" \
  || { echo "Error: failed to stamp flutter_bootstrap.js in index.html" >&2; exit 1; }
grep -q "main.dart.js?v=${BUILD_ID}" "$BUILD_DIR/flutter_bootstrap.js" \
  || { echo "Error: failed to stamp mainJsPath in flutter_bootstrap.js" >&2; exit 1; }
if grep -q "__BUILD_ID__" "$BUILD_DIR/index.html"; then
  echo "Error: __BUILD_ID__ placeholder still in index.html" >&2; exit 1
fi

echo "==> Stamped build id: ${BUILD_ID}"
