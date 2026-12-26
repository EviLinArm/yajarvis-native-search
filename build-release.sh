#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p dist target/release-tools
source scripts/arm64-env.sh
cargo build --locked --release --target aarch64-unknown-linux-musl
python3 - <<'PY'
import json
import zipfile

manifest = json.load(open("plugin.json", encoding="utf-8"))
with zipfile.ZipFile("dist/jarvis-plugin-arm64.zip", "w", zipfile.ZIP_DEFLATED) as package:
    package.write("plugin.json")
    package.write("target/aarch64-unknown-linux-musl/release/native-search", manifest["main"])
PY
unzip -tq dist/jarvis-plugin-arm64.zip
