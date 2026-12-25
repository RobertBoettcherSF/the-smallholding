// The Smallholding - page bridge. All simulation is Plain Ada compiled to
// WebAssembly; this file only calls integer exports, reads the flat state
// view and draws it (terminal and isometric), and plays sound cues.
"use strict";
var W = null, MEM = null, V = null, OFF = [];
var SIZE = 84;
var NAMES = [""];
var LINES = [];
var ui = { view: "term", layer: "hold", zoom: 2, panX: 0, panY: 0, follow: true,
  tool: "inspect", pick: null, sel: null, desk: false, mod: 1, auto: false, autoT: 0,
  sound: false, diag: false, lastErr: "", shownY15: false, shownEnd: false, hover: null,
  isoZoom: 1, isoOX: 0, isoOY: 0, frameMs: 0, zones: true };

var TERR = ["River", "Levee", "Alluvium", "Marsh", "Salt flat", "Steppe"];
var TIER = ["none", "Primary canal", "Secondary canal", "Tertiary canal", "Field canal", "Drain"];
var CROP = ["fallow", "Barley", "Emmer", "Millet", "Sesame", "Date palm"];
var STRUCT = ["", "Brick-lined well", "Shaduf", "Homestead", "Granary", "Brewery", "Sheepfold",
  "Tablet House", "Foreman's Yard", "Canal Gatehouse", "Council Hall", "Food Dispenser", "Waste Disposal", "Equipment Room", "Barn",
  "Sleep Chamber", "Shared Dining Hall", "Shared Toilets / Washroom", "Shared Prayer Room"];
var SGLYPH = ["", "O", "L", "#", "g", "b", "s", "t", "y", "c", "C", "F", "X", "#", "#", "#", "#", "#", "#"];
// Residential courtyard rooms (kinds 15..18): fixture glyph and colour.
var ROOMFIX = { 15: ["=", "#e8c8ff"], 16: ["\u03c0", "#ffd27a"], 17: ["o", "#8fd8ff"], 18: ["*", "#fff1a8"] };
function chamberNo(id) { var n = 0; for (var k = 1; k <= id && k <= nStructs(); k++) { var s = struct(k); if (s.used && s.k === 15) n++; } return n; }
function roomName(id) { var s = struct(id); return s.k === 15 ? "Sleep Chamber #" + chamberNo(id) : STRUCT[s.k]; }
function roomCount(k) { var n = 0; for (var i = 1; i <= nStructs(); i++) { var s = struct(i); if (s.used && s.done && s.k === k) n++; } return n; }
function sleepers(id) { var a = []; for (var p = 1; p <= nPeople(); p++) { var r = person(p); if (r.st === 1 && r.loc === 4 && r.locRef === id) a.push(nm(r.name)); } return a; }
var GOOD = ["Barley (L)", "Emmer (L)", "Millet (L)", "Sesame seed (L)", "Sesame oil (L)", "Wool", "Beer (L)",
  "Dates (L)", "Garden produce (L)", "Silver", "Milk (L)", "Eggs"];
var GEAR = ["Hands free", "Bronze Spade", "Milk Pail", "Sickle"];
var RANK = ["\u265b", "\u25c6", "\u2665", "\u2022"];
var RANKT = ["Head of Household", "Officeholder", "Spouse of the Head", "Heir, child or kin"];
function rankBadge(k) { return '<span class="rank r' + k + '" title="' + RANKT[k] + '">' + RANK[k] + "</span>"; }
function stamp(k) { return '<span class="stamp">' + coat(11) + rankBadge(k) + "</span>"; }
var OFFICE = ["", "Head of Household", "Canal Overseer (gugallu)", "Gang Foreman (ugula)",
  "Granary Steward", "Scribe (dub-sar)", "City Steward"];
var WORK = ["Dig canal", "Build", "Fit Head-Gate", "Fit gated distributor", "Fit regulator",
  "Desilt", "Repair embankment", "Reclaim land"];
var GATE = ["Shut", "Part", "Open"];
var REG = ["Pass", "Raise head", "Deflect", "Drain canal"];
var RIVER = ["Drought", "Low", "Normal", "High", "Destructive"];
var REL = ["Founder", "Parent of founder", "Married in", "Child", "Grandchild", "Descendant"];
var CAUSE = ["-", "old age", "illness", "injury at earthworks", "childbirth", "hunger"];
var EVENT = ["Flood breach", "Drought year", "Silt choke", "Locusts", "Upstream dispute",
  "Creditor call", "Raid", "Epidemic"];
var END = ["still running", "no one left to hold the Head of Household",
  "the household starved for three years running", "debt bondage: the creditors took the holding",
  "the year-150 cap was reached", "retired as a city-state hub"];
var ERR = { "-1": "outside the holding", "-2": "a canal must run straight or diagonally", "-3": "that ground is occupied",
  "-4": "you cannot build in the river", "-5": "that canal must join its parent", "-6": "the water cannot reach that height",
  "-7": "no room left in the records", "-8": "unknown order", "-9": "that office is not unlocked yet",
  "-10": "that person cannot take the office", "-11": "the holding has ended", "-12": "not enough grain",
  "-13": "the creditors refuse more credit", "-14": "that work is not finished", "-15": "it must be next to a canal",
  "-16": "the wrong canal tier for that", "-17": "already fitted",
  "-18": "the mudbrick wall blocks the way",
  "-19": "that quarter's zone does not allow it (Residential: houses and buildings; Irrigation: canals, plots, wells, shaduf, Canal Gatehouse; Pasture: sheepfolds, wells; Reclamation: canals, plots, wells; Reserve: nothing new). Change a quarter's zone at the Office Desk, Head of Household" };
// ---- the four 42 x 42 quarters (zones live in the Ada state) ----------
var HALF = 42, QN = ["NW", "NE", "SW", "SE"];
var ZONE = ["Residential", "Irrigation", "Pasture", "Reclamation", "Reserve"];
var ZCOL = ["#f0c27a", "#6cc4ff", "#9ad67f", "#e3a8ff", "#b8b0a0"];
var QSTAT = ["tiles", "irrigated", "planted", "plots", "buildings", "avg salinity", "salt flats", "marshes", "canal tiles"];
var QRANGE = ["x 0\u201341, y 0\u201341", "x 42\u201383, y 0\u201341", "x 0\u201341, y 42\u201383", "x 42\u201383, y 42\u201383"];
function quarterOf(x, y) { return (y >= HALF ? 2 : 0) + (x >= HALF ? 1 : 0); }
function zoneOf(q) { return V[OFF[14] + q * 10]; }
function qstat(q, k) { return V[OFF[14] + q * 10 + 1 + k]; }
function quarterLabel(q) { return QN[q] + " \u00b7 " + ZONE[zoneOf(q)]; }
var HOME = ["", "Mudbrick wall", "Door", "Homestead interior (floor)", "Equipment Room (floor)", "Barn interior (floor)", "Tool rack", "Room interior"];
function kinLabel(r) {
  var f = r.female;
  switch (r.kin) {
    case 0: return "Head of Household (you)";
    case 1: return f ? "Wife" : "Husband";
    case 2: return r.age < 2 ? (f ? "Baby daughter" : "Baby son") : (f ? "Daughter" : "Son");
    case 3: return f ? "Mother" : "Father";
    case 4: return f ? "Granddaughter" : "Grandson";
    case 5: return f ? "Sister" : "Brother";
    case 6: return f ? "Daughter-in-law" : "Son-in-law";
  }
  return f ? "Kinswoman" : "Kinsman";
}
function greeting(r) {
  var n = (r.id * 7 + (V ? H(0) : 0)) % 3;
  if (r.health < 40) return ["is unwell and resting on a reed mat.", "coughs, but smiles at you.", "asks for a little more bread."][n];
  if (r.kin === 1) return ["smiles and asks how the canals are faring.", "has bread baking in the oven.", "says the children were good today."][n];
  if (r.kin === 2 && r.age < 6) return ["tugs at your sleeve and laughs.", "shows you a clay figure they made.", "is chasing a goat round the courtyard."][n];
  if (r.kin === 2 && r.age < 16) return ["is helping with the chores.", "is practising signs for the tablet house.", "asks when they may dig with the gangs."][n];
  if (r.kin === 3) return ["tells you about the great flood of their youth.", "blesses the harvest.", "reminds you to honour the gods of the river."][n];
  return ["greets you warmly.", "talks about the barley.", "asks after the water in the canals."][n];
}
function personLine(p) { var r = person(p); return nm(r.name) + ", " + kinLabel(r).toLowerCase() + ", age " + r.age + ", " + greeting(r); }
var peopleAt = {};
function buildPeople() {
  peopleAt = {};
  for (var p = 1; p <= nPeople(); p++) { var b = OFF[4] + (p - 1) * PER_W; if (V[b] === 1 && V[b + 24] > 0) peopleAt[V[b + 24] + "," + V[b + 25]] = p; }
}

function $(id) { return document.getElementById(id); }
function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }
function area(t) { return t + " tiles = " + (t / 36).toFixed(1) + " iku (" + (t / 648).toFixed(2) + " bur, " + (t / 100).toFixed(2) + " ha)"; }
function num(n) { return Number(n).toLocaleString("en-GB"); }

// ---- wasm ------------------------------------------------------------
function text(kind, arg) {
  var n = W.sh_text(kind, arg || 0);
  return new TextDecoder().decode(new Uint8Array(MEM.buffer, W.sh_text_ptr(), n));
}
function sync() {
  var n = W.sh_sync();
  V = new Int32Array(MEM.buffer, W.sh_view_ptr(), n);
}
function H(i) { return V[OFF[0] + i]; }
function T(x, y, w) { return V[OFF[1] + (y * SIZE + x) * 4 + w]; }
function tile(x, y) {
  var w0 = T(x, y, 0), w1 = T(x, y, 1), w2 = T(x, y, 2), w3 = T(x, y, 3);
  return { terr: w0 & 7, elev: (w0 >> 3) & 3, canal: (w0 >> 5) & 7, plot: (w0 >> 8) & 1, crop: (w0 >> 9) & 7,
    reclaim: (w0 >> 12) & 1, crew: (w0 >> 13) & 1, lifted: (w0 >> 15) & 1, logged: (w0 >> 16) & 1,
    sown: (w0 >> 18) & 1, compost: (w0 >> 19) & 1, command: (w0 >> 20) & 1,
    home: (w0 >> 21) & 7, doorOpen: (w0 >> 24) & 1, animal: (w0 >> 25) & 3, track: (w0 >> 27) & 1,
    water: w1 & 0xffff, need: w1 >>> 16, sal: w2 & 255, seg: (w2 >> 8) & 255, st: w2 >>> 16,
    yld: w3 & 0xffff, palm: w3 >>> 16 };
}
function seg(s) { var b = OFF[2] + (s - 1) * 20, a = V.subarray(b, b + 20);
  return { used: a[0], t: a[1], x0: a[2], y0: a[3], x1: a[4], y1: a[5], parent: a[6], done: a[7], gated: a[8], inlet: a[9],
    dist: a[10], share: a[11], hasReg: a[12], reg: a[13], outlets: a[14], silt: a[15], embank: a[16], flowIn: a[17],
    delivered: a[18], head: a[19] & 3 }; }
function nSegs() { return (OFF[3] - OFF[2]) / 20; }
function struct(s) { var b = OFF[3] + (s - 1) * 10, a = V.subarray(b, b + 10);
  return { used: a[0], k: a[1], x: a[2], y: a[3], fp: a[4], done: a[5], cond: a[6], fill: a[7], comp: a[8] }; }
