#!/usr/bin/env bash
# Test the installed layout and the source archive used for Fedora builds.
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
version=$(sed -n 's/^pkgver=//p' PKGBUILD)
make DESTDIR="$work/stage" PREFIX=/usr install
root=$work/stage/usr
test -x "$root/lib/vocom/vocom-engine"
"$root/bin/vocom" --version | grep -Fx "Vocom $version"
grep -Fx 'Exec=vocom' "$root/share/applications/vocom.desktop"
test -s "$root/share/icons/hicolor/scalable/apps/vocom.svg"
for image in vocom-header preview preview-systemtray preview-themes; do
    test -s "$root/share/doc/vocom/resources/$image.png"
done
for file in COPYING.GPL-3.0 COPYING.LGPL-3.0 ACCORDANCE-LICENSE SILERO-LICENSE; do
    test -s "$root/share/licenses/vocom/$file"
done
compgen -G "$root/share/doc/vocom/RELEASE_NOTES_*.md" >/dev/null
./packaging/rpm/build.sh --source-only --output "$work"
tar -xzf "$work/vocom-$version.tar.gz" -C "$work"
cd "$work/vocom-$version"
for file in COPYING.GPL-3.0 COPYING.LGPL-3.0 RELEASE_NOTES_*.md engine/speech-gate/silero.bin tests/echo.cpp tests/recordings.py; do
    test -s "$file"
done
