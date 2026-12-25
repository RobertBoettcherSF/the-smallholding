// Clean-repo check: no banned name in any tracked file or commit message
// (kept as SHA-256 hashes, so this file does not contain the names), and
// no private source file or reference binary tracked.
import { execSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";

const hash = (s) => createHash("sha256").update(s).digest("hex");
const WORDS = new Set(["a1026644661bfbd1920d42731e141dedde0a1dad1100fcd0654eecbbbae8f794","a311663f82b928282e8b587e5c97d0d105d4df54d08296d44ff3bd813ffbc270","56ddfc1fd84cceddc9c385b7d7d0768b35577182c9d4b62d4a556c6c9afe42d0","6e5d1771fd17d5d2601ab69f734acc08446f7d386aae2d9267ba295a35d4122f","2e75c3867aa508a01cc6b6c2e3f8aa29ee747605963bb901a0b69fe52e334112"]);
const PHRASES = new Set(["dee157cee8dd9e04fb19c1cba451d3e95b065dc4ca9436d3eac98792ccd725c2","924e11e3bf86e3e3d0ec13e85b4d9b75b4077a154db78140b2f222389d415ec3","1a141af6619c220dd7fb012ad867449ee4d1b0a5c69250ddaf62e7f2aa7e1253","7890d3b7ef362cc73c7d9e64138834c5834e4095769ddac05ae9abd5ebd3ad68","9ad48757c3ed0f3da91298db29f3715b1f0e3bf72510ae9de4b0abbc240b4d82"]);
const PRIVATE = [/(^|\/)SOURCES[^/]*\.md$/i, /\.swf$/i, /(^|\/)reference\//];

function scan(label, text) {
  let bad = 0;
  text.split("\n").forEach((line, i) => {
    const w = line.match(/[A-Za-z0-9']+/g) || [];
    const lw = w.map((x) => x.toLowerCase());
    for (let a = 0; a < w.length; a++) {
      if (WORDS.has(hash(w[a])) || WORDS.has(hash(lw[a]))) { console.error(label + ":" + (i + 1) + ": banned word"); bad++; }
      for (let n = 2; n <= 4 && a + n <= lw.length; n++) {
        if (PHRASES.has(hash(lw.slice(a, a + n).join(" ")))) { console.error(label + ":" + (i + 1) + ": banned phrase"); bad++; }
      }
    }
  });
  return bad;
}

const files = execSync("git ls-files", { encoding: "utf8" }).split("\n").filter(Boolean);
let bad = 0;
for (const f of files) {
  if (PRIVATE.some((re) => re.test(f))) { console.error(f + ": private file must not be tracked"); bad++; continue; }
  if (/\.wasm$/.test(f)) continue;
  bad += scan(f, readFileSync(f, "utf8"));
}
let log = "";
try { log = execSync("git log --format=%B%n----", { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }); } catch { log = ""; }
bad += scan("commit messages", log);
if (bad) process.exit(1);
console.log("clean ok: " + files.length + " tracked files and the commit messages; no banned names, no private sources");