function nStructs() { return (OFF[4] - OFF[3]) / 10; }
var PER_W = 30, CHRON_W = 6;
function person(p) { var b = OFF[4] + (p - 1) * PER_W, a = V.subarray(b, b + PER_W);
  return { id: p, st: a[0], name: a[1], female: a[2], age: a[3], health: a[4], rel: a[5], blood: a[6], house: a[7],
    spouse: a[8], married: a[9], office: a[10], loc: a[11], locRef: a[12], earnedYr: a[13], earned: a[14], spentYr: a[15],
    spent: a[16], heir: a[17], cause: a[18], died: a[19], gen: a[20], literate: a[21], outSpouse: a[22],
    outHouse: a[23] & 0xffff, head: a[23] >>> 16, px: a[24], py: a[25], kin: a[26], rank: a[28] }; }
function nPeople() { return (OFF[5] - OFF[4]) / PER_W; }
function house(h) { var b = OFF[5] + (h - 1) * 4; return { used: V[b], name: V[b + 1], emblem: V[b + 2], founded: V[b + 3] }; }
function nHouses() { return (OFF[6] - OFF[5]) / 4; }
function office(o) { var b = OFF[6] + (o - 1) * 10, a = V.subarray(b, b + 10);
  return { unlocked: a[0], holder: a[1], who: a[2], hiredName: a[3], hiredF: a[4], skill: a[5], loyalty: a[6], plan: a[7],
    years: a[8], built: a[9] }; }
function rep(l) { return V[OFF[7] + l]; }
function store(k) { return V[OFF[8] + k]; }
function work(w) { var b = OFF[9] + (w - 1) * 10, a = V.subarray(b, b + 10);
  return { used: a[0], k: a[1], ref: a[2], left: a[3], total: a[4], plan: a[5], ok: a[6],
    x0: a[7] & 255, y0: a[7] >> 8, x1: a[8] & 255, y1: a[8] >> 8 }; }
function nWorks() { return (OFF[10] - OFF[9]) / 10; }
function score(k) { return V[OFF[11] + k]; }
function nm(i) { return NAMES[i] || "?"; }
function pname(p) { return p > 0 ? nm(person(p).name) : "-"; }

function act(label, r) {
  if (r < 0) { ui.lastErr = label + ": " + (ERR[r] || ("error " + r)); say(ui.lastErr, true); }
  else if (label) say(label + (r > 0 ? " (no. " + r + ")" : ""));
  refresh();
  return r;
}
function say(s, bad) {
  var m = $("msg"); var d = document.createElement("div");
  d.textContent = "Year " + W.sh_year() + ": " + s; if (bad) d.className = "err";
  m.insertBefore(d, m.firstChild); while (m.childNodes.length > 8) m.removeChild(m.lastChild);
}

// ---- glyphs ----------------------------------------------------------
var special = {};
function buildSpecial() {
  special = {};
  for (var s = 1; s <= nSegs(); s++) {
    var g = seg(s); if (!g.used) continue;
    var k = g.x0 + "," + g.y0;
    if (g.gated) special[k] = g.t === 1 ? "H" : "G";
    else if (g.dist === 1) special[k] = "G";
    if (g.hasReg) {
      var dx = Math.sign(g.x1 - g.x0), dy = Math.sign(g.y1 - g.y0);
      special[(g.x0 + dx) + "," + (g.y0 + dy)] = "R";
    }
  }
  ui.pending = {};
  for (var w = 1; w <= nWorks(); w++) {
    var o = work(w); if (!o.used) continue;
    for (var x = Math.min(o.x0, o.x1); x <= Math.max(o.x0, o.x1); x++)
      for (var y = Math.min(o.y0, o.y1); y <= Math.max(o.y0, o.y1); y++) ui.pending[x + "," + y] = 1;
  }
}
function waterCol(t) {
  if (!t.need) return null;
  var f = Math.min(1, t.water / t.need);
  return f >= 0.8 ? "#7fd36a" : f >= 0.4 ? "#c9c35a" : "#c98a4a";
}
function glyph(x, y) {
  var px = H(26), py = H(27);
  if (x === px && y === py) return ["@", "#ffffff", "#7a5a00"];
  var t = tile(x, y), k = x + "," + y, bg = null;
  var fp = peopleAt[k];
  if (fp) { var fr = person(fp), fb = t.home >= 3 ? "#3a2616" : null;
    if (fr.kin === 1) return [fr.female ? "w" : "h", "#ff8fa3", fb];
    if (fr.kin === 2) return ["c", fr.female ? "#ffd23f" : "#5fe8ff", fb];
    if (fr.kin === 4) return ["c", "#a8f0ff", fb];
    return ["k", "#ffb070", fb]; }
  if (t.home === 1) return ["#", "#c9874a", "#4a2c18"];
  if (t.home === 2) return [t.doorOpen ? "/" : "+", "#ffcf7a", "#4a2c18"];
  if (t.home === 3) return [".", "#d9a066", "#3a2616"];
  if (t.animal === 1) return ["g", "#f6ead0", "#3a3018"];
  if (t.animal === 2) return ["d", "#f2c94c", "#3a3018"];
  if (t.home === 4) return [".", "#a9a9a0", "#2a2824"];
  if (t.home === 5) return [",", "#d8b85a", "#3a3018"];
  if (t.home === 6) return ["&", "#e0a050", "#2a2824"];
  if (t.home === 7) { var rs = struct(t.st), fx = ROOMFIX[rs.k] || [".", "#d9a066"];
    return x === rs.x + 1 && y === rs.y + 1 ? [fx[0], fx[1], "#33241a"] : [".", "#c9a27a", "#33241a"]; }
  var canalLayer = ui.layer === "canal";
  if (canalLayer && ui.pending[k]) bg = "#3a1840";
  if (t.st) { var s = struct(t.st); return [SGLYPH[s.k] || "#", s.done ? (s.k === 11 ? "#ffb347" : s.k === 12 ? "#b07cff" : s.k <= 2 ? "#6fc3ff" : "#e0c08a") : "#7a6a55", bg]; }
  if (t.track) return [":", "#c79a62", "#2e2418"];
  if (special[k]) return [special[k], special[k] === "H" ? "#ff6a5a" : special[k] === "R" ? "#ff9e3d" : "#ffd36a", bg];
  if (t.canal) {
    var sg = seg(t.seg), ch;
    if (t.canal === 1) ch = "=";
    else if (t.canal === 5) ch = "_";
    else ch = (sg.x0 === sg.x1) ? "|" : (sg.y0 === sg.y1 ? "-" : ((sg.x1 - sg.x0) * (sg.y1 - sg.y0) > 0 ? "\\" : "/"));
    var col = !sg.done ? "#5d6670" : canalLayer ? (sg.silt >= 60 ? "#ff5a4a" : sg.silt >= 30 ? "#ffb040" : "#4fe3ff") : (t.canal === 5 ? "#6b8fa8" : t.canal === 1 ? "#3fa9ff" : "#58c4ff");
    return [ch, col, bg];
  }
  if (t.terr === 0) return ["~", "#2f7fe0", "#071a33"];
  if (t.crew && canalLayer) return ["c", "#ff7ad9", bg];
  if (t.plot) {
    var wc = waterCol(t);
    if (t.crop === 5) return ["T", t.palm >= 4 ? "#4fbf5a" : "#8bd17a", bg];
    if (t.crop === 4) return ["%", canalLayer ? (wc || "#a58b5a") : "#e3c26a", bg];
    if (t.crop) return ['"', canalLayer ? (wc || "#a58b5a") : (t.sown ? (wc || "#9ccc5a") : "#a5a05a"), bg];
    return ["\u00b7", "#9a7f55", bg];
  }
  if (t.reclaim) return ["+", "#c9a36a", bg];
  if (t.terr === 3) return [",", "#4f9f8f", bg];
  if (t.terr === 4) return [":", "#d8d2c0", bg];
  if (t.terr === 5) return [".", "#8a7d5e", bg];
  if (t.terr === 1) return ["^", "#9f8a62", bg];
  return [".", "#6f6a4a", bg];
}

// ---- terminal view ---------------------------------------------------
var FONTS = [9, 11, 13, 15, 18, 22, 26];
function termDims() {
  var fs = FONTS[ui.zoom], wrap = $("mapwrap");
  var cw = fs * 0.602, chh = fs * 1.15;
  return { fs: fs, cw: cw, ch: chh, cols: Math.max(10, Math.floor((wrap.clientWidth - 12) / cw)),
    rows: Math.max(6, Math.floor((wrap.clientHeight - 12) / chh)) };
}
function drawTerm() {
  var d = termDims(), el = $("term");
  el.style.fontSize = d.fs + "px";
  var cols = Math.min(d.cols, SIZE), rows = Math.min(d.rows, SIZE);
  if (ui.follow) { ui.panX = H(26) - (cols >> 1); ui.panY = H(27) - (rows >> 1); }
  ui.panX = Math.max(0, Math.min(SIZE - cols, ui.panX)); ui.panY = Math.max(0, Math.min(SIZE - rows, ui.panY));
  ui.termCols = cols; ui.termRows = rows;
  var out = [];
  for (var y = ui.panY; y < ui.panY + rows; y++) {
    var run = "", rc = null, rb = null, line = "";
    for (var x = ui.panX; x < ui.panX + cols; x++) {
      var g = glyph(x, y), pick = ui.pick && ui.pick.x === x && ui.pick.y === y, sel = ui.selTile && ui.selTile.x === x && ui.selTile.y === y;
      var b = pick ? "#7a5a00" : sel ? "#30405a" : g[2];
      if (!b && ui.zones && (x === HALF - 1 || x === HALF || y === HALF - 1 || y === HALF)) b = (x === HALF - 1 || x === HALF) && (y === HALF - 1 || y === HALF) ? "#3a3024" : "#211c16";
      if (g[1] !== rc || b !== rb) {
        if (run) line += '<span style="color:' + rc + (rb ? ';background:' + rb : '') + '">' + esc(run) + "</span>";
        run = ""; rc = g[1]; rb = b;
      }
      run += g[0];
    }
    if (run) line += '<span style="color:' + rc + (rb ? ';background:' + rb : '') + '">' + esc(run) + "</span>";
    out.push(line);
  }
  el.innerHTML = out.join("\n");
  drawZoneLabels(d, cols, rows);
}
function drawZoneLabels(d, cols, rows) {
  var z = $("zlbl"), h = "";
  if (ui.zones && ui.view === "term") {
    for (var q = 0; q < 4; q++) {
      var qx = (q & 1) ? HALF : 0, qy = (q & 2) ? HALF : 0;
      var ix = Math.max(qx, ui.panX), iy = Math.max(qy, ui.panY);
      if (ix > Math.min(qx + HALF - 1, ui.panX + cols - 1) || iy > Math.min(qy + HALF - 1, ui.panY + rows - 1)) continue;
      h += '<span class="zl" style="left:' + Math.round(6 + (ix - ui.panX) * d.cw + 3) + "px;top:" + Math.round(6 + (iy - ui.panY) * d.ch + 2) + "px;color:" + ZCOL[zoneOf(q)] + '">' + esc(quarterLabel(q)) + "</span>";
    }
  }
  z.innerHTML = h;
}
function termTile(ev) {
  var d = termDims(), r = $("term").getBoundingClientRect();
  var x = Math.floor((ev.clientX - r.left - 6) / d.cw) + ui.panX, y = Math.floor((ev.clientY - r.top - 6) / d.ch) + ui.panY;
  return (x >= 0 && y >= 0 && x < SIZE && y < SIZE) ? { x: x, y: y } : null;
}

