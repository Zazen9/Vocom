#!/usr/bin/env bash
# Test the installed layout and the source archive used for Fedora builds.
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
version=$(sed -n 's/^pkgver=//p' PKGBUILD)
make DESTDIR="$work/stage" PREFIX=/usr install
root=$work/stage/usr
test -x "$root/lib/vocum/vocum-engine"
"$root/bin/vocum" --version | grep -F "$version"
for file in COPYING.GPL-3.0 COPYING.LGPL-3.0 ACCORDANCE-LICENSE SILERO-LICENSE; do
    test -s "$root/share/licenses/vocum/$file"
done
compgen -G "$root/share/doc/vocum/RELEASE_NOTES_*.md" >/dev/null
./packaging/rpm/build.sh --source-only --output "$work"
tar -xzf "$work/vocum-$version.tar.gz" -C "$work"
cd "$work/vocum-$version"
for file in COPYING.GPL-3.0 COPYING.LGPL-3.0 RELEASE_NOTES_*.md engine/speech-gate/silero.bin tests/echo.cpp tests/recordings.py; do
    test -s "$file"
done
