#!/bin/bash
set -eu
cd "$(dirname "$0")"
source scripts/arm64-env.sh
cargo build --locked --release --target aarch64-unknown-linux-musl
cp target/aarch64-unknown-linux-musl/release/native-search plugin
zip -q -9 native-search.zip plugin.json plugin
