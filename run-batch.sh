#!/bin/sh
# Multi-seed Auto playtests (native): ./run-batch.sh [seeds=10] [band=1]
# Band 0 soft, 1 moderate, 2 harsh. GNATMAKE picks the compiler.
set -e
cd "$(dirname "$0")"
if [ -n "${GNATMAKE:-}" ]; then GM=$GNATMAKE
elif command -v gnatmake >/dev/null 2>&1; then GM=gnatmake
else echo "gnatmake not found; set GNATMAKE" >&2; exit 1; fi
mkdir -p obj/batch
$GM -q -gnat2022 -gnata -gnatwa -gnatwe -O2 -D obj/batch -Isrc -Isrc/wasm tests/batch.adb -o obj/batch/batch -bargs -static
./obj/batch/batch "${1:-10}" "${2:-1}"