// ---- isometric view --------------------------------------------------
var TCOL = ["#2f6fc0", "#9b8458", "#7d7a45", "#3f7f6f", "#cfc7b0", "#8a7a58"];
function isoGeom() { var z = ui.isoZoom; return { hw: 8 * z, hh: 4 * z }; }
function drawIso() {
  var c = $("iso"), wrap = $("mapwrap"), dpr = window.devicePixelRatio || 1;
  if (c.width !== wrap.clientWidth * dpr || c.height !== wrap.clientHeight * dpr) {
    c.width = wrap.clientWidth * dpr; c.height = wrap.clientHeight * dpr;
  }
  $("zlbl").innerHTML = "";
  var g = c.getContext("2d"); g.setTransform(dpr, 0, 0, dpr, 0, 0);
  g.fillStyle = "#0c0a08"; g.fillRect(0, 0, c.width, c.height);
  var q = isoGeom(), hw = q.hw, hh = q.hh;
  if (ui.follow) { var px = H(26), py = H(27); ui.isoOX = wrap.clientWidth / 2 - (px - py) * hw; ui.isoOY = wrap.clientHeight / 2 - (px + py) * hh; }
  var ox = ui.isoOX, oy = ui.isoOY, canalLayer = ui.layer === "canal";
  for (var s = 0; s < 2 * SIZE - 1; s++) {
    for (var x = Math.max(0, s - SIZE + 1); x <= Math.min(s, SIZE - 1); x++) {
      var y = s - x, t = tile(x, y);
      var sx = Math.round((x - y) * hw + ox), sy = Math.round((x + y) * hh + oy - t.elev * hh * 0.5);
      if (sx < -2 * hw || sx > c.width / dpr + 2 * hw || sy < -4 * hh || sy > c.height / dpr + 4 * hh) continue;
      var col = TCOL[t.terr];
      if (t.plot) col = t.crop === 5 ? "#3f8f3f" : t.crop ? (canalLayer ? (waterCol(t) || "#8a7040") : (t.sown ? "#7fae3f" : "#a39a52")) : "#8f7345";
      if (t.canal) { var sg = seg(t.seg); col = !sg.done ? "#56606a" : canalLayer ? (sg.silt >= 60 ? "#e0503f" : sg.silt >= 30 ? "#e0a040" : "#3fd0f0") : (t.canal === 5 ? "#5f7f98" : "#3a9ae8"); }
      if (canalLayer && ui.pending[x + "," + y]) col = "#7a3a8a";
      g.beginPath(); g.moveTo(sx, sy - hh); g.lineTo(sx + hw, sy); g.lineTo(sx, sy + hh); g.lineTo(sx - hw, sy); g.closePath();
      g.fillStyle = col; g.fill();
      if (ui.isoZoom >= 1.5) { g.strokeStyle = "rgba(0,0,0,.18)"; g.lineWidth = 1; g.stroke(); }
      if (t.crop === 5 && t.plot) { g.fillStyle = "#2f6f2f"; g.fillRect(sx - 1, sy - hh * 2.2, 2, hh * 2); g.beginPath(); g.arc(sx, sy - hh * 2.4, hh * 0.9, 0, 7); g.fill(); }
      if (t.track && !t.home) { g.beginPath(); g.moveTo(sx, sy - hh); g.lineTo(sx + hw, sy); g.lineTo(sx, sy + hh); g.lineTo(sx - hw, sy); g.closePath(); g.fillStyle = "#a47c4c"; g.fill(); }
      if (t.home) drawHomeTile(g, t, x, y, sx, sy, hw, hh);
      if (t.animal) { g.fillStyle = t.animal === 1 ? "#f6ead0" : "#f2c94c";
        if (t.animal === 1) { g.fillRect(sx - hh * 0.9, sy - hh * 1.4, hh * 1.8, hh * 0.9); g.fillRect(sx + hh * 0.7, sy - hh * 1.9, hh * 0.6, hh * 0.7); g.fillStyle = "#5a4a3a"; g.fillRect(sx - hh * 0.7, sy - hh * 0.6, 1.5, hh * 0.6); g.fillRect(sx + hh * 0.6, sy - hh * 0.6, 1.5, hh * 0.6); }
        else { for (var bi = 0; bi < 3; bi++) { g.beginPath(); g.arc(sx - hh * 0.8 + bi * hh * 0.8, sy - hh * 0.6 - (bi % 2) * hh * 0.4, Math.max(1.5, hh * 0.35), 0, 7); g.fill(); } } }
      else if (t.st && !(t.home && struct(t.st).k >= 15)) {
        var st = struct(t.st);
        if (st.x === x && st.y === y) drawBlock(g, st, sx, sy, hw, hh);
      }
      var pp = peopleAt[x + "," + y];
      if (pp) { var pr = person(pp), pc = pr.kin === 1 ? "#ff8fa3" : pr.kin === 2 ? (pr.female ? "#ffd23f" : "#5fe8ff") : pr.kin === 4 ? "#a8f0ff" : "#ffb070";
        var sc = pr.age < 12 ? 0.65 : 1;
        g.fillStyle = pc; g.beginPath(); g.arc(sx, sy - hh * 1.5 * sc, Math.max(2, hh * 0.7 * sc), 0, 7); g.fill();
        g.fillRect(sx - hh * 0.35 * sc, sy - hh * 1.1 * sc, hh * 0.7 * sc, hh * 1.1 * sc); }
      if (special[x + "," + y]) { g.fillStyle = "#ffd36a"; g.font = Math.max(8, hh * 2) + "px monospace"; g.textAlign = "center"; g.fillText(special[x + "," + y], sx, sy + hh * 0.6); }
      if (x === H(26) && y === H(27)) {
        g.fillStyle = "#ffe15a"; g.beginPath(); g.arc(sx, sy - hh * 1.6, Math.max(3, hh * 0.9), 0, 7); g.fill();
        g.fillRect(sx - hh * 0.4, sy - hh * 1.2, hh * 0.8, hh * 1.4);
      }
      if ((ui.pick && ui.pick.x === x && ui.pick.y === y) || (ui.hover && ui.hover.x === x && ui.hover.y === y)) {
        g.strokeStyle = "#ffe15a"; g.lineWidth = 2;
        g.beginPath(); g.moveTo(sx, sy - hh); g.lineTo(sx + hw, sy); g.lineTo(sx, sy + hh); g.lineTo(sx - hw, sy); g.closePath(); g.stroke();
      }
    }
  }
  if (ui.zones) drawIsoZones(g, ox, oy, hw, hh);
}
function drawIsoZones(g, ox, oy, hw, hh) {
  function pt(cx, cy) { return [(cx - cy) * hw + ox, (cx + cy) * hh + oy]; }
  var b = HALF - 0.5, lo = -0.5, hi = SIZE - 0.5, a1, a2;
  g.save();
  if (g.setLineDash) g.setLineDash([6, 4]);
  g.strokeStyle = "rgba(255,226,160,0.55)"; g.lineWidth = 1.5;
  a1 = pt(b, lo); a2 = pt(b, hi); g.beginPath(); g.moveTo(a1[0], a1[1]); g.lineTo(a2[0], a2[1]); g.stroke();
  a1 = pt(lo, b); a2 = pt(hi, b); g.beginPath(); g.moveTo(a1[0], a1[1]); g.lineTo(a2[0], a2[1]); g.stroke();
  if (g.setLineDash) g.setLineDash([]);
  g.font = "600 12px system-ui, sans-serif"; g.textAlign = "center";
  for (var q = 0; q < 4; q++) {
    var c = pt((q & 1) ? HALF + 4 : HALF - 5, (q & 2) ? HALF + 4 : HALF - 5), s = quarterLabel(q);
    g.fillStyle = "rgba(0,0,0,0.55)"; g.fillRect(c[0] - s.length * 3.4 - 4, c[1] - 11, s.length * 6.8 + 8, 16);
    g.fillStyle = ZCOL[zoneOf(q)]; g.fillText(s, c[0], c[1] + 1);
  }
  g.restore();
}
function drawBlock(g, st, sx, sy, hw, hh) {
  var n = st.fp >= 4 ? 2 : 1, h = hh * (st.k === 10 ? 5 : st.k === 3 ? 3.5 : st.k <= 2 ? 1.5 : 2.5);
  var cx = sx + (n - 1) * 0, cy = sy + (n - 1) * hh, w = hw * n, d = hh * n;
  var top = st.done ? (st.k === 11 ? "#f0a040" : st.k === 12 ? "#9a6ae0" : st.k <= 2 ? "#5ab0e0" : "#d8b27a") : "#77685a";
  g.fillStyle = shade(top, 0.75); g.beginPath(); g.moveTo(cx - w, cy); g.lineTo(cx, cy + d); g.lineTo(cx, cy + d - h); g.lineTo(cx - w, cy - h); g.fill();
  g.fillStyle = shade(top, 0.55); g.beginPath(); g.moveTo(cx + w, cy); g.lineTo(cx, cy + d); g.lineTo(cx, cy + d - h); g.lineTo(cx + w, cy - h); g.fill();
  g.fillStyle = top; g.beginPath(); g.moveTo(cx, cy - d - h); g.lineTo(cx + w, cy - h); g.lineTo(cx, cy + d - h); g.lineTo(cx - w, cy - h); g.fill();
  if (st.k === 3) { // coat of arms over the homestead: black dot on a white banner
    var bx = cx, by = cy - h - d - hh * 3;
    g.fillStyle = "#3a2a1a"; g.fillRect(bx - 1, by, 2, hh * 3);
    g.fillStyle = "#fff"; g.beginPath(); g.moveTo(bx + 1, by); g.lineTo(bx + hw * 1.3, by); g.lineTo(bx + hw * 1.3, by + hh * 2.2); g.lineTo(bx + hw * 0.7, by + hh * 1.7); g.lineTo(bx + 1, by + hh * 2.2); g.fill();
    g.fillStyle = "#000"; g.beginPath(); g.arc(bx + hw * 0.65, by + hh * 0.9, Math.max(1.5, hh * 0.45), 0, 7); g.fill();
  }
}
function drawHomeTile(g, t, x, y, sx, sy, hw, hh) {
  var diamond = function (yy) { g.beginPath(); g.moveTo(sx, yy - hh); g.lineTo(sx + hw, yy); g.lineTo(sx, yy + hh); g.lineTo(sx - hw, yy); g.closePath(); };
  if (t.home >= 3 || (t.home === 2 && t.doorOpen)) { diamond(sy); g.fillStyle = t.home === 4 || t.home === 6 ? "#8a857a" : t.home === 5 ? "#c9a94a" : t.home === 7 ? "#b98a62" : "#c08a58"; g.fill(); g.strokeStyle = "rgba(60,30,10,.35)"; g.lineWidth = 1; g.stroke(); }
  var hgt = t.home === 1 ? hh * 2.2 : t.home === 2 && !t.doorOpen ? hh * 1.8 : 0;
  if (hgt) {
    var top = t.home === 1 ? "#b9824f" : "#7a4a22";
    g.fillStyle = shade(top, 0.75); g.beginPath(); g.moveTo(sx - hw, sy); g.lineTo(sx, sy + hh); g.lineTo(sx, sy + hh - hgt); g.lineTo(sx - hw, sy - hgt); g.fill();
    g.fillStyle = shade(top, 0.55); g.beginPath(); g.moveTo(sx + hw, sy); g.lineTo(sx, sy + hh); g.lineTo(sx, sy + hh - hgt); g.lineTo(sx + hw, sy - hgt); g.fill();
    diamond(sy - hgt); g.fillStyle = top; g.fill();
  }
  if (t.home === 6) { g.fillStyle = "#6a4a2a"; g.fillRect(sx - hw * 0.5, sy - hh * 2.2, hw, hh * 1.8); g.fillStyle = "#e0a050"; for (var ti = 0; ti < 3; ti++) g.fillRect(sx - hw * 0.4 + ti * hw * 0.35, sy - hh * 2.6, 2, hh * 2); }
  if (t.home === 7) { var rst = struct(t.st);
    if (x === rst.x + 1 && y === rst.y + 1) {
      if (rst.k === 15) { g.fillStyle = "#8a5a9a"; g.fillRect(sx - hw * 0.6, sy - hh * 0.9, hw * 1.2, hh * 0.9); g.fillStyle = "#e8c8ff"; g.fillRect(sx - hw * 0.6, sy - hh * 1.1, hw * 0.4, hh * 0.5); }
      else if (rst.k === 16) { g.fillStyle = "#6a4422"; g.fillRect(sx - hw * 0.5, sy - hh * 1.2, hw, hh * 0.5); g.fillRect(sx - hw * 0.4, sy - hh * 0.8, 2, hh * 0.8); g.fillRect(sx + hw * 0.4 - 2, sy - hh * 0.8, 2, hh * 0.8); g.fillStyle = "#ffd27a"; g.beginPath(); g.arc(sx, sy - hh * 1.4, hh * 0.35, 0, 7); g.fill(); }
      else if (rst.k === 17) { g.fillStyle = "#8fd8ff"; g.beginPath(); g.ellipse(sx, sy - hh * 0.5, hw * 0.45, hh * 0.45, 0, 0, 7); g.fill(); g.strokeStyle = "#5a4a3a"; g.lineWidth = 1.5; g.stroke(); }
      else { g.fillStyle = "#fff1a8"; g.fillRect(sx - 1.5, sy - hh * 2, 3, hh * 1.6); g.beginPath(); g.arc(sx, sy - hh * 2.2, hh * 0.4, 0, 7); g.fill(); }
    } }
  if (t.home === 2 && t.doorOpen) { g.fillStyle = "#7a4a22"; g.fillRect(sx + hw * 0.3, sy - hh * 2, hw * 0.25, hh * 2); }
  var hs = struct(t.st);
  if (t.home === 1 && x === hs.x && y === hs.y) { // banner on the corner: black dot on a white banner
    var bx = sx, by = sy - hgt - hh * 4;
    g.fillStyle = "#3a2a1a"; g.fillRect(bx - 1, by, 2, hh * 4);
    g.fillStyle = "#fff"; g.beginPath(); g.moveTo(bx + 1, by); g.lineTo(bx + hw * 1.3, by); g.lineTo(bx + hw * 1.3, by + hh * 2.2); g.lineTo(bx + hw * 0.7, by + hh * 1.7); g.lineTo(bx + 1, by + hh * 2.2); g.fill();
    g.fillStyle = "#000"; g.beginPath(); g.arc(bx + hw * 0.65, by + hh * 0.9, Math.max(1.5, hh * 0.45), 0, 7); g.fill();
  }
}
function shade(hex, f) { var n = parseInt(hex.slice(1), 16); var r = (n >> 16) * f, gg = ((n >> 8) & 255) * f, b = (n & 255) * f; return "rgb(" + (r | 0) + "," + (gg | 0) + "," + (b | 0) + ")"; }
function isoTile(ev) {
  var r = $("iso").getBoundingClientRect(), q = isoGeom();
  var u = (ev.clientX - r.left - ui.isoOX) / q.hw, v = (ev.clientY - r.top - ui.isoOY) / q.hh;
  var x = Math.round((u + v) / 2), y = Math.round((v - u) / 2);
  return (x >= 0 && y >= 0 && x < SIZE && y < SIZE) ? { x: x, y: y } : null;
}

