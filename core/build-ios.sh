#!/bin/bash
set -euo pipefail
export PATH="$HOME/.cargo/bin:$PATH"
CORE="$(cd "$(dirname "$0")" && pwd)"
export RUSTFLAGS="${RUSTFLAGS:-} --remap-path-prefix=$HOME=/h --remap-path-prefix=$HOME/.cargo=/cargo --remap-path-prefix=$HOME/.rustup=/rustup --remap-path-prefix=$CORE=/core"
export CFLAGS="${CFLAGS:-} -ffile-prefix-map=$HOME=/h" CXXFLAGS="${CXXFLAGS:-} -ffile-prefix-map=$HOME=/h"
PKG="$CORE/apple"
BUILD="$CORE/target/apple"
cd "$CORE"
export IPHONEOS_DEPLOYMENT_TARGET="${IPHONEOS_DEPLOYMENT_TARGET:-16.0}"
TARGETS="aarch64-apple-ios"
[ -n "${DEVICE_ONLY:-}" ] || TARGETS="$TARGETS aarch64-apple-ios-sim x86_64-apple-ios"
for t in $TARGETS; do
  cargo build --release -p mono_core --target "$t"
done
cargo build -p mono_core
mkdir -p "$BUILD/headers" "$BUILD/sim" "$PKG/Sources/MonochromeCore"
cargo run -q -p uniffi-bindgen -- generate --library target/debug/libmono_core.dylib --language swift --out-dir "$BUILD/gen"
cp "$BUILD/gen/MonoCoreFFI.h" "$BUILD/headers/"
cp "$BUILD/gen/MonoCoreFFI.modulemap" "$BUILD/headers/module.modulemap"
cp "$BUILD/gen/MonochromeCore.swift" "$PKG/Sources/MonochromeCore/"
XCF="$(mktemp -d)/MonoCoreFFI.xcframework"
SIM=()
if [ -z "${DEVICE_ONLY:-}" ]; then
  lipo -create target/aarch64-apple-ios-sim/release/libmono_core.a target/x86_64-apple-ios/release/libmono_core.a -output "$BUILD/sim/libmono_core.a"
  SIM=(-library "$BUILD/sim/libmono_core.a" -headers "$BUILD/headers")
fi
xcodebuild -create-xcframework \
  -library target/aarch64-apple-ios/release/libmono_core.a -headers "$BUILD/headers" \
  ${SIM[@]+"${SIM[@]}"} \
  -output "$XCF"
cp -R "$XCF" "$PKG/"
