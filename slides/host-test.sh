#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
d=$(mktemp -d /tmp/slide-host.XXXXXX)
trap 'rm -f "$d/test_mode" "$d/test_slide" "$d/test_scene" "$d/test_indicators" "$d/test_combined" "$d/test_no_scenes" "$d/test_dn1" "$d/test_machines"; rmdir "$d"' EXIT
for check in test_mode test_slide test_scene test_indicators test_combined test_no_scenes test_dn1 test_machines; do
    cc -std=c11 -Wall -Wextra -Werror -I"$SDK" -I"$SDK/elekloader/sdk/include" \
        "slides/$check.c" -o "$d/$check"
    "$d/$check"
    echo "$check passed"
done