// ---- descriptions ----------------------------------------------------
function describe(x, y) {
  if (x < 0 || y < 0 || x >= SIZE || y >= SIZE) return "outside the holding";
  var t = tile(x, y), s = "(" + x + "," + y + ") " + (t.home === 7 ? roomName(t.st) + " interior" : t.home ? HOME[t.home] + (t.home === 2 ? (t.doorOpen ? " (open /)" : " (shut +)") : "") : TERR[t.terr] + ", band " + t.elev);
  s += "\nQuarter: " + quarterLabel(quarterOf(x, y));
  if (x === H(26) && y === H(27)) s += "\n@ " + nm(person(H(12)).name) + ", Head of Household \u00b7 " + GEAR[H(50)];
  if (t.animal === 1) s += "\nMilk goats: " + H(48) + " in the Barn \u00b7 milk last year " + num(rep(OFF[13] - 3)) + " L \u00b7 bump or E to tend";
  if (t.animal === 2) s += "\nLaying ducks and hens: " + H(49) + " in the Barn \u00b7 eggs last year " + num(rep(OFF[13] - 2)) + " \u00b7 bump or E to tend";
  if (t.home === 6) s += "\nBump or E to take the next gear (carrying: " + GEAR[H(50)] + ")";
  if (t.home === 5) s += "\nBarn: " + H(48) + " milk goats, " + H(49) + " laying birds" + (H(51) ? ", tended this year (+" + H(51) + "%)" : "");
  if (t.track) s += "\nPacked-earth track to the fields";
  if (t.home && t.st && struct(t.st).k >= 15) { var rk = struct(t.st).k;
    if (t.home !== 7) s += "\n" + roomName(t.st) + " (Residential courtyard room)";
    if (rk === 15) { var sl = sleepers(t.st); s += "\nSleeping here: " + (sl.length ? sl.join(", ") : "no one yet") + " \u00b7 2 beds"; }
    if (rk === 16) s += "\nShared meals: food need -10%, morale +5";
    if (rk === 17) s += "\nIllness deaths at " + H(56) + "% (50% with a clean waste pit)";
    if (rk === 18) s += "\nMorale " + H(54) + "% \u00b7 droughts, floods and mourning hit half as hard"; }
  if (peopleAt[x + "," + y]) s += "\n" + personLine(peopleAt[x + "," + y]);
  if (t.home) { s += "\n1 tile = 100 m\u00b2 (1/36 iku)"; return s; }
  if (t.st) { var st = struct(t.st); s += "\n" + STRUCT[st.k] + (st.done ? ", condition " + st.cond + "%" : " (being built)");
    if (st.k === 12) s += ", fill " + st.fill + (st.comp ? ", composted" : "");
    if (st.k === 11) s += " - press E to check and dispense rations"; }
  if (t.canal) { var g = seg(t.seg); s += "\n" + TIER[t.canal] + " no. " + t.seg + (g.done ? ", silt " + g.silt + "%, flow " + g.flowIn : " (planned)"); }
  if (t.plot) s += "\nPlot: " + CROP[t.crop] + (t.sown ? ", sown" : "") + ", water " + t.water + "/" + t.need + ", salinity " + t.sal + (t.compost ? ", composted" : "") + (t.yld ? ", last yield " + t.yld + " L" : "");
  else if (t.reclaim) s += "\nBeing reclaimed";
  s += "\n1 tile = 100 m\u00b2 (1/36 iku)";
  return s;
}
function drawStatus() {
  var px = H(26), py = H(27), fx = H(28), fy = H(29);
  $("status").textContent = "Underfoot " + describe(px, py) + "\n\nAhead " + ((fx || fy) ? describe(px + fx, py + fy) : "-");
}
function drawHud() {
  var rc = H(10);
  $("hud").innerHTML = [
    "Year <b>" + H(0) + "</b>",
    "River <b>" + RIVER[rc] + "</b>",
    "Grain <b>" + num(H(43)) + " L</b>",
    "Debt <b>" + num(H(7)) + " L</b> <span class=muted>(limit " + num(H(20)) + ", " + H(21) + "%)</span>",
    "Household <b>" + H(38) + "</b>",
    '<span title="Barn: ' + H(48) + " milk goats, " + H(49) + ' laying birds">Milk <b>' + num(store(10)) + " L</b> \u00b7 Eggs <b>" + num(store(11)) + "</b></span>",
    "Gear <b>" + GEAR[H(50)] + "</b>",
    "Morale <b>" + H(54) + "%</b>",
    '<span title="' + area(H(18)) + '">Irrigated <b>' + H(18) + "</b> tiles (" + (H(18) / 36).toFixed(1) + " iku)</span>",
    '<span title="' + area(H(19)) + '">Planted <b>' + H(19) + "</b></span>",
    "Gangs <b>" + H(5) + "/" + H(4) + "</b>",
    "Ration <b>" + H(3) + " L/month</b>",
    "Works <b>" + H(36) + "</b>",
    "Score <b>" + num(H(23)) + "</b>",
    H(1) ? "<b class=err>Ended: " + END[H(1)] + "</b>" : ""
  ].join(" \u00b7 ");
}

