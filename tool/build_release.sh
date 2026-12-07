#!/usr/bin/env bash
# Builds the smara-verify binary for the host platform and packages it with
# README.md and LICENSE into dist/ (docs/release.md).
#
#   tool/build_release.sh <target>   e.g. linux-x64, macos-arm64, windows-x64
#
# Run it on a machine of that platform: `dart compile exe` builds for the
# host only. The archive name carries the version from pubspec.yaml.
set -euo pipefail

target="${1:?usage: tool/build_release.sh <target>}"
version=$(sed -n 's/^version: *//p' pubspec.yaml)
name="smara-verify-v${version}-${target}"
stage="dist/$name"

rm -rf dist
mkdir -p "$stage"
case "$target" in
  windows-*) exe="smara-verify.exe" ;;
  *) exe="smara-verify" ;;
esac
dart compile exe bin/smara_verify.dart -o "$stage/$exe"
cp README.md LICENSE "$stage/"

cd dist
case "$target" in
  windows-*)
    if command -v 7z >/dev/null 2>&1; then
      7z a -tzip "$name.zip" "$name" >/dev/null
    else
      powershell -NoProfile -Command "Compress-Archive -Path '$name' -DestinationPath '$name.zip'"
    fi ;;
  *) tar -czf "$name.tar.gz" "$name" ;;
esac
echo "built dist/$(ls "$name".* | head -1)"
