#!/bin/bash
set -eu
cd "$(dirname "$0")"
export CC_aarch64_unknown_linux_musl="$PWD/zig-cc"
export AR_aarch64_unknown_linux_musl=/usr/bin/ar
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER=rust-lld
export ZIG_GLOBAL_CACHE_DIR=/tmp/native-zig
cargo build --locked --release --target aarch64-unknown-linux-musl
cp target/aarch64-unknown-linux-musl/release/native-search plugin
zip -q -9 native-search.zip plugin.json plugin
