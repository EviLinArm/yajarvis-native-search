#!/bin/sh
set -eu
version=${1:?usage: scripts/release.sh VERSION}
case "$version" in
  v*) tag=$version; version=${version#v} ;;
  *) tag=v$version ;;
esac
repo=${GITHUB_REPOSITORY:-an2arch/yajarvis-native-search}
actual=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' plugin.json)
[ "$actual" = "$version" ] || { echo "plugin.json is $actual, requested $version" >&2; exit 1; }
./build-release.sh
asset=dist/jarvis-plugin-arm64.zip
if gh release view "$tag" --repo "$repo" >/dev/null 2>&1; then
  gh release upload "$tag" "$asset" --repo "$repo" --clobber
else
  gh release create "$tag" "$asset" --repo "$repo" --title "$tag" --generate-notes
fi
