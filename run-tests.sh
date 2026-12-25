#!/bin/sh
# The one entry point: native build with -gnat2022 -gnata -gnatwa -gnatwe
# and a static runtime, unit and Auto smoke tests, native vs wasm state
# hash match, a headless page check, and the clean-repo check. The exit
# code is the verdict. GNATMAKE picks the compiler, e.g.
#   GNATMAKE=/workspace/gnat123/bin/gnatmake ./run-tests.sh
# SKIP_WASM=1 skips the wasm build (for a machine without AdaWebPack).
set -e
cd "$(dirname "$0")"
if [ -n "${GNATMAKE:-}" ]; then GM=$GNATMAKE
elif command -v gnatmake >/dev/null 2>&1; then GM=gnatmake
else echo "gnatmake not found; set GNATMAKE" >&2; exit 1; fi
echo "compiler: $($GM --version | head -1)"
rm -rf obj/native
mkdir -p obj/native
$GM -q -gnat2022 -gnata -gnatwa -gnatwe -O1 -D obj/native -Isrc -Isrc/wasm \
  tests/smoke.adb -o obj/native/smoke -bargs -static
./obj/native/smoke unit
./obj/native/smoke auto
./obj/native/smoke hash > obj/native-hash.txt
echo "hash: $(grep -c '^H ' obj/native-hash.txt) state hashes over 5 seeds"
if [ "${SKIP_WASM:-0}" = 1 ]; then
  echo "wasm skipped (SKIP_WASM=1): no native vs wasm comparison in this run"
else
  OUT_DIR=obj/page ./build.sh > /dev/null
  cp docs/index.html docs/app.js obj/page/
  for P in obj/page docs; do
    node tools/wasm_check.mjs $P/smallholding.wasm > obj/wasm-hash.txt
    if ! cmp -s obj/native-hash.txt obj/wasm-hash.txt; then
      echo "native and wasm ($P) hashes differ (rebuild docs with ./build.sh):" >&2
      diff obj/native-hash.txt obj/wasm-hash.txt | head -6 >&2
      exit 1
    fi
  done
  echo "wasm hash ok: $(wc -l < obj/wasm-hash.txt | tr -d ' ') lines identical to native (fresh build and committed docs/smallholding.wasm)"
  node tools/page_check.mjs docs
fi
node tools/check_clean.mjs
echo "smoke ok"
