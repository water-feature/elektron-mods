#!/bin/sh
set -eu
cd "$(dirname "$0")"
export SDK="${SDK:?Set SDK}" ELEKLOADER_CROSS="${ELEKLOADER_CROSS:-m68k-elf-}"
out=${1:?Supply a new absolute output directory}
case "$out" in /*) ;; *) exit 2;; esac
mkdir "$out"
mkdir "$out/dt" "$out/dn"
build() {
    PYTHONPATH="$SDK" python3 -m elekloader.sdk.build "$1" --stock "$2" --out "$3"
}
build "$SDK/mods/core" "$DT" "$out/dt"
build slides/mod "$DT" "$out/dt"
build scenes/mod "$DT" "$out/dt"
build "$SDK/mods/core-dn1" "$DN" "$out/dn"
build "$SDK/mods/seq-events-dn1" "$DN" "$out/dn"
build slides/dn1 "$DN" "$out/dn"
sh slides/host-test.sh
python3 check.py "$out"
PYTHONPATH="$SDK" python3 verify.py "$out"
(cd "$out/assets" && shasum -a 256 *.elemod > ../SHA256SUMS && shasum -a 256 -c ../SHA256SUMS)
