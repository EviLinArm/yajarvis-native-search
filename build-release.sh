#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p dist target/release-tools
cat > target/release-tools/cc <<'CC'
#!/bin/bash
args=()
for arg in "$@"; do
    case "$arg" in
        --target=aarch64-unknown-linux-musl) arg=--target=aarch64-linux-musl ;;
    esac
    args+=("$arg")
done
# The target name used by Cargo is not a valid Zig target spelling.
exec "${ZIG:-zig}" cc -target aarch64-linux-musl "${args[@]}"
CC
chmod +x target/release-tools/cc
export CC_aarch64_unknown_linux_musl="$PWD/target/release-tools/cc"
export AR_aarch64_unknown_linux_musl=ar
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER=rust-lld
export ZIG_GLOBAL_CACHE_DIR=${ZIG_GLOBAL_CACHE_DIR:-/tmp/native-zig}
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