// ---- tools and selection ---------------------------------------------
function toolOpts() {
  var t = ui.tool, o = $("toolOpts"), h = "";
  if (t === "canal") { h = '<select id="optTier">' + [1, 2, 3, 4, 5].map(function (i) { return '<option value="' + i + '"' + (i === 3 ? " selected" : "") + ">" + TIER[i] + "</option>"; }).join("") + "</select>"; }
  if (t === "build") { h = '<select id="optKind">' + [1, 2, 11, 12, 15, 16, 17, 18, 4, 5, 6, 7, 8, 9, 10, 3].map(function (i) { return '<option value="' + i + '">' + STRUCT[i] + "</option>"; }).join("") + "</select>"; }
  if (t === "plant") { h = '<select id="optCrop">' + [1, 2, 3, 4, 5, 0].map(function (i) { return '<option value="' + i + '">' + CROP[i] + "</option>"; }).join("") + "</select>"; }
  o.innerHTML = h;
  $("toolHint").textContent = { inspect: "Click a tile to inspect it; canals and buildings get controls below.",
    canal: "Click the start tile (on its parent canal or at the river), then the end tile.", build: "Click the tile for the building.",
    reclaim: "Click two corners of the land to reclaim.", plant: "Click two corners of the plots to plant." }[t];
  ui.pick = null;
}
function clickTile(p) {
  if (!p) return;
  var t = ui.tool;
  if (t === "inspect") { ui.selTile = p; ui.sel = null; var ti = tile(p.x, p.y), fp = peopleAt[p.x + "," + p.y];
    if (fp) { ui.sel = { person: fp }; say(personLine(fp)); }
    else if (ti.home) ui.sel = { home: ti.home, door: ti.doorOpen, st: ti.st, x: p.x, y: p.y };
    else if (ti.seg) ui.sel = { seg: ti.seg }; else if (ti.st) ui.sel = { st: ti.st }; refresh(); return; }
  if (t === "build") { act("Building planned: " + STRUCT[+$("optKind").value], W.sh_place(+$("optKind").value, p.x, p.y)); return; }
  if (!ui.pick) { ui.pick = p; say("First corner set at (" + p.x + "," + p.y + ")"); refresh(); return; }
  var a = ui.pick; ui.pick = null;
  if (t === "canal") { var par = tile(a.x, a.y).seg || 0; act(TIER[+$("optTier").value] + " planned", W.sh_plan_canal(+$("optTier").value, a.x, a.y, p.x, p.y, par)); }
  if (t === "reclaim") act("Reclamation planned", W.sh_reclaim(a.x, a.y, p.x, p.y));
  if (t === "plant") act(CROP[+$("optCrop").value] + " set for the plots", W.sh_plant(a.x, a.y, p.x, p.y, +$("optCrop").value));
}
function btn(label, fn, dis) { return '<button data-fn="' + fn + '"' + (dis ? " disabled" : "") + ">" + label + "</button>"; }
function segControls(s) {
  var g = seg(s), h = "<b>" + TIER[g.t] + " no. " + s + "</b> (" + g.x0 + "," + g.y0 + ")\u2192(" + g.x1 + "," + g.y1 + ")" + (g.done ? "" : " <span class=muted>planned</span>") +
    "<br>Silt " + g.silt + "% \u00b7 embankment " + g.embank + "% \u00b7 flow in " + g.flowIn + " \u00b7 delivered " + g.delivered;
  h += '<div class="row">Head-Gate: ' + (g.gated ? [0, 1, 2].map(function (v) { return btn(GATE[v] + (g.inlet === v ? " \u2713" : ""), "inlet:" + s + ":" + v); }).join("") : btn("Fit Head-Gate", "fit:" + s + ":2")) + "</div>";
  h += '<div class="row">Outlets: ' + [0, 1, 2].map(function (v) { return btn(GATE[v] + (g.outlets === v ? " \u2713" : ""), "outl:" + s + ":" + v); }).join("") + "</div>";
  h += '<div class="row">Regulator: ' + (g.hasReg ? [0, 1, 2, 3].map(function (v) { return btn(REG[v] + (g.reg === v ? " \u2713" : ""), "reg:" + s + ":" + v); }).join("") : btn("Fit regulator", "fit:" + s + ":4")) + "</div>";
  h += '<div class="row">' + (g.dist === 1 ? "Gated distributor, share <input id=shareIn size=3 value=" + g.share + "> % " + btn("Set", "share:" + s) : btn("Fit gated distributor", "fit:" + s + ":3")) + "</div>";
  h += '<div class="row">' + btn("Desilt", "desilt:" + s) + btn("Repair", "repair:" + s) + btn("Reclaim along", "along:" + s) + "</div>";
  return h;
}
function dispenserPanel() {
  var y = H(0), done = H(32) === y;
  return "<b>Food Dispenser</b><br>Ration for crews: <b>" + H(3) + " L/month</b> (ideal 40)" +
    '<div class="row"><input type="range" min="20" max="60" value="' + H(3) + '" data-range="ration"> </div>' +
    "Household need " + num(H(22)) + " L a year \u00b7 grain " + num(H(43)) + " L<br>" +
    "Milk " + num(store(10)) + " L \u00b7 eggs " + num(store(11)) + " \u00b7 worth " + num(H(52)) + " L of grain to the household<br>" +
    (done ? "Rations already dispensed this year." : btn("Dispense rations (5 L each)", "dispense"));
}
function drawSelection() {
  var el = $("selection"), s = ui.sel;
  if (!s) { el.innerHTML = ui.selTile ? esc(describe(ui.selTile.x, ui.selTile.y)).replace(/\n/g, "<br>") : '<span class="muted">Click a canal, building or plot with the Inspect tool, or press E beside a station.</span>'; return; }
  if (s.person) { var pr = person(s.person); el.innerHTML = pr.st === 1 ? "<b>" + esc(nm(pr.name)) + "</b> \u00b7 " + kinLabel(pr) + "<br>Age " + pr.age + " \u00b7 health " + pr.health + "%<br>" + esc(nm(pr.name)) + " " + esc(greeting(pr)) : "No one is here now."; }
  else if (s.home === 7 || (s.home && s.st && struct(s.st).k >= 15)) el.innerHTML = "<b>" + roomName(s.st) + (s.home === 7 ? " interior" : " \u00b7 " + HOME[s.home]) + "</b><br>" + esc(describe(s.x, s.y).split("\n").slice(2).join("\n")).replace(/\n/g, "<br>");
  else if (s.home) el.innerHTML = "<b>" + HOME[s.home] + "</b><br>" + (s.home === 2 ? "Bump it or press E beside it to open; E again closes it when the doorway is clear." : s.home === 1 ? "Mudbrick: the @ cannot pass." : s.home === 3 ? "The family lives here: the wife and children stand inside." : s.home === 4 ? "Tools and gear; the tool rack stands in the corner. Carrying: " + GEAR[H(50)] : s.home === 5 ? "Barn: " + H(48) + " milk goats and " + H(49) + " laying ducks and hens. Bump or press E beside them to tend them." : "Tool rack: bump it or press E to take the next gear. Carrying: " + GEAR[H(50)]);
  else if (s.seg) el.innerHTML = segControls(s.seg);
  else if (s.disp) el.innerHTML = dispenserPanel();
  else if (s.st) { var st = struct(s.st); el.innerHTML = (st.k === 11 ? dispenserPanel() : "<b>" + STRUCT[st.k] + "</b> at (" + st.x + "," + st.y + ")<br>" + (st.done ? "Condition " + st.cond + "%" : "Being built") + (st.k === 12 ? "<br>Fill " + st.fill + " \u00b7 composted " + st.comp + "<br>Walk the @ here and press E to compost it." : "")); }
  if (ui.selTile) el.innerHTML += '<br><span class="muted">Quarter: ' + esc(quarterLabel(quarterOf(ui.selTile.x, ui.selTile.y))) + "</span>";
}
function runFn(f) {
  var a = f.split(":"), s = +a[1], v = +a[2];
  switch (a[0]) {
    case "inlet": act("Head-Gate " + GATE[v], W.sh_set_inlet(s, v)); break;
    case "outl": act("Outlets " + GATE[v], W.sh_set_outlets(s, v)); break;
    case "reg": act("Regulator: " + REG[v], W.sh_set_regulator(s, v)); break;
    case "fit": act(WORK[v] + " ordered", W.sh_fit(s, v)); break;
    case "share": act("Share set", W.sh_set_share(s, +$("shareIn").value)); break;
    case "desilt": act("Desilting ordered", W.sh_desilt(s)); break;
    case "repair": act("Repair ordered", W.sh_repair(s)); break;
    case "along": act("Reclamation along the canal ordered", W.sh_reclaim_along(s)); break;
    case "qb": var site = W.sh_suggest_site(s); act("Building planned: " + STRUCT[s], site < 0 ? site : W.sh_place(s, site & 255, site >> 8)); break;
    case "dispense": act("Rations dispensed", W.sh_dispense()); break;
    case "cancel": act("Work cancelled", W.sh_cancel_work(s)); break;
    case "appoint": var sel = $("appointSel"); act(OFFICE[s] + " appointed", W.sh_appoint(s, +sel.value)); break;
    case "dismiss": act(OFFICE[s] + " dismissed", W.sh_dismiss(s)); break;
    case "borrow": act("Borrowed", W.sh_borrow(+$("credIn").value)); break;
    case "repay": act("Repaid", W.sh_repay(+$("credIn").value)); break;
    case "retire": act("Retired as a city-state hub", W.sh_retire()); checkEnd(); break;
    case "mod": ui.mod = s; drawDesk(); break;
    case "selseg": ui.sel = { seg: s }; refresh(); break;
    case "download": download(); break;
    case "summ": showReport("Performance reports", text(1)); break;
    case "zone": var zr = W.sh_zone_set(s, v); act(zr < 0 ? "Zoning" : QN[s] + " quarter zoned " + ZONE[v], zr < 0 ? zr : 0); break;
  }
}
function onRange(name, val) {
  if (name === "ration") act("Ration " + val + " L/month", W.sh_set_ration(+val));
  if (name === "gangs") act("Gangs wanted: " + val, W.sh_set_gangs(+val));
  if (name === "share") act("Work share " + val + "%", W.sh_set_work_share(+val));
}

// ---- the Clay-Tablet Desk (all six offices in one place) --------------
var MODS = [[1, "Head of Household"], [2, "Canal Overseer \u00b7 gugallu"], [3, "Gang Foreman \u00b7 ugula"], [4, "Granary Steward"],
  [5, "Scribe \u00b7 dub-sar"], [6, "City Steward"], [7, "Family Ledger"]];
