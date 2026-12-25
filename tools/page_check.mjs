// Loads docs/app.js against a tiny fake DOM and the real wasm, starts a
// game, walks the @, opens every desk module, runs Auto years and both
// views. Fails on any thrown error. No browser needed.
import { readFileSync } from "node:fs";
const dir = process.argv[2] || "docs";
const els = {};
function el(id) {
  if (!els[id]) els[id] = { id, style: {}, innerHTML: "", textContent: "", value: id === "seed" ? "3" : id === "founder" ? "Toivo" : id === "band" ? "1" : id === "tool" ? "inspect" : "",
    classList: { _s: new Set(), add(c) { this._s.add(c); }, remove(c) { this._s.delete(c); }, toggle(c, v) { (v ?? !this._s.has(c)) ? this._s.add(c) : this._s.delete(c); }, contains(c) { return this._s.has(c); } },
    childNodes: [], clientWidth: 900, clientHeight: 600, width: 0, height: 0,
    addEventListener() {}, insertBefore(n) { this.childNodes.unshift(n); }, removeChild() { this.childNodes.pop(); }, get lastChild() { return null; }, get firstChild() { return null; },
    getBoundingClientRect() { return { left: 0, top: 0 }; }, getAttribute() { return null; }, insertAdjacentHTML(_, h) { throw new Error(h); }, click() {},
    getContext() { return new Proxy({}, { get: (t, k) => k in t ? t[k] : () => {}, set: (t, k, v) => { t[k] = v; return true; } }); } };
  return els[id];
}
globalThis.window = { devicePixelRatio: 1, addEventListener() {} };
globalThis.document = { getElementById: el, addEventListener() {}, querySelectorAll() { return []; }, createElement() { return el("x" + Math.random()); }, body: el("body") };
globalThis.performance = performance;
globalThis.fetch = async (u) => ({ ok: true, arrayBuffer: async () => readFileSync(dir + "/" + u), text: async () => readFileSync(dir + "/" + u, "utf8") });
const src = readFileSync(dir + "/app.js", "utf8") + "\n;globalThis.__t = { ui, move, interact, openDesk, drawDesk, toggleView, toggleLayer, endYear, refresh, H: function (i) { return H(i); }, W: function () { return W; }, boot, runFn, toggleZones, drawDiag };";
let started = false;
(0, eval)(src.replace(/boot\(\)\.catch[\s\S]*$/, "") + "\n;globalThis.__t = { ui, move, interact, openDesk, drawDesk, toggleView, toggleLayer, endYear, refresh, H: function (i) { return H(i); }, W: function () { return W; }, boot, runFn, toggleZones, drawDiag };");
const t = globalThis.__t;
await t.boot();
if (process.env.DUMP) { console.log(els.term.innerHTML.replace(/<[^>]+>/g, "").replace(/&quot;/g, '"').replace(/&amp;/g, "&").split("\n").slice(0, 40).map(l => l.slice(0, 84)).join("\n")); console.log(els.status.textContent); console.log(els.hud.innerHTML.replace(/<[^>]+>/g, "")); }
if (!/Quarter: NW \u00b7 Residential/.test(els.status.textContent)) throw new Error("Underfoot does not name the quarter: " + els.status.textContent);
if (!/NW \u00b7 Residential/.test(els.zlbl.innerHTML)) throw new Error("no quarter label on the terminal view");
const strip = (s) => s.replace(/<[^>]+>/g, "");
if (!/Milk <b>/.test(els.hud.innerHTML) || !/Eggs <b>/.test(els.hud.innerHTML)) throw new Error("HUD shows no milk and eggs");
t.move(0, -1); t.move(0, -1); t.move(0, -1);
if (!/Equipment Room \(floor\)/.test(els.status.textContent)) throw new Error("the @ did not get into the Equipment Room: " + els.status.textContent);
t.move(0, -1); t.move(1, -1);
if (!/Bronze Spade/.test(els.hud.innerHTML)) throw new Error("the tool rack gave no gear: " + strip(els.hud.innerHTML));
t.move(-1, 0); t.move(-1, 0); t.move(-1, 0); t.move(-1, 0);
if (!/Homestead interior/.test(els.status.textContent)) throw new Error("the @ did not get inside the homestead: " + els.status.textContent);
t.move(-1, 0);
const greet = els.selection.innerHTML;
if (!/Wife/.test(greet)) throw new Error("bumping the wife did not greet her: " + greet);
t.openDesk(7);
if (!/Toivo/.test(els.deskMod.innerHTML)) throw new Error("the Family Ledger does not show Toivo");
if (!/Toivo/.test(els.status.textContent)) throw new Error("Underfoot does not name Toivo");
const term = strip(els.term.innerHTML);
if (!/[wc]/.test(term) || !/#/.test(term) || !/g/.test(term) || !/d/.test(term) || !/&amp;|&/.test(term)) throw new Error("family, walls, animals or tool rack missing in the terminal view");
if (!/Ledger entries/.test(els.deskMod.innerHTML) || !/\u265b/.test(els.deskMod.innerHTML) || !/<svg/.test(els.deskMod.innerHTML)) throw new Error("ledger entries lack coat of arms and rank");
t.move(1, 0); t.move(1, 0); t.move(1, 0); t.move(1, 0); t.move(1, 0); t.move(1, 0); t.move(1, 0);
if (!/Barn interior/.test(els.status.textContent)) throw new Error("the @ did not get into the Barn: " + els.status.textContent);
t.move(1, -1);
if (t.H(51) !== 10 && t.H(51) !== 20) throw new Error("tending the goats did nothing");
t.openDesk(4); if (!/Barn \u00b7 milk and eggs/.test(els.deskMod.innerHTML)) throw new Error("Granary Steward shows no barn");
t.interact();
for (let m = 1; m <= 7; m++) { t.openDesk(m); }
t.openDesk(1);
if (!/4-Quarter Zoning/.test(els.deskMod.innerHTML) || !/SW \u00b7 Irrigation/.test(els.deskMod.innerHTML)) throw new Error("the desk has no zoning grid");
t.runFn("zone:1:1");
if (!/NE \u00b7 Irrigation/.test(els.deskMod.innerHTML) || t.W().sh_zone_get(1) !== 1) throw new Error("rezoning NE from the desk failed");
t.runFn("zone:1:3");
t.ui.diag = true; t.drawDiag(); t.ui.diag = false;
if (!/SW \(x 0-41, y 42-83\) Irrigation/.test(els.diag.textContent)) throw new Error("F9 has no quarter lines: " + els.diag.textContent);
if (!/Residential Rooms/.test(els.deskMod.innerHTML) || !/Quick-build Sleep Chamber/.test(els.deskMod.innerHTML)) throw new Error("Head of Household desk has no Residential Rooms cards");
const g0 = t.W().sh_sync() && t.H(43);
for (const k of [15, 16, 17, 18]) t.runFn("qb:" + k);
if (!(t.H(43) <= g0 - 750)) throw new Error("quick-build did not order the four rooms (grain " + g0 + " -> " + t.H(43) + ")");
if (t.W().sh_suggest_site(15) < 0) throw new Error("no second Sleep Chamber site");
if (t.W().sh_place(15, 30, 70) !== -19) throw new Error("a Sleep Chamber was not refused in the Irrigation quarter");
if (!/Residential Rooms/.test(els.diag.textContent) && (t.ui.diag = true, t.drawDiag(), t.ui.diag = false, !/Residential Rooms/.test(els.diag.textContent))) throw new Error("F9 has no Residential Rooms summary");
if (!/Morale <b>/.test(els.hud.innerHTML)) throw new Error("HUD shows no morale");
t.toggleZones(); t.refresh(); if (els.zlbl.innerHTML) throw new Error("zone labels stay on when toggled off"); t.toggleZones();
t.toggleView(); t.refresh(); t.toggleLayer(); t.refresh(); t.toggleView();
t.endYear();
for (let y = 0; y < 30 && !t.H(1); y++) { t.W().sh_auto_year(0x5EED ^ 3); t.refresh(); }
for (let m = 1; m <= 7; m++) { t.openDesk(m); }
t.openDesk(1);
if (!/Shared Toilets<\/b><div>active/.test(els.deskMod.innerHTML) || !/Shared Dining<\/b><div>active/.test(els.deskMod.innerHTML)) throw new Error("room bonuses not active on the desk: " + strip(els.deskMod.innerHTML).slice(0, 400));
t.openDesk(7);
const chambers = /Sleep Chamber #1/.test(els.deskMod.innerHTML);
t.toggleView(); t.refresh(); t.toggleView(); t.refresh();
console.log("page ok: courtyard rooms quick-built from the desk (bonuses active" + (chambers ? ", ledger shows Sleep Chamber #1" : "") + "); founder Toivo, quarters labelled and rezoned from the desk; walked the compound (Equipment Room, tool rack, homestead, wife, Barn, goats); ledger stamped with coat of arms and rank; year " + t.H(0) + ", " + t.H(38) + " at home, desk modules and both views drew without error");
