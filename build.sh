#!/bin/sh
# Builds the Plain Ada core to WebAssembly with AdaWebPack and -gnatp:
# docs/smallholding.wasm, plus docs/version.txt with the build stamp
# vMAJOR.MINOR bYYYYMMDD-HHMM <short-sha>[+] (Berlin time; + when tracked
# sources differ from HEAD). Never downloads a toolchain.
set -e
cd "$(dirname "$0")"
ADAWEBPACK=${ADAWEBPACK:-$HOME/toolchains/adawebpack-24}
CC=$ADAWEBPACK/usr/bin/llvm-gcc
RTS=$ADAWEBPACK/usr/lib/rts-native
[ -x "$CC" ] || { echo "AdaWebPack not found at $ADAWEBPACK (set ADAWEBPACK)" >&2; exit 1; }
LD=$(command -v wasm-ld || ls /workspace/bin/wasm-ld /usr/bin/wasm-ld-* 2>/dev/null | tail -1 || true)
[ -n "$LD" ] || { echo "wasm-ld not found (install the lld package)" >&2; exit 1; }
export LD_LIBRARY_PATH="$ADAWEBPACK/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
OUT=${OUT_DIR:-docs}
rm -rf obj/wasm
mkdir -p obj/wasm "$OUT"
cd obj/wasm
FLAGS="-c --target=wasm32 -O2 -gnat2022 -gnatwa -gnatwe -gnatw.X -gnatp --RTS=$RTS -I../../src -I../../src/wasm -I../../src/wasm-only"
for F in ../../src/*.ads ../../src/wasm/*.ads ../../src/wasm-only/*.ads; do
  B=${F%.ads}
  if [ -f "$B.adb" ]; then F="$B.adb"; fi
  "$CC" $FLAGS "$F"
done
ar x "$RTS/adalib/libgnat.a" s-memcop.o s-memmov.o s-memset.o s-memcom.o
set --
for E in $(sed -n 's/.*External_Name => "\([a-z_]*\)".*/\1/p' ../../src/wasm/smallholding-wasm_api.ads); do
  set -- "$@" "--export=$E"
done
"$LD" --no-entry --allow-undefined --strip-all "$@" --export=__gnat_last_chance_handler \
  -z stack-size=1048576 --initial-memory=16777216 -o smallholding.wasm ./*.o
cd ../..
# Every Ada symbol must be linked in: the only imports allowed are the
# page's abort hook and the runtime's exception printer.
node -e 'const m = new WebAssembly.Module(require("fs").readFileSync(process.argv[1]));
  const bad = WebAssembly.Module.imports(m).filter((i) => !["sh_abort", "__gnat_put_exception"].includes(i.name));
  if (bad.length) { console.error("unexpected wasm imports:", bad.map((i) => i.name).join(" ")); process.exit(1); }' obj/wasm/smallholding.wasm
cp obj/wasm/smallholding.wasm "$OUT/smallholding.wasm"
MAJOR=$(sed -n 's/.*Version_Major : constant := \([0-9]*\);.*/\1/p' src/smallholding.ads)
MINOR=$(sed -n 's/.*Version_Minor : constant := \([0-9]*\);.*/\1/p' src/smallholding.ads)
PATCH=$(sed -n 's/.*Version_Patch : constant := \([0-9]*\);.*/\1/p' src/smallholding.ads)
BUILD=$(sed -n 's/.*Version_Build : constant := \([0-9]*\);.*/\1/p' src/smallholding.ads)
SHA=$(git rev-parse --short=7 HEAD 2>/dev/null || echo nogit)
DIRTY=""
if [ "$SHA" != nogit ] && [ -n "$(git status --porcelain --untracked-files=no -- . ':!docs/smallholding.wasm' ':!docs/version.txt')" ]; then
  DIRTY="+"
fi
VER="$MAJOR.$MINOR.${PATCH:-0}"
if [ -n "$BUILD" ] && [ "$BUILD" != 0 ]; then VER="$VER.$BUILD"; fi
STAMP="v$VER b$(TZ=Europe/Berlin date +%Y%m%d-%H%M) $SHA$DIRTY"
printf '%s\n' "$STAMP" > "$OUT/version.txt"
echo "wasm ok: $OUT/smallholding.wasm ($(wc -c < "$OUT/smallholding.wasm") bytes) $STAMP"