function openDesk(m) { ui.desk = true; if (m) ui.mod = m; $("deskOv").classList.add("open"); drawDesk(); }
function closeDesk() { ui.desk = false; $("deskOv").classList.remove("open"); }
function coat(size) {
  return '<svg width="' + size + '" height="' + (size * 1.25) + '" viewBox="0 0 40 50" aria-label="Coat of arms: black dot on a white banner">' +
    '<path d="M4 2 H36 V40 L20 48 L4 40 Z" fill="#fff" stroke="#8a6a3a" stroke-width="2"/><circle cx="20" cy="22" r="7" fill="#000"/></svg>';
}
function holderLine(o) {
  var f = office(o);
  if (!f.unlocked) return '<p class="muted">Locked. This office unlocks as the holding grows.</p>';
  var who = f.holder === 0 ? "vacant" : f.holder === 1 ? pname(f.who) + " (family)" : nm(f.hiredName) + " (hired)";
  var rk = f.holder === 1 && f.who ? person(f.who).rank : f.holder ? 1 : -1;
  var h = "<p>Holder: " + (rk >= 0 ? rankBadge(rk) + " " : "") + "<b>" + esc(who) + "</b>" + (f.holder ? " \u00b7 skill " + f.skill + " \u00b7 loyalty " + f.loyalty + " \u00b7 planning " + f.plan + " \u00b7 " + f.years + " years" : "") + " \u00b7 buildings " + f.built + "</p>";
  if (o > 1) {
    var opts = '<option value="0">Hire an outsider</option>';
    for (var p = 1; p <= nPeople(); p++) { var r = person(p); if (r.st === 1 && r.loc === 0 && r.age >= 14 && !r.head) opts += '<option value="' + p + '">' + esc(nm(r.name)) + ", " + r.age + (r.office ? " (" + OFFICE[r.office] + ")" : "") + "</option>"; }
    h += '<div class="row"><select id="appointSel">' + opts + "</select>" + btn("Appoint", "appoint:" + o) + btn("Dismiss", "dismiss:" + o, !f.holder) + '<span class="muted">hired holders cost ' + H(34) + " L a year plus oil and wool</span></div>";
  }
  return h;
}
function barnPanel() {
  var L = OFF[13];
  return "<h4>Barn \u00b7 milk and eggs</h4><p>" + H(48) + " milk goats \u00b7 " + H(49) + " laying ducks and hens" + (H(51) ? " \u00b7 tended this year (+" + H(51) + "%)" : "") +
    "<br>Last year: milk <b>" + num(rep(L - 3)) + " L</b>, eggs <b>" + num(rep(L - 2)) + "</b>, eaten in place of <b>" + num(rep(L - 1)) + " L</b> of grain" +
    "<br>In store: milk " + num(store(10)) + " L, eggs " + num(store(11)) + " (worth " + num(H(52)) + " L of grain)</p>";
}
// Residential courtyard rooms: status cards and quick-build (Office Desk, Head of Household).
var ROOMCOST = { 15: "150 L grain, 60 days", 16: "300 L grain, 120 days", 17: "150 L grain, 60 days", 18: "150 L grain, 80 days" };
function roomsPanel() {
  var cards = [
    [15, "Sleep Chambers", roomCount(15) + " built \u00b7 " + 2 * roomCount(15) + " beds" + (H(55) ? " \u00b7 everyone rested: births and health up" : roomCount(15) ? " \u00b7 not enough beds yet" : " \u00b7 " + H(59) + " sleep in the Homestead" + (H(59) > 10 ? " (overcrowded)" : ""))],
    [16, "Shared Dining", roomCount(16) ? "active \u00b7 food need -10% (" + num(H(60)) + " L/yr) \u00b7 morale +5" : "none \u00b7 communal meals would save a tenth of the food"],
    [17, "Shared Toilets", roomCount(17) ? "active \u00b7 illness deaths at " + H(56) + "%" : "none \u00b7 illness deaths at 100%"],
    [18, "Shared Prayer", roomCount(18) ? "active \u00b7 droughts, floods and mourning hit half as hard" : "none \u00b7 hard years hit morale in full"]];
  var h = "<h4>Residential Rooms \u00b7 morale <b>" + H(54) + "%</b>" + (H(54) < 40 ? ' <span style="color:#ff7a6a">(low: crews slower, fewer births)</span>' : "") + "</h4><div class=qgrid>";
  cards.forEach(function (c) {
    var on = roomCount(c[0]) > 0;
    h += '<div class="qcell" style="border-color:' + (on ? "#7fd77f" : "#6a5a4a") + '"><b style="color:' + (on ? "#9fe89f" : "#c9b89a") + '">' + c[1] + "</b><div>" + c[2] + "</div><div class=row>" +
      btn("Quick-build " + STRUCT[c[0]] + ' <span class="muted">(' + ROOMCOST[c[0]] + ")</span>", "qb:" + c[0]) + "</div></div>";
  });
  return h + "</div>";
}
function zoningPanel() {
  var h = '<h4>4-Quarter Zoning</h4><p class="muted" style="margin:2px 0 6px">Four 42 \u00d7 42 quarters. New buildings, canals and reclaimed plots must suit the zone: Residential takes the house and every building; Irrigation canals, plots, wells, shaduf and the Canal Gatehouse; Pasture sheepfolds and wells; Reclamation canals, plots and wells; Reserve nothing new. Primary canals and drains may cross any quarter.</p><div class="qgrid">';
  for (var q = 0; q < 4; q++) {
    var z = zoneOf(q);
    h += '<div class="qcell" style="border-color:' + ZCOL[z] + '"><b style="color:' + ZCOL[z] + '">' + QN[q] + " \u00b7 " + ZONE[z] + '</b> <span class="muted">' + QRANGE[q] + "</span>" +
      "<div>irrigated <b>" + qstat(q, 1) + "</b> \u00b7 planted <b>" + qstat(q, 2) + "</b> \u00b7 plots " + qstat(q, 3) + "</div>" +
      "<div>buildings <b>" + qstat(q, 4) + "</b> \u00b7 canal tiles " + qstat(q, 8) + " \u00b7 avg salinity <b>" + qstat(q, 5) + "%</b></div>" +
      "<div>salt flats " + qstat(q, 6) + " \u00b7 marshes " + qstat(q, 7) + '</div><div class="row">' +
      ZONE.map(function (n, k) { return '<button data-fn="zone:' + q + ":" + k + '" class="' + (k === z ? "on" : "") + '">' + n + "</button>"; }).join("") + "</div></div>";
  }
  return h + "</div>";
}
function drawDesk() {
  if (!ui.desk) return;
  $("deskNav").innerHTML = MODS.map(function (m) { return '<button data-fn="mod:' + m[0] + '" class="' + (ui.mod === m[0] ? "on" : "") + '"><kbd>' + m[0] + "</kbd> " + m[1] + "</button>"; }).join("");
  var m = ui.mod, h = "<h3>" + MODS[m - 1][1] + "</h3>";
  if (m <= 6) h += holderLine(m);
  if (m === 1) {
    h += '<div class="row">' + coat(44) + "<div>House of <b>" + esc(nm(house(1).name)) + "</b><br><span class=muted>Coat of arms: a black dot on a white banner</span></div></div>";
    h += "<h4>Ration for crews</h4><div class=row><input type=range min=20 max=60 value=" + H(3) + ' data-range="ration"><b>' + H(3) + " L/month</b> <span class=muted>(20 lower limit, 60 upper, 40 ideal; efficiency " + H(47) + "%)</span></div>";
    h += roomsPanel();
    h += barnPanel();
    h += "<p>Household food need " + num(H(22)) + " L a year \u00b7 family labour " + H(15) + " points \u00b7 living at home " + H(38) + "</p>";
    h += "<p>" + btn("Open the Family Ledger", "mod:7") + " " + btn("Retire as a city-state hub", "retire", !H(2)) + "</p>";
    h += zoningPanel();
  }
  if (m === 2) {
    h += "<p>River this year: <b>" + RIVER[H(10)] + "</b> (stage band " + H(11) + ") \u00b7 upstream dispute " + H(35) + "% \u00b7 planning " + H(14) + "/" + H(13) + "</p>";
    h += "<table><tr><th>No.</th><th>Tier</th><th>From\u2192to</th><th>State</th><th>Silt</th><th>Flow in</th><th>Delivered</th><th>Gate</th><th>Reg.</th></tr>";
    for (var s = 1; s <= nSegs(); s++) { var g = seg(s); if (!g.used) continue;
      h += '<tr class="' + (ui.sel && ui.sel.seg === s ? "sel" : "") + '"><td>' + btn(s, "selseg:" + s) + "</td><td>" + TIER[g.t] + "</td><td>" + g.x0 + "," + g.y0 + "\u2192" + g.x1 + "," + g.y1 + "</td><td>" + (g.done ? "dug" : "planned") + "</td><td>" + g.silt + "%</td><td>" + g.flowIn + "</td><td>" + g.delivered + "</td><td>" + (g.gated ? GATE[g.inlet] : "-") + "</td><td>" + (g.hasReg ? REG[g.reg] : "-") + "</td></tr>"; }
    h += "</table>";
    if (ui.sel && ui.sel.seg) h += "<h4>Selected canal</h4>" + segControls(ui.sel.seg);
  }
  if (m === 3) {
    h += "<h4>Gangs</h4><div class=row><input type=range min=0 max=" + H(24) + " value=" + H(4) + ' data-range="gangs"><b>' + H(4) + " wanted</b>, " + H(5) + " paid \u00b7 one gang costs " + num(H(33)) + " L a season (" + H(4) + " \u00d7 10 workers)</div>";
    h += "<h4>Work share</h4><div class=row><input type=range min=0 max=100 value=" + H(6) + ' data-range="share"><b>' + H(6) + "%</b> of labour to the works \u00b7 works " + H(16) + " gang points, fields " + H(17) + " points</div>";
    h += "<h4>Works</h4><table><tr><th>No.</th><th>Work</th><th>Where</th><th>Done</th><th>Approved</th><th></th></tr>";
    for (var w = 1; w <= nWorks(); w++) { var o = work(w); if (!o.used) continue;
      h += "<tr><td>" + w + "</td><td>" + WORK[o.k] + (o.k === 1 ? ": " + STRUCT[struct(o.ref).k] : "") + "</td><td>" + o.x0 + "," + o.y0 + "</td><td>" + (o.total ? Math.round(100 * (o.total - o.left) / o.total) : 0) + "%</td><td>" + (o.ok ? "yes" : "awaiting planning") + "</td><td>" + btn("Cancel", "cancel:" + w) + "</td></tr>"; }
    h += "</table>";
  }
  if (m === 4) {
    h += barnPanel();
    h += "<h4>Stores</h4><table>" + GOOD.map(function (g, i) { return "<tr><td>" + g + "</td><td>" + num(store(i)) + "</td></tr>"; }).join("") + "</table>";
    h += "<h4>Credit</h4><p>Debt " + num(H(7)) + " L \u00b7 limit " + num(H(20)) + " L \u00b7 interest " + H(21) + "% a year</p><div class=row><input id=credIn size=6 value=500> L " + btn("Borrow", "borrow") + btn("Repay", "repay") + "</div>";
    h += "<h4>Food Dispenser and waste pits</h4>" + dispenserPanel() + "<p>Waste produced: " + H(37) + " units a year.</p><table><tr><th>Pit</th><th>Fill</th><th>Composted</th></tr>";
    for (var k = 1; k <= nStructs(); k++) { var st = struct(k); if (st.used && st.k === 12) h += "<tr><td>(" + st.x + "," + st.y + ")</td><td>" + st.fill + "</td><td>" + st.comp + "</td></tr>"; }
    h += "</table>";
  }
  if (m === 5) {
    h += "<p>" + btn("Performance reports", "summ") + " " + btn("Download the full report", "download") + "</p><h4>Last annual report</h4><pre class=rep>" + esc(text(0)) + "</pre>";
    h += "<h4>Chronicle</h4>" + ledgerTable(60);
  }
  if (m === 6) {
    var filled = 0; for (var q = 1; q <= 6; q++) if (office(q).holder) filled++;
    var hall = 0; for (var k2 = 1; k2 <= nStructs(); k2++) { var s2 = struct(k2); if (s2.used && s2.done && s2.k === 10) hall = 1; }
    h += "<h4>Towards a city-state hub</h4><table>" +
      "<tr><td>Irrigated land</td><td>" + H(18) + " / 800 tiles (" + (H(18) / 36).toFixed(1) + " / 22.2 iku)</td></tr>" +
      "<tr><td>Offices filled</td><td>" + filled + " / 6</td></tr><tr><td>Council Hall</td><td>" + (hall ? "built" : "not built") + "</td></tr>" +
      "<tr><td>Grain in store</td><td>" + num(H(43)) + " / 15,000 L</td></tr></table>" +
      (H(2) ? "<p><b>Hub reached in year " + H(2) + ".</b> You may retire or carry on. " + btn("Retire as a city-state hub", "retire") + "</p>" : "");
    var SN = ["Years survived (x10)", "Generations (x50)", "Irrigated area (20 per ha)", "Canals by tier", "Offices established (x40)", "People born (x10)", "Marriages (x10)", "Peak grain store (per 100 L)", "Debt outstanding (per 100 L)", "City-state hub", "Total"];
    h += "<h4>Score</h4><table>" + SN.map(function (n2, i) { return "<tr><td>" + n2 + "</td><td>" + num(score(i)) + "</td></tr>"; }).join("") + "</table>";
  }
  if (m === 7) {
    h += '<div class="row">' + coat(56) + "<div><b>Family Ledger</b><br>House of " + esc(nm(house(1).name)) + " \u00b7 black dot on a white banner<br><span class=muted>What each member earned and spent, whom they married, and where they live now.</span></div></div>";
    h += "<table><tr><th>Name</th><th>Age</th><th>Relation</th><th>Married</th><th>Living where</th><th>Office</th><th>Earned (yr/life)</th><th>Spent (yr/life)</th><th>Heir</th></tr>";
    for (var p = 1; p <= nPeople(); p++) { var r = person(p); if (!r.st) continue;
      var where = r.st === 3 ? "ancestor, died " + r.died + " of " + CAUSE[r.cause] : r.st === 2 ? "married out" + (r.outHouse ? " to the House of " + nm(house(r.outHouse).name) : "") : r.loc === 4 ? "Sleep Chamber #" + chamberNo(r.locRef) : r.locRef ? "at the " + STRUCT[r.loc === 1 ? (struct(r.locRef).k || 3) : 3] : "Homestead";
      var spouse = r.st === 2 ? nm(r.outSpouse) : r.spouse ? pname(r.spouse) : "-";
      h += "<tr" + (r.head ? ' class="sel"' : "") + "><td>" + (r.st === 1 ? rankBadge(r.rank) + " " : "") + esc(nm(r.name)) + (r.female ? " (F)" : " (M)") + "</td><td>" + (r.st === 3 ? "\u2020" + r.age : r.age) + "</td><td>" + REL[r.rel] + ", gen " + r.gen + "</td><td>" + esc(spouse) + (r.married ? " (" + r.married + ")" : "") + "</td><td>" + esc(where) + "</td><td>" + (r.office ? OFFICE[r.office] : "-") + "</td><td>" + num(r.earnedYr) + " / " + num(r.earned) + "</td><td>" + num(r.spentYr) + " / " + num(r.spent) + "</td><td>" + (r.heir || "") + "</td></tr>"; }
    h += "</table><h4>Ledger entries</h4>" + ledgerTable(80) + "<h4>Houses</h4><p>" ;
    for (var hh = 1; hh <= nHouses(); hh++) { var ho = house(hh); if (ho.used) h += esc(nm(ho.name)) + " (" + ho.founded + ")" + (hh === 1 ? " \u2014 ours" : "") + " \u00b7 "; }
    h += "</p>";
  }
  $("deskMod").innerHTML = h;
}
function ledgerTable(max) {
  var h = '<table class="ledger"><tr><th></th><th>Year</th><th>Entry</th></tr>', n = H(42);
  for (var c = n; c >= Math.max(1, n - max); c--) { var b = OFF[10] + (c - 1) * CHRON_W;
    h += "<tr><td>" + stamp(V[b + 5]) + "</td><td>" + V[b] + "</td><td>" + esc(chron(V[b + 1], V[b + 2], V[b + 3])) + "</td></tr>"; }
  return h + "</table>";
}
function chron(k, a, b) {
  switch (k) {
    case 0: return "Birth of " + pname(a) + ", child of " + pname(b);
    case 1: return pname(a) + " married " + pname(b);
    case 2: return pname(a) + " married out" + (b ? " into the House of " + nm(house(b).name) : "");
    case 3: return pname(a) + " died of " + CAUSE[b];
    case 4: return pname(a) + " became Head of Household";
    case 5: return pname(b) + " took the office of " + OFFICE[a];
    case 6: return EVENT[a] + (b ? " (" + b + ")" : "");
    case 7: return "The holding became a city-state hub";
    case 8: return "Office unlocked: " + OFFICE[a];
    case 9: return "End of the run: " + END[a];
    case 10: return (a ? pname(a) : "A hired holder") + " left the office of " + OFFICE[b];
    case 11: return "The House of " + nm(house(1).name) + " is founded by " + pname(a) + " on the river bank";
    case 12: return "Barn ledger: " + num(a) + " L of milk and " + num(b) + " eggs this year";
  }
  return "?";
}

