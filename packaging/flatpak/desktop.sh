#!/bin/sh
set -eu
prefix=$1
id=com.iruixos.Vocom
apps="$prefix/share/applications"
icons="$prefix/share/icons/hicolor"
sed "s/^Icon=vocom$/Icon=$id/" "$apps/vocom.desktop" > "$apps/$id.desktop"
rm "$apps/vocom.desktop"
mv "$icons/scalable/apps/vocom.svg" "$icons/scalable/apps/$id.svg"
install -Dm644 resources/vocom-icon.png "$icons/512x512/apps/$id.png"
install -Dm644 "packaging/flatpak/$id.metainfo.xml" "$prefix/share/metainfo/$id.metainfo.xml"
