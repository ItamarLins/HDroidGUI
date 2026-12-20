#!/usr/bin/env bash
set -euo pipefail
project=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
flags=()
if [[ -n ${LETO_LIBRARY:-} ]]; then
    [[ -f "$LETO_LIBRARY" ]] || { echo "LETO_LIBRARY inexistente" >&2; exit 1; }
    flags+=(-dHDROID_LETO "$LETO_LIBRARY")
elif [[ -n ${HD_TEST_LETO:-} ]]; then
    echo "Defina LETO_LIBRARY para testar o servidor." >&2
    exit 1
fi
hbmk2 "$project/tests/database_check.prg" "$project/src/prg/hd-dbcheck.prg" \
    "$project/src/prg/hdlocale.prg" "${flags[@]}" -gtstd -quiet "-o$work/check"
"$work/check"