// ---- reports ---------------------------------------------------------
function showReport(title, body) { $("repTitle").textContent = title; $("repText").textContent = body; $("repOv").classList.add("open"); }
function closeReport() { $("repOv").classList.remove("open"); }
function download() {
  var blob = new Blob([text(2)], { type: "text/plain" }), a = document.createElement("a");
  a.href = URL.createObjectURL(blob); a.download = "smallholding-seed" + H(45) + "-year" + H(0) + ".txt"; a.click();
}
function checkEnd() {
  sync();
  if (H(40) && !ui.shownY15) { ui.shownY15 = true; stopAuto(true); showReport("First performance report (year 15)", text(1)); return true; }
  if (H(1) && !ui.shownEnd) { ui.shownEnd = true; stopAuto(); showReport("The holding has ended: " + END[H(1)], text(1) + "\n\n" + text(2)); return true; }
  return false;
}
function endYear() {
  if (H(1)) { say("The holding has ended.", true); return; }
  var r = W.sh_end_year(); act("", r);
  if (!checkEnd()) showReport("Annual report", text(0));
}
function stopAuto(pause) { if (!pause) ui.auto = false; clearInterval(ui.autoT); ui.autoT = 0; ui.autoPaused = !!pause; $("bAuto").innerHTML = "Auto: " + (ui.auto ? (pause ? "paused" : "on") : "off") + " <kbd>⇧A</kbd>"; $("bAuto").classList.toggle("on", ui.auto); }
function startAuto() {
  ui.auto = true; ui.autoPaused = false; $("bAuto").innerHTML = "Auto: on <kbd>⇧A</kbd>"; $("bAuto").classList.add("on");
  clearInterval(ui.autoT);
  ui.autoT = setInterval(function () {
    if (H(1)) { checkEnd(); stopAuto(); return; }
    W.sh_auto_year(((+$("seed").value | 0) ^ 0x5EED) >>> 0);
    refresh(); checkEnd();
  }, 220);
}

// ---- sound: a thin Web Audio synth for the Ada cue queue --------------
var AC = null, NOISE = null;
function audio() {
  if (!AC) { AC = new (window.AudioContext || window.webkitAudioContext)();
    NOISE = AC.createBuffer(1, AC.sampleRate, AC.sampleRate); var d = NOISE.getChannelData(0); for (var i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; }
  return AC;
}
function tone(f, dur, type, vol, f2, delay) {
  var a = audio(), t0 = a.currentTime + (delay || 0), o = a.createOscillator(), g = a.createGain();
  o.type = type || "sine"; o.frequency.setValueAtTime(f, t0); if (f2) o.frequency.exponentialRampToValueAtTime(f2, t0 + dur);
  g.gain.setValueAtTime(0.0001, t0); g.gain.exponentialRampToValueAtTime(vol || 0.15, t0 + 0.01); g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
  o.connect(g).connect(a.destination); o.start(t0); o.stop(t0 + dur + 0.02);
}
function noise(dur, freq, vol, q) {
  var a = audio(), s = a.createBufferSource(), f = a.createBiquadFilter(), g = a.createGain(), t0 = a.currentTime;
  s.buffer = NOISE; f.type = "bandpass"; f.frequency.value = freq; f.Q.value = q || 1;
  g.gain.setValueAtTime(vol, t0); g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
  s.connect(f).connect(g).connect(a.destination); s.start(t0); s.stop(t0 + dur);
}
var CUES = [
  function () { tone(220, 0.12, "square", 0.06, 110); noise(0.15, 800, 0.08); },        // gate
  function () { noise(0.6, 500, 0.06, 0.7); },                                           // water
  function () { noise(0.08, 200, 0.18, 2); noise(0.08, 160, 0.12, 2); },                 // dig
  function () { tone(523, 0.18, "triangle", 0.12); tone(659, 0.18, "triangle", 0.12, 0, 0.12); tone(784, 0.3, "triangle", 0.12, 0, 0.24); }, // harvest
  function () { tone(196, 0.5, "sine", 0.14); tone(294, 0.6, "sine", 0.1, 0, 0.15); },    // year advance
  function () { tone(880, 0.12, "square", 0.08); tone(660, 0.18, "square", 0.08, 0, 0.14); }, // alert
  function () { tone(988, 0.2, "sine", 0.08, 1318); },                                   // birth
  function () { tone(220, 0.8, "sine", 0.1, 147); },                                     // death
  function () { noise(0.06, 1200, 0.1, 3); tone(330, 0.1, "square", 0.04, 0, 0.05); },   // build
  function () { noise(0.03, 300, 0.025, 1); },                                           // step
  function () { tone(440, 0.08, "triangle", 0.1); tone(554, 0.12, "triangle", 0.1, 0, 0.08); }, // dispense
  function () { noise(0.25, 250, 0.1, 0.8); }                                            // compost
];
function playCues() {
  var n = W.sh_cue_count(), seen = {};
  ui.cueN = n;
  if (ui.sound && n) { for (var i = 1; i <= n; i++) { var c = W.sh_cue(i); if (!seen[c] && CUES[c]) { seen[c] = 1; try { CUES[c](); } catch (e) { } } } }
  W.sh_cue_clear();
}

// ---- frame -----------------------------------------------------------
function refresh() {
  var t0 = performance.now();
  sync(); buildSpecial(); buildPeople();
  if (ui.view === "term") drawTerm(); else drawIso();
  drawHud(); drawStatus(); drawSelection(); drawDesk(); playCues();
  ui.frameMs = performance.now() - t0;
  if (ui.diag) drawDiag();
}
function drawDiag() {
  var hx = function (v) { return (v >>> 0).toString(16).padStart(8, "0"); };
  $("diag").textContent = "F9 diagnostics  " + (ui.version || "") + "\nHead of Household " + nm(person(H(12)).name) + "\nseed " + H(45) + "  band " + H(25) + "  year " + H(0) + "  ended " + H(1) +
    "\nstate hash " + hx(W.sh_hash_hi()) + hx(W.sh_hash_lo()) + "\nactions " + H(46) + "  segments " + H(39) + "  works " + H(36) +
    "\nview " + V.length + " ints  frame " + ui.frameMs.toFixed(1) + " ms  cues " + (ui.cueN || 0) +
    "\n@ " + H(26) + "," + H(27) + " facing " + H(28) + "," + H(29) + "  last act " + H(30) + "/" + H(31) +
    "\nunits fam " + H(15) + " gang " + H(16) + " field " + H(17) + "\nbarn goats " + H(48) + " poultry " + H(49) + "  milk " + store(10) + " L eggs " + store(11) + "  milk/eggs last year " + rep(OFF[13] - 3) + "/" + rep(OFF[13] - 2) + "  grain saved " + rep(OFF[13] - 1) + "  gear " + GEAR[H(50)] + "\nrooms: chambers " + roomCount(15) + " dining " + roomCount(16) + " washroom " + roomCount(17) + " prayer " + roomCount(18) + "  morale " + H(54) + "% (drop " + H(57) + ", lift " + H(58) + ")  rested " + H(55) + "  illness " + H(56) + "%  homestead sleepers " + H(59) + "\n" + text(5).trim() + "\nlast error: " + (ui.lastErr || "-");
}
var IMSG = ["Nothing here to use.", "Food Dispenser", "Waste composted", "The waste pit is empty.", "Well", "Gate turned", "Building", "Plot", "Canal", "The river.", "", "", "", "", ""];
function interact() {
  var r = W.interact(); sync();
  var amt = H(31), m = IMSG[r] || "";
  if (r === 1) { ui.sel = { disp: 1 }; m = "Food Dispenser: check and dispense rations."; }
  if (r === 2) m = "Composted " + amt + " units of waste; nearby plots gain fertility.";
  if (r === 4) m = "Brick-lined well: lifts " + amt + " units a season.";
  if (r === 5) m = "Head-Gate turned to " + GATE[amt] + ".";
  if (r === 6) m = "Building in " + amt + "% condition.";
  if (r === 7) m = "Plot, salinity " + amt + ".";
  if (r === 8) m = "Canal, silt " + amt + "%.";
  if (r === 10) { m = personLine(amt); ui.sel = { person: amt }; }
  if (r === 1) m += " Milk " + num(store(10)) + " L, eggs " + num(store(11)) + " in store (worth " + num(H(52)) + " L of grain to the household).";
  if (r === 11) m = "You open the door ( / ).";
  if (r === 12) m = "You close the door ( + ).";
  if (r === 15) m = rackMsg();
  if (r === 16 || r === 17) m = tendMsg(r);
  if (r === 18) m = "Inside the Barn: " + H(48) + " milk goats and " + H(49) + " laying birds.";
  if (r === 19) m = "Equipment Room. Carrying: " + GEAR[H(50)] + ".";
  if (r === 20) { var sl = sleepers(amt); m = roomName(amt) + ": you rest a moment and check the occupants \u2014 " + (sl.length ? sl.join(" and ") + " sleep here." : "both beds are free."); }
  if (r === 21) m = "Shared Dining Hall: you share a meal at the hearth. Food need -10%, household morale " + amt + "%.";
  if (r === 22) m = "Shared Toilets / Washroom: you wash up. Illness deaths now at " + amt + "% of the usual.";
  if (r === 23) m = "Shared Prayer Room: you offer a quiet prayer. Household morale " + amt + "%.";
  if (r === 13) m = "Inside the homestead: " + amt + " of the household at home.";
  if (r === 14) m = "Someone is standing in the doorway; the door stays open.";
  say(m); refresh();
}
function rackMsg() { var g = H(50); return g ? "You take the " + GEAR[g] + " from the tool rack." : "Hands free: you stow the gear on the tool rack."; }
function tendMsg(r) { return r === 16 ? "You tend the milk goats (" + H(48) + "): milk " + num(store(10)) + " L in store; this year's milk +" + H(51) + "%." : "You check the ducks and hens (" + H(49) + "): " + num(store(11)) + " eggs in store; this year's eggs +" + H(51) + "%."; }
function move(dx, dy) {
  var r = W.move_player(dx, dy); ui.follow = true; sync();
  if (r === 1) say("You push the door open ( / ).");
  else if (r === 3) say(rackMsg());
  else if (r === 4) say(tendMsg(H(30)));
  else if (r === 2) { buildPeople(); say(personLine(H(31))); ui.sel = { person: H(31) }; }
  else if (r < 0 && r !== -1) say(ERR[r] || "blocked", true);
  refresh();
}

function newGame() {
  stopAuto(); ui.shownY15 = false; ui.shownEnd = false; ui.sel = null; ui.pick = null; ui.follow = true;
  W.sh_founder_clear();
  var fname = ($("founder").value || "").trim(), bytes = new TextEncoder().encode(fname), n = 0;
  while (n < fname.length && new TextEncoder().encode(fname.slice(0, n + 1)).length <= 24) n++;
  new TextEncoder().encode(fname.slice(0, n)).forEach(function (b) { W.sh_founder_char(b); });
  W.sh_new((+$("seed").value | 0) >>> 0, +$("band").value); W.sh_founder_clear(); W.sh_cue_clear();
  NAMES[64] = text(3, 64);
  refresh(); say("A new holding on the river bank. " + nm(person(H(12)).name) + " stands on the track at the door of the family compound: homestead, Equipment Room and Barn.");
}

// ---- input -----------------------------------------------------------
var KEYS = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0], w: [0, -1], s: [0, 1], a: [-1, 0], d: [1, 0],
  k: [0, -1], j: [0, 1], h: [-1, 0], l: [1, 0], y: [-1, -1], u: [1, -1], b: [-1, 1], n: [1, 1] };
