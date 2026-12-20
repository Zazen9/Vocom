#!/usr/bin/env bash
set -euo pipefail

project=$(cd "$(dirname "$0")/../.." && pwd)
id=com.iruixos.Vocom
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
output=${1:-"$project/Vocom-1.1.0-x86_64.flatpak"}
flatpak-builder --arch=x86_64 --default-branch=stable --disable-rofiles-fuse \
    --install-deps-from=flathub --state-dir="$work/state" --repo="$work/repo" \
    "$work/build" "$project/packaging/flatpak/$id.json"
flatpak build-bundle --arch=x86_64 --runtime-repo=https://flathub.org/repo/flathub.flatpakrepo \
    "$work/repo" "$work/Vocom.flatpak" "$id" stable
mv -- "$work/Vocom.flatpak" "$output"
