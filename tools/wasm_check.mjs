// Replays tests/smoke.adb "hash" mode against the wasm build and prints
// the same lines, so run-tests.sh can compare native and wasm byte for byte.
import { readFileSync } from "node:fs";

const file = process.argv[2] || "docs/smallholding.wasm";
const env = {
  sh_abort: (line) => { throw new Error("Ada run-time check failed at line " + line); },
  __gnat_put_exception: () => {},
};
const { instance } = await WebAssembly.instantiate(readFileSync(file), { env });
const w = instance.exports;
const hex = (v) => (v >>> 0).toString(16).padStart(8, "0");
const seeds = [1, 7919, 2147483647, 42, 0];
const out = [];
const line = (s) => out.push(`H ${hex(s)} ${w.sh_year()} ${hex(w.sh_hash_hi())}${hex(w.sh_hash_lo())} ${w.sh_ended()}`);
for (const s of seeds) {
  w.sh_new(s, 1);
  w.sh_plan_canal(5, 7, 51, 19, 51, 0);
  w.sh_plant(7, 34, 8, 35, 3);
  w.sh_set_ration(45);
  w.sh_set_gangs(1);
  w.sh_borrow(500);
  w.move_player(1, 0);
  w.move_player(0, 1);
  w.interact();
  line(s);
  w.sh_end_year();
  line(s);
  for (let y = 2; y <= 40; y++) {
    w.sh_auto_year((s ^ 0x5eed) >>> 0);
    if ([5, 10, 15, 20, 30, 40].includes(y)) line(s);
  }
  w.sh_sync();
  out.push(`S ${hex(s)} ${w.sh_text(2, 0)} ${w.sh_cue_count()}`);
}
w.sh_founder_clear();
for (const b of new TextEncoder().encode("Toivo")) w.sh_founder_char(b);
w.sh_new(42, 1);
w.sh_founder_clear();
for (let i = 0; i < 3; i++) w.move_player(-1, 0);
w.move_player(-1, 0);
w.interact();
line(0x70110);
for (let y = 1; y <= 20; y++) w.sh_auto_year(0x70110);
line(0x70110);
w.sh_sync();
const full = w.sh_text(2, 0);
out.push(`T ${full} ${w.sh_text(3, 64)}`);
w.sh_new(11, 1);
for (const [dx, dy] of [[0, -1], [0, -1], [0, -1], [0, -1], [1, -1]]) w.move_player(dx, dy);
w.interact();
for (const [dx, dy] of [[1, 0], [1, 0], [1, 0], [1, 0], [1, -1]]) w.move_player(dx, dy);
line(0xba44);
w.sh_end_year();
line(0xba44);
w.sh_sync();
out.push(`B ${w.sh_text(6, 1)} ${w.sh_text(6, 2)} ${w.sh_text(0, 0)}`);
w.sh_new(7, 1);
w.sh_zone_set(1, 1);
w.sh_zone_set(3, 4);
w.sh_reclaim(44, 10, 47, 13);
w.sh_place(2, 50, 60);
line(0x20e5);
for (let y = 1; y <= 15; y++) w.sh_auto_year(0x20e5);
line(0x20e5);
w.sh_sync();
out.push(`Z ${w.sh_text(5, 0)} ${w.sh_quarter_stat(2, 1)} ${w.sh_quarter_stat(1, 3)} ${w.sh_zone_get(3)}`);
w.sh_new(13, 1);
for (let k = 15; k <= 18; k++) {
  const s = w.sh_suggest_site(k);
  const r = w.sh_place(k, ((s % 256) + 256) % 256, Math.trunc(s / 256));
  out.push(`R ${k} ${s} ${r}`);
}
line(0xc0a7);
for (let y = 1; y <= 12; y++) w.sh_auto_year(0xc0a7);
line(0xc0a7);
w.sh_sync();
out.push(`C ${w.sh_text(5, 0)} ${w.sh_text(2, 0)}`);
console.log(out.join("\n"));