function onKey(e) {
  var tag = (e.target.tagName || "").toLowerCase();
  if (tag === "input" && e.target.type !== "range" || tag === "select") { if (e.key === "Escape") e.target.blur(); if (e.key === "Enter" && (e.target.id === "founder" || e.target.id === "seed")) { newGame(); e.target.blur(); } return; }
  if (e.key === "F9") { ui.diag = !ui.diag; $("diag").style.display = ui.diag ? "block" : "none"; refresh(); e.preventDefault(); return; }
  if (e.key === "Escape") { if ($("repOv").classList.contains("open")) { closeReport(); if (ui.auto && ui.autoPaused) startAuto(); } else if (ui.desk) closeDesk(); else ui.pick = null; e.preventDefault(); return; }
  if (e.key === "Tab" || e.key === "o" || e.key === "O") { ui.desk ? closeDesk() : openDesk(); e.preventDefault(); return; }
  if (ui.desk && e.key >= "1" && e.key <= "7") { ui.mod = +e.key; drawDesk(); return; }
  if (e.shiftKey && KEYS[e.key] && e.key.indexOf("Arrow") === 0) { var p = KEYS[e.key]; ui.follow = false;
    if (ui.view === "term") { ui.panX += p[0] * 4; ui.panY += p[1] * 4; } else { ui.isoOX -= p[0] * 60; ui.isoOY -= p[1] * 60; } refresh(); e.preventDefault(); return; }
  var key = e.key.length === 1 ? e.key.toLowerCase() : e.key;
  if (e.key === "L") { openDesk(7); return; }
  if (key === "e" || key === " ") { interact(); e.preventDefault(); return; }
  if (key === "v" && !e.ctrlKey) { toggleView(); return; }
  if (key === "m") { toggleLayer(); return; }
  if (e.key === "Y") { endYear(); return; }
  if (e.key === "A") { ui.auto ? stopAuto() : startAuto(); return; }
  if (e.key === "S") { toggleSound(); return; }
  if (key === "c") { ui.follow = true; refresh(); return; }
  if (key === "z" && !e.ctrlKey && !e.metaKey) { toggleZones(); return; }
  if (key === "+" || key === "=") { zoom(1); return; }
  if (key === "-") { zoom(-1); return; }
  if (KEYS[key] && !e.ctrlKey && !e.metaKey) { move(KEYS[key][0], KEYS[key][1]); e.preventDefault(); }
}
function zoom(d) { if (ui.view === "term") ui.zoom = Math.max(0, Math.min(FONTS.length - 1, ui.zoom + d)); else ui.isoZoom = Math.max(0.5, Math.min(4, ui.isoZoom * (d > 0 ? 1.25 : 0.8))); refresh(); }
function toggleView() { ui.view = ui.view === "term" ? "iso" : "term"; $("term").style.display = ui.view === "term" ? "block" : "none"; $("iso").style.display = ui.view === "iso" ? "block" : "none"; $("bView").innerHTML = "View: " + (ui.view === "term" ? "Terminal" : "Isometric") + " <kbd>V</kbd>"; refresh(); }
function toggleZones() { ui.zones = !ui.zones; $("bZones").innerHTML = "Zones: " + (ui.zones ? "on" : "off") + " <kbd>Z</kbd>"; $("bZones").classList.toggle("on", ui.zones); refresh(); }
function toggleLayer() { ui.layer = ui.layer === "hold" ? "canal" : "hold"; $("bLayer").innerHTML = "Map: " + (ui.layer === "hold" ? "Holding" : "Canal works") + " <kbd>M</kbd>"; refresh(); }
function toggleSound() { ui.sound = !ui.sound; if (ui.sound) { audio().resume(); tone(660, 0.1, "sine", 0.08); } $("bSound").innerHTML = "Sound: " + (ui.sound ? "on" : "off") + " <kbd>⇧S</kbd>"; $("bSound").classList.toggle("on", ui.sound); }

function wire() {
  document.addEventListener("keydown", onKey);
  document.addEventListener("click", function (e) { var b = e.target.closest("[data-fn]"); if (b && !b.disabled) runFn(b.getAttribute("data-fn")); });
  document.addEventListener("change", function (e) { var r = e.target.getAttribute && e.target.getAttribute("data-range"); if (r) onRange(r, e.target.value); });
  $("bDesk").onclick = function () { ui.desk ? closeDesk() : openDesk(); };
  $("bLedger").onclick = function () { openDesk(7); };
  $("deskClose").onclick = closeDesk;
  $("deskOv").addEventListener("mousedown", function (e) { if (e.target.id === "deskOv") closeDesk(); });
  $("repClose").onclick = function () { closeReport(); if (ui.auto && ui.autoPaused) startAuto(); };
  $("repDl").onclick = download;
  $("bView").onclick = toggleView; $("bLayer").onclick = toggleLayer; $("bZones").onclick = toggleZones;
  $("bYear").onclick = endYear; $("bAuto").onclick = function () { ui.auto ? stopAuto() : startAuto(); };
  $("bSound").onclick = toggleSound; $("bNew").onclick = newGame;
  $("bAct").onclick = interact; $("bCentre").onclick = function () { ui.follow = true; refresh(); };
  $("zIn").onclick = function () { zoom(1); }; $("zOut").onclick = function () { zoom(-1); };
  document.querySelectorAll("#dpad [data-d]").forEach(function (b) { b.onclick = function () { var p = b.getAttribute("data-d").split(","); move(+p[0], +p[1]); }; });
  $("tool").onchange = function () { ui.tool = $("tool").value; toolOpts(); refresh(); };
  var drag = null;
  function down(e) { drag = { x: e.clientX, y: e.clientY, px: ui.panX, py: ui.panY, ox: ui.isoOX, oy: ui.isoOY, moved: false }; }
  function mv(e, getTile) {
    if (drag && (e.buttons & 1)) {
      var dx = e.clientX - drag.x, dy = e.clientY - drag.y;
      if (Math.abs(dx) + Math.abs(dy) > 6) { drag.moved = true; ui.follow = false;
        if (ui.view === "term") { var d = termDims(); ui.panX = drag.px - Math.round(dx / d.cw); ui.panY = drag.py - Math.round(dy / d.ch); }
        else { ui.isoOX = drag.ox + dx; ui.isoOY = drag.oy + dy; }
        refresh(); }
      return;
    }
    var p = getTile(e), tip = $("tip");
    if (p) { tip.style.display = "block"; tip.textContent = describe(p.x, p.y); tip.style.left = (e.clientX + 14) + "px"; tip.style.top = (e.clientY + 14) + "px"; }
    else tip.style.display = "none";
    if (ui.view === "iso" && (!ui.hover || !p || ui.hover.x !== p.x || ui.hover.y !== p.y)) { ui.hover = p; drawIso(); }
  }
  function up(e, getTile) { if (drag && !drag.moved) clickTile(getTile(e)); drag = null; }
  var term = $("term"), iso = $("iso");
  term.addEventListener("mousedown", down); term.addEventListener("mousemove", function (e) { mv(e, termTile); }); term.addEventListener("mouseup", function (e) { up(e, termTile); });
  iso.addEventListener("mousedown", down); iso.addEventListener("mousemove", function (e) { mv(e, isoTile); }); iso.addEventListener("mouseup", function (e) { up(e, isoTile); });
  [term, iso].forEach(function (el) { el.addEventListener("mouseleave", function () { $("tip").style.display = "none"; });
    el.addEventListener("wheel", function (e) { zoom(e.deltaY < 0 ? 1 : -1); e.preventDefault(); }, { passive: false }); });
  window.addEventListener("resize", refresh);
}

async function boot() {
  var bytes = await (await fetch("smallholding.wasm")).arrayBuffer();
  var res = await WebAssembly.instantiate(bytes, { env: {
    sh_abort: function (line) { ui.lastErr = "Ada run-time check failed (line " + line + ")"; throw new Error(ui.lastErr); },
    __gnat_put_exception: function () { } } });
  W = res.instance.exports; MEM = W.memory;
  for (var i = 0; i <= 14; i++) OFF[i] = W.sh_off(i);
  for (var k = 1; k <= 33; k++) NAMES[k] = text(3, k);
  fetch("version.txt", { cache: "no-store" }).then(function (r) { return r.ok ? r.text() : ""; }).then(function (t) { var v = t.trim(); $("stamp").textContent = v.split(" ")[0] || v; $("stamp").title = v; ui.version = v; }).catch(function () { });
  wire(); toolOpts(); newGame();
}
boot().catch(function (e) { document.body.insertAdjacentHTML("afterbegin", '<p class="err" style="padding:10px">The game could not start: ' + esc(e.message) + "</p>"); });
