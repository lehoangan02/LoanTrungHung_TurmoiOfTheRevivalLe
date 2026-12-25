// Ha Tien, 1785, as a Dong Ho print: a scene for the huashu-art-motion engine (scripts/engine).
// Modelled on the village's battle print of Thanh Giong. Colour blocks print first, the black key block last.
SCENES['dongho_hatien'] = (() => {
const W = 1920, H = 1080, TAU = Math.PI * 2, DUR = 15.5;
const INK = '#1c1512', RED = '#8e3224', GREEN = '#22503a', LEAF = '#5d7a46', YEL = '#c8862c', PINK = '#e2b3a8',
      SKIN = '#f0d3bd', BROWN = '#4b2b21', WHITE = '#f4eee2', BLUE = '#2b6f8c', PAPER = '#e8dfd3';
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const lerp = (a, b, t) => a + (b - a) * t;
const ss = t => { t = clamp(t); return t * t * (3 - 2 * t); };
const rng = s => U.rng(s);
const mk = () => PAINT.canvas(W, H);
const colours = [RED, GREEN, LEAF, YEL, PINK, SKIN, BROWN, WHITE, BLUE];
let out, plates, key, tmp, paper, wear, inked, spare, mask, moved;
// ---------- geometry ----------
function smooth(p, closed = true, n = 10) {
  const out = [], m = p.length, at = i => closed ? p[(i + m) % m] : p[clamp(i, 0, m - 1)];
  for (let i = 0; i < (closed ? m : m - 1); i++) {
    const a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
    for (let s = 0; s < n; s++) {
      const t = s / n;
      out.push([0, 1].map(k => .5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3)));
    }
  }
  if (!closed) out.push(p[m - 1]);
  return out;
}
const path = (g, q, close) => { g.beginPath(); q.forEach((p, i) => i ? g.lineTo(p[0], p[1]) : g.moveTo(p[0], p[1])); if (close) g.closePath(); };
// carved line: width wanders like a hand-cut block; tapered when open
function carve(q, w, { closed = false, seed = 1, col = INK, g = key } = {}) {
  const r = rng(seed * 7919), n = q.length; let k = 1;
  g.strokeStyle = col; g.lineCap = 'round';
  for (let i = 0; i < (closed ? n : n - 1); i++) {
    k = clamp(k + (r() - .5) * .22, .7, 1.3);
    const taper = closed ? 1 : .35 + .65 * Math.sin(Math.PI * clamp((i + .5) / (n - 1), .04, .96)) ** .5;
    g.lineWidth = w * k * taper;
    g.beginPath(); g.moveTo(q[i][0], q[i][1]); g.lineTo(q[(i + 1) % n][0], q[(i + 1) % n][1]); g.stroke();
  }
}
const line = (pts, w = 4, seed = 1, col = INK) => carve(smooth(pts, false), w, { seed, col });
// a filled, outlined form: knocks out whatever is behind it on every plate
function form(pts, col, { w = 7, sharp = false, seed = 1 } = {}) {
  const q = sharp ? pts : smooth(pts);
  for (const g of [...Object.values(plates), key]) { g.globalCompositeOperation = 'destination-out'; path(g, q, true); g.fill(); g.globalCompositeOperation = 'source-over'; }
  if (col) { const g = plates[col]; g.fillStyle = col; path(g, q, true); g.fill(); }
  if (w) carve(sharp ? smooth(pts, true, 1) : q, w, { closed: true, seed });
}
const ring = (x, y, rx, ry, n = 14, rot = 0) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU; return [x + Math.cos(a) * rx * Math.cos(rot) - Math.sin(a) * ry * Math.sin(rot), y + Math.cos(a) * rx * Math.sin(rot) + Math.sin(a) * ry * Math.cos(rot)]; });
// a limb or sleeve through joints with a width at each
function limb(joints, widths, col, seed = 1, w = 7) { form(outline(joints, widths), col, { seed, w }); }
function outline(joints, widths, flat = false) {
  const L = [], R = [];
  joints.forEach((p, i) => {
    const a = joints[Math.max(0, i - 1)], b = joints[Math.min(joints.length - 1, i + 1)];
    const dx = b[0] - a[0], dy = b[1] - a[1], d = Math.hypot(dx, dy) || 1, h = widths[i] / 2;
    L.push([p[0] - dy / d * h, p[1] + dx / d * h]); R.push([p[0] + dy / d * h, p[1] - dx / d * h]);
  });
  const end = joints.length - 1, cap = (p, q, k) => [p[0] + (p[0] - q[0]) / Math.hypot(p[0] - q[0], p[1] - q[1]) * widths[k] * .4, p[1] + (p[1] - q[1]) / Math.hypot(p[0] - q[0], p[1] - q[1]) * widths[k] * .4];
  const tip = flat ? [L[end], L[end], R[end], R[end]] : [cap(joints[end], joints[end - 1], end)];   // flat: a sleeve's cuff
  return [...L.slice(0, flat ? end : undefined), ...tip, ...R.reverse().slice(flat ? 1 : 0), cap(joints[0], joints[1], 0)];
}
// a whole arm as one shape that bends softly: shoulder, elbow, wrist
function arm(a, e, b, [wa, we, wb], col, seed, folded = false, cuff = false) {   // folded: bent so tight that the inner edges cross, so print it merged
  const mix = (p, q, f) => [lerp(p[0], q[0], f), lerp(p[1], q[1], f)];
  const c = mix(a, e, .55), d = mix(e, b, .45), pts = [a, mix(a, e, .3)], w = [wa, lerp(wa, we, .3)];
  for (let i = 0; i <= 6; i++) { const f = i / 6; pts.push(mix(mix(c, e, f), mix(e, d, f), f)); w.push(lerp(lerp(wa, we, .55), lerp(we, wb, .45), f)); }
  pts.push(mix(e, b, .75), b); w.push(lerp(we, wb, .75), wb);
  if (folded) merged([smooth(outline(pts, w, cuff))], col, 6, seed); else form(outline(pts, w, cuff), col, { seed, w: 7 });
}
// several overlapping parts printed as one shape: one outline round the lot, nothing drawn where they overlap
function merged(parts, col, w, seed) {
  parts.forEach((q, i) => carve(q, w * 2, { closed: true, seed: seed + i }));
  const cut = (g, q, grow) => { g.globalCompositeOperation = 'destination-out'; path(g, q, true); g.fill(); if (grow) { g.lineWidth = w - 2; g.stroke(); } g.globalCompositeOperation = 'source-over'; };
  for (const q of parts) { cut(key, q); Object.values(plates).forEach(g => cut(g, q, true)); }
  const g = plates[col]; g.fillStyle = g.strokeStyle = col; g.lineWidth = w - 2;       // the colour runs a little under the black line
  for (const q of parts) { path(g, q, true); g.fill(); g.stroke(); }
}
// a right hand seen from the back, holding something: one silhouette, with cut lines between the fingers.
// ang points from the wrist to the knuckles, from is the way the forearm runs, the thumb is on the -v side of u,
// curl bends the fingers towards the thumb side, len shortens them where they turn away round the thing held.
function grip(wx, wy, ang, from, { curl = 0, len = 1, size = 1, thumb = [[14, -14], [40, -44], [70, -54]] } = {}, seed = 1) {
  const c = Math.cos(ang) * size, d = Math.sin(ang) * size, R = ([u, v]) => [wx + u * c - v * d, wy + u * d + v * c];
  const bend = (u, v) => { const k = Math.max(0, u - 56) * len, a = curl * k / 70; return [Math.min(u, 56) + k * Math.cos(a), v + k * Math.sin(a)]; };
  const digit = (js, ws) => smooth(outline(js.map(R), ws.map(w => w * size)));
  const base = (u, v) => { const e = from - ang; return [u * Math.cos(e) - v * Math.sin(e), u * Math.sin(e) + v * Math.cos(e)]; };
  const fingers = [[-26, 116], [-8, 128], [10, 122], [26, 104]];
  merged([
    smooth([base(-5, -15), base(8, -20), [16, -22], [36, -33], [64, -34], [74, 0], [64, 34], [34, 32], base(8, 20), base(-5, 15), base(-9, 0)].map(R)),
    ...fingers.map(([v, tip]) => digit([bend(50, v), bend(lerp(50, tip, .5), v * 1.04), bend(tip, v)], [21, 20, 16])),
    digit(thumb, [30, 23, 16]),
    smooth(ring(24, 0, 24, 20).map(R)),                              // fills the middle, so no line shows where the parts meet
  ], SKIN, 5, seed);
  for (let i = 0; i < 3; i++) {                                      // cuts between the fingers, from the knuckles out
    const v = [-17, 1, 18][i], e = [120, 122, 108][i];
    line([bend(62, v), bend(lerp(62, e, .5), v * 1.04), bend(e, v)].map(R), 6, seed + 30 + i);
  }
}
function ik(a, b, l1, l2, side) {
  let dx = b[0] - a[0], dy = b[1] - a[1]; const d = clamp(Math.hypot(dx, dy), 1, l1 + l2 - 1), base = Math.atan2(dy, dx);
  const k = Math.acos(clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1));
  return [a[0] + Math.cos(base + side * k) * l1, a[1] + Math.sin(base + side * k) * l1];
}

// ---------- people ----------
function hand(x, y, a, flip, seed) {
  const R = ([u, v]) => [x + u * Math.cos(a) - v * flip * Math.sin(a), y + u * Math.sin(a) + v * flip * Math.cos(a)];
  form([[-34, -22], [8, -28], [46, -16], [58, -2], [44, 6], [56, 16], [40, 24], [46, 32], [22, 34], [-30, 24]].map(R), SKIN, { seed, w: 6 });
  line([[2, -4], [26, -2], [46, 8]].map(R), 4, seed + 1); line([[0, 12], [22, 14], [38, 23]].map(R), 4, seed + 2);
  line([[-6, -16], [12, -12], [26, -16]].map(R), 3.5, seed + 3);
}
// three-quarter face looking right, the way the prints cut it: long eyes, arched brows, small red mouth
function face(x, y, s, { worried = false, moustache = false, scarf = RED, seed = 1, tail = 0 } = {}) {
  const P = (u, v) => [x + u * s, y + v * s], Q = a => a.map(p => P(p[0], p[1]));
  // the knot tail goes first: the head and headscarf cover its root, and it moves only with them
  form(Q([[-76 - tail * 30, -6], [-108 - tail * 46, 40 + tail * 18], [-84 - tail * 40, 44], [-58, 10]]), scarf, { seed: seed + 13 });
  form(Q([[-62, -44], [-10, -74], [48, -62], [68, -22], [72, 8], [66, 44], [38, 74], [2, 84], [-36, 68], [-62, 28]]), SKIN, { seed });
  for (const [ex, k] of [[-2, 1], [46, .78]]) {
    line(Q([[ex - 24 * k, -26 + (worried ? 6 : -2)], [ex - 4, -34 - (worried ? 2 : 4)], [ex + 20 * k, -26 - (worried ? 9 : -2)]]), 6 * s, seed + ex + 100);
    line(Q([[ex - 20 * k, -6], [ex - 2, -15], [ex + 18 * k, -8], [ex + 27 * k, -13]]), 4.5 * s, seed + ex + 101);
    line(Q([[ex - 16 * k, -3], [ex, 2], [ex + 14 * k, -4]]), 2.5 * s, seed + ex + 102);
    key.fillStyle = INK; key.beginPath(); key.arc(...P(ex + 2, -6), 6.5 * s * k, 0, TAU); key.fill();
  }
  line(Q([[24, -20], [30, 6], [42, 22], [32, 30], [18, 26]]), 4 * s, seed + 5);
  plates[PINK].fillStyle = PINK; path(plates[PINK], smooth(ring(...P(-20, 30), 17 * s, 13 * s)), true); plates[PINK].fill();
  form(Q([[2, 48], [16, 43], [23, 47], [31, 43], [42, 47], [24, 60]]), RED, { w: 3.5 * s, seed: seed + 6 });
  line(Q([[4, 49], [22, 52], [40, 48]]), 2.5 * s, seed + 7);
  if (moustache) { line(Q([[22, 38], [2, 40], [-10, 56]]), 5 * s, seed + 8); line(Q([[26, 38], [46, 40], [56, 54]]), 5 * s, seed + 9); line(Q([[14, 70], [20, 84], [18, 96]]), 4 * s, seed + 10); }
  // ear
  form(Q([[-60, -10], [-46, -12], [-40, 6], [-48, 24], [-62, 16]]), SKIN, { seed: seed + 11, w: 5 });
  line(Q([[-56, 0], [-48, 2], [-52, 14]]), 3 * s, seed + 12);
  // wrapped headscarf with fold cuts
  form(Q([[-70, -18], [-68, -62], [-22, -98], [36, -96], [74, -66], [76, -40], [34, -54], [-20, -52]]), scarf, { seed: seed + 14 });
  for (let i = 0; i < 4; i++) line(Q([[-58 + i * 12, -44 - i * 7], [-10 + i * 14, -72 - i * 3], [46 + i * 6, -66 + i * 3]]), 3.5 * s, seed + 20 + i);
}

// Tri wading, Anh riding piggyback: rider's arms over the shoulders and across the chest, carrier's arms
// hooked under the rider's knees. The legs never cross, so both always read.
const WATER = 955;
// Tri walks: a planted foot stays where it is on the river bed while the body passes over it, then lifts
// behind and swings through (after Muybridge's walking man). STRIDE follows from the speed, so feet never slide.
const CYCLE = 2.4, DUTY = .62, FROM = -340, SHOT = DUR, TO = FROM + 340 / 3 * SHOT, STRIDE = (TO - FROM) / SHOT * DUTY * CYCLE / 2;
function gait(ph) {                                                // ph in turns → [x from under the hip, lift 0..1]
  const u = ((ph % 1) + 1) % 1;
  if (u < DUTY) return [STRIDE - 2 * STRIDE * u / DUTY, 0];
  const s = (u - DUTY) / (1 - DUTY);
  return [-STRIDE + 2 * STRIDE * ss(s), Math.sin(Math.PI * s ** .75)];
}
function figures(p, t) {
  const bob = Math.cos(p * TAU * 2) * 8, lag = Math.cos((p - .09) * TAU * 2) * 9;
  const T = (u, v) => [u, v + bob], A = (u, v) => [u, v + lag];
  const wet = [];                                                  // where each shin meets the water
  function leg(hx, fx, ph, col, seed) {
    const [dx, up] = gait(ph), h = T(hx, 705), f = [fx + dx, 1178 - up * 150], k = ik(h, f, 245, 246, -1);
    limb([k, [lerp(k[0], f[0], .5), lerp(k[1], f[1], .5)], f], [80, 66, 46], SKIN, seed + 1);
    limb([h, k], [112, 78], col, seed);
    wet.push(lerp(k[0], f[0], clamp((WATER - 30 - k[1]) / (f[1] - k[1]))));
  }
  leg(812, 848, p, YEL, 30);                                       // far leg
  form([T(748, 662), T(872, 658), T(876, 694), T(748, 700)], YEL, { seed: 38, w: 0 });
  leg(764, 790, p + .5, YEL, 36);                                  // near leg, half a step behind
  // Tri's torso, leaning forward under the load
  const back = [T(722, 660), T(732, 560), T(796, 458), T(884, 420), T(952, 458), T(950, 560), T(890, 668), T(860, 690), T(752, 690)];
  form(back, BROWN, { seed: 40 });
  // Anh: chest against Tri's back
  form([A(640, 478), A(682, 394), A(778, 366), A(852, 398), A(856, 446), A(806, 528), A(780, 610), A(796, 690), A(732, 712), A(688, 694), A(650, 706), A(616, 632), A(618, 548)], GREEN, { seed: 63 });
  line([A(770, 500), A(734, 590), A(708, 668)], 4, 65);
  // Anh's near leg: thigh forward and up round the waist, knee, a shin as long as the thigh, a foot
  // layers, back to front: shin, thigh, trouser leg, foot, then the carrier's arm and hand
  // the rider's shin hangs down and a little back from the knee
  limb([A(925, 650), A(915, 768), A(902, 884)], [82, 62, 40], SKIN, 61);
  arm(A(682, 660), A(936, 646), A(915, 752), [116, 96, 66], LEAF, 60, true);        // thigh, knee and trouser leg in one piece
  form([A(882, 873), A(918, 867), A(942, 885), A(976, 895), A(982, 909), A(966, 916), A(910, 915), A(882, 897)], SKIN, { seed: 62 });
  for (const u of [950, 962, 972]) line([A(u, 903), A(u - 3, 914)], 3, u);    // toes
  // the carrier's arm, traced from An's lines: elbow out behind, forearm forward under the thigh
  // his hand comes out of the sleeve, heel under the thigh, fingers up round it, thumb on the near side
  grip(...T(803, 691), -.3, .53, { curl: -.68, len: .86, size: .94, thumb: [[16, -10], [32, -40], [42, -64]] }, 690);
  arm(T(874, 450), T(640, 580), T(800, 690), [90, 68, 46], BROWN, 66, false, true);
  // heads
  face(806, 262 + lag, 1.08, { worried: true, scarf: GREEN, seed: 80, tail: .5 });
  // the rider's arm, traced the same way: down across the chest to a low elbow, forearm up to the collar.
  // The hand lies on the carrier's collar; his jaw and scarf are drawn after it, so they cover the fingertips
  { const q = smooth([T(822, 446), T(850, 428), T(880, 426), T(898, 428), T(914, 434), T(926, 470), T(905, 520), T(850, 520), T(815, 480)]);   // the shoulder is one cloth with the back: no seam
    key.globalCompositeOperation = "destination-out"; path(key, q, true); key.fill(); key.globalCompositeOperation = "source-over";
    plates[BROWN].fillStyle = BROWN; path(plates[BROWN], q, true); plates[BROWN].fill(); }
  // the rider's arm hugs: down over the shoulder, forearm across the chest, his right hand flat on it (we see its
  // back, thumb on top). The fingers go on round the far side, so the carrier's chest hides the tips
  const within = (q, fn) => { all(g => { g.save(); path(g, q, true); g.clip(); }); fn(); all(g => g.restore()); };
  within(smooth(back), () => grip(...A(859, 521), .02, .0, { curl: .2, size: .86, thumb: [[14, -14], [39, -41], [68, -54]] }, 730));
  within([T(925, 440), T(990, 440), T(990, 600), T(925, 600)], () => carve(smooth(back), 7, { closed: true, seed: 40 }));   // chest edge over the fingers
  form(outline([A(760, 414), A(763, 456), A(772, 495), A(795, 521), A(828, 526), A(863, 520)], [74, 66, 60, 56, 50, 42], true), LEAF, { seed: 70 });
  face(978, 356 + bob, 1.14, { moustache: true, scarf: RED, seed: 120, tail: .5 });
  return wet;
}
// ---------- plants ----------
function frond(x, y, len, ang, col, seed, sway) {
  const tip = [x + Math.cos(ang + sway) * len, y + Math.sin(ang + sway) * len];
  const mid = [x + Math.cos(ang + sway * .5 - .16) * len * .56, y + Math.sin(ang + sway * .5 - .16) * len * .56];
  const nx = -(tip[1] - y) / len, ny = (tip[0] - x) / len, P = (p, k) => [p[0] + nx * k, p[1] + ny * k];
  form([[x, y], P(mid, -44), tip, P(mid, 48)], col, { seed, w: 6 });
  line([[x, y], mid, tip], 5, seed + 1);
  for (let i = 1; i < 10; i++) {
    const u = i / 10, c = u < .56 ? [lerp(x, mid[0], u / .56), lerp(y, mid[1], u / .56)] : [lerp(mid[0], tip[0], (u - .56) / .44), lerp(mid[1], tip[1], (u - .56) / .44)];
    const w = 38 * Math.sin(u * Math.PI), f = [(tip[0] - x) / len * 34, (tip[1] - y) / len * 34];
    line([c, [c[0] + f[0] + nx * w, c[1] + f[1] + ny * w]], 2.8, seed + i); line([c, [c[0] + f[0] - nx * w, c[1] + f[1] - ny * w]], 2.8, seed + 20 + i);
  }
}
function palms(t) {
  const s = i => Math.sin(t * 1.7 + i * 1.3) * .045;
  [[-2.02, 380, GREEN], [-1.66, 450, LEAF], [-1.2, 370, GREEN], [-.8, 260, LEAF], [-2.5, 280, LEAF]].forEach(([a, l, c], i) => frond(1770, 1000, l, -Math.PI - a, c, 200 + i * 40, s(i)));
}
// ---------- the river ----------
// after the carp print: a flat blue wash, fine wavy lines and tufts of weed
function ripples(t, x0, y0, x1, y1, seed, gap = 62) {
  const r = rng(seed);
  for (let y = y0, row = 0; y < y1; y += gap * (.55 + .45 * (y - 540) / 500), row++) {
    for (let i = 0; i < 11; i++) {
      const L = 50 + r() * 120, x = x0 + ((r() * (x1 - x0) - t * (26 + row * 7)) % (x1 - x0) + (x1 - x0)) % (x1 - x0), yy = y + r() * 22 + Math.sin(t * 3 + i + row) * 3;
      const q = Array.from({ length: 13 }, (_, k) => [x + L * k / 12, yy + Math.sin(k / 12 * TAU * 1.5) * 5]);
      carve(q, 2.6, { seed: seed + i + row * 20, col: i % 4 ? INK : PAPER });
    }
  }
}
const edge = (y, amp, ph) => Array.from({ length: 13 }, (_, i) => [-80 + i * 175, y + Math.sin(i * 1.7 + ph) * amp]);
function river(t) {
  form([...edge(566, 9, 0), [2030, 1160], [-80, 1160]], BLUE, { seed: 1000, w: 6 });
  ripples(t, -100, 596, 2000, WATER - 20, 1010);
}
function frontWater(t, wet) {                                       // the river closes over the shins
  form([...edge(WATER, 7, t * 3), [2030, 1160], [-80, 1160]], BLUE, { w: 0, seed: 1001 });
  ripples(t, -100, WATER + 34, 2000, 1060, 1200, 48);
  for (const x of wet) for (const [rx, w] of [[52, 5], [92, 3.5]]) {  // rings where each leg breaks the surface
    const q = Array.from({ length: 19 }, (_, k) => { const a = Math.PI * k / 18; return [x + Math.cos(a) * (rx + Math.sin(t * 6) * 5), WATER - 2 + Math.sin(a) * rx * .22]; });
    carve(q, w, { seed: x | 0, col: PAPER });
  }
}
// ---------- the crocodile: one body, jaws hinged at the corner of the mouth, four legs ----------
function crocodile(t) {
  const rise = ss((t - 1.2) / 3.2), K = .84, WL = 1010;           // WL: where the water cuts its body
  const X = lerp(330, 430, rise), Y = WL + 8 + (1 - rise) * 100 + Math.sin(t * 3) * 3, x = 0, y = 0;
  all(g => { g.save(); g.translate(X, Y); g.scale(-K, K); });
  const open = .06 + .34 * ss((t - 4.2) / .5) * (.8 + .2 * Math.sin(t * 9)), wag = Math.sin(t * 4) * 26;
  const P = (u, v) => [x + u, y + v], Q = a => a.map(p => P(...p));
  const hinge = [-10, 4], turn = a => p => [hinge[0] + (p[0] - hinge[0]) * Math.cos(a) - (p[1] - hinge[1]) * Math.sin(a), hinge[1] + (p[0] - hinge[0]) * Math.sin(a) + (p[1] - hinge[1]) * Math.cos(a)];
  const up = turn(open * .45), low = turn(-open * .55);
  function foot(a, b, c, col, seed) {
    limb(Q([a, b, c]), [58, 38, 28], col, seed, 5);
    for (let i = 0; i < 3; i++) form(Q([[c[0] - 8, c[1] - 12 + i * 11], [c[0] - 46, c[1] - 14 + i * 16], [c[0] - 10, c[1] - 1 + i * 11]]), col, { sharp: true, seed: seed + i, w: 3.5 });
  }
  const step = Math.sin(t * 5) * 14;
  foot([60, 20], [96, 52], [62 - step, 66], GREEN, 300);            // far legs
  foot([250, 18], [292, 50], [252 + step, 68], GREEN, 310);
  const w2 = wag * .5;                                            // the tail, as long as the rest of the body
  form(Q([[250, -42], [350, -34], [450, -20 + w2 * .5], [540, -22 + w2], [630, -52 + wag], [548, 6 + w2], [450, 22 + w2 * .5], [350, 32], [250, 36]]), LEAF, { seed: 320 });
  for (let i = 0; i < 5; i++) { const u = 330 + i * 46, v = [-36, -30, -22, -20, -26][i] + (i > 2 ? w2 : 0); form(Q([[u, v + 8], [u + 16, v - 17], [u + 30, v + 8]]), GREEN, { sharp: true, seed: 345 + i, w: 3.5 }); }
  form(Q([[-30, -34], [70, -56], [200, -54], [290, -34], [296, 24], [200, 44], [60, 44], [-20, 28]]), LEAF, { seed: 321 });          // body
  form(Q([[-6, 20], [80, 30], [200, 30], [288, 16], [200, 44], [60, 44]]), YEL, { seed: 322, w: 4 });                               // belly
  for (let i = 0; i < 9; i++) { const u = 40 + i * 42, v = -52 + (i > 5 ? (i - 5) * 9 : 0); form(Q([[u, v + 8], [u + 20, v - 22], [u + 34, v + 9]]), GREEN, { sharp: true, seed: 330 + i, w: 4 }); }
  for (let r = 0; r < 2; r++) for (let i = 0; i < 6; i++) line(Q([[50 + i * 38 + r * 18, -24 + r * 24], [68 + i * 38 + r * 18, -8 + r * 24], [86 + i * 38 + r * 18, -24 + r * 24]]), 3.5, 340 + i + r * 8);
  // inside of the mouth first; both jaws overlap its edges
  form(Q([[10, 4], up([-236, -8]), up([-244, 6]), low([-232, 22]), low([-224, 30])]), RED, { sharp: true, seed: 350, w: 4 });
  const jaw = [[24, -8], [-90, 10], [-214, 12], [-244, 22], [-232, 40], [-130, 44], [-20, 40], [34, 22]].map(low);
  form(Q(jaw), YEL, { seed: 360 });
  const head = [[30, 16], [-80, 4], [-214, 2], [-248, -4], [-254, -26], [-226, -34], [-190, -24], [-86, -30], [-54, -66], [-6, -72], [30, -52], [52, -30]].map(up);
  form(Q(head), LEAF, { seed: 361 });
  for (let i = 0; i < 6; i++) {
    const u = -222 + i * 34;
    form(Q([[u, 3], [u + 9, 22], [u + 18, 4]].map(up)), WHITE, { sharp: true, seed: 370 + i, w: 3 });
    form(Q([[u + 16, 13], [u + 25, -6], [u + 34, 13]].map(low)), WHITE, { sharp: true, seed: 380 + i, w: 3 });
  }
  const eye = up([-34, -52]);
  form(ring(...P(...eye), 21, 19), WHITE, { seed: 390, w: 5 });
  key.fillStyle = INK; key.beginPath(); key.arc(...P(eye[0] - 5, eye[1] + 1), 9, 0, TAU); key.fill();
  line(Q([[-66, -70], [-32, -84], [4, -70]].map(up)), 7, 391);
  line(Q([[-232, -24], [-222, -31], [-210, -26]].map(up)), 5, 392);
  foot([30, 24], [8, 56], [-30 + step, 68], LEAF, 400);              // near legs
  foot([224, 24], [206, 56], [166 - step, 68], LEAF, 410);
  all(g => g.restore());
  // the river over its lower half
  form([...Array.from({ length: 13 }, (_, i) => [X - 620 + i * 80, WL + Math.sin(i * 1.9 + t * 4) * 5]), [X + 340, 1180], [X - 620, 1180]], BLUE, { w: 0, sharp: true, seed: 420 });
  for (const [a, b, dy, w] of [[-240, -60, 2, 5], [0, 210, 6, 4], [260, 520, 0, 4.5], [-150, 90, 34, 3], [180, 400, 42, 3]])
    line(Array.from({ length: 9 }, (_, k) => [X - lerp(a, b, k / 8) * K, WL + dy + Math.sin(k * 1.6 + t * 5 + a) * 4]), w, 430 + a, PAPER);
}
// ---------- the far bank and the fleet ----------
function soldier(x, y, seed) {
  for (const d of [-1, 1]) limb([[x + d * 8, y + 30], [x + d * 13, y + 52], [x + d * 15, y + 72]], [17, 13, 10], BROWN, seed + d + 5, 3.5);
  line([[x + 24, y + 46], [x + 34, y - 86]], 6, seed);
  form([[x + 34, y - 112], [x + 42, y - 86], [x + 34, y - 78], [x + 27, y - 87]], WHITE, { sharp: true, seed, w: 3 });
  form([[x - 16, y - 8], [x + 16, y - 8], [x + 22, y + 34], [x - 22, y + 34]], RED, { sharp: true, seed: seed + 1, w: 4 });
  limb([[x + 8, y], [x + 22, y + 14], [x + 28, y + 2]], [15, 12, 10], RED, seed + 9, 3.5);
  form(ring(x, y - 22, 15, 15, 10), SKIN, { seed: seed + 2, w: 3.5 });
  form([[x - 34, y - 26], [x, y - 58], [x + 34, y - 26]], YEL, { sharp: true, seed: seed + 3, w: 4 });
}
function flame(x, y, s, t, seed) {
  const f = 1 + .25 * Math.sin(t * 17 + seed);
  form([[x - 26 * s, y], [x - 30 * s, y - 34 * s * f], [x - 8 * s, y - 26 * s], [x - 2 * s, y - 82 * s * f], [x + 14 * s, y - 32 * s], [x + 30 * s, y - 54 * s * f], [x + 26 * s, y]], RED, { seed, w: 4 });
  form([[x - 12 * s, y - 2], [x, y - 40 * s * f], [x + 13 * s, y - 2]], YEL, { seed: seed + 1, w: 2.5 });
}
// Boats are sized against people: a man aboard is about 55 units tall at scale 1, the hull about seven men long.
function crew(x, y, s, seed, gun) {                                // bare head and headband: not the Vietnamese nón
  form([[x - 9 * s, y], [x - 7 * s, y - 28 * s], [x + 7 * s, y - 28 * s], [x + 9 * s, y]], RED, { sharp: true, seed, w: 2.5 });
  form(ring(x, y - 37 * s, 9 * s, 9 * s, 8), SKIN, { seed: seed + 1, w: 2.5 });
  form([[x - 10 * s, y - 39 * s], [x - 7 * s, y - 49 * s], [x + 7 * s, y - 49 * s], [x + 10 * s, y - 39 * s]], BROWN, { seed: seed + 2, w: 2.5 });
  if (gun) line([[x + 10 * s, y - 14 * s], [x - 16 * s, y - 62 * s]], 5 * s, seed + 3);
}
// a river war boat, bow to the left: long and low, cannon at the bow, musketeers, sails, no oars
function warBoat(x, y, s, tilt, t, seed, burn) {
  const c = Math.cos(tilt), d = Math.sin(tilt), R = (u, v) => [x + (u * c - v * d) * s, y + (u * d + v * c) * s], M = a => a.map(p => R(...p));
  for (const [mx, h, w] of [[-84, 210, 100], [52, 262, 132]]) {   // battened sails on masts (a best guess)
    line(M([[mx, -36], [mx, -h - 24]]), 9 * s, seed + mx);
    const sail = [[mx - w * .4, -h], [mx + w * .45, -h - 14], [mx + w * .58, -h * .68], [mx + w * .48, -112], [mx - w * .46, -106], [mx - w * .5, -h * .62]];
    form(M(sail), YEL, { sharp: true, seed: seed + mx + 1, w: 4.5 });
    for (let k = 1; k < 5; k++) { const v = lerp(-h, -108, k / 5); line(M([[mx - w * .47, v + 4], [mx + w * .53, v - 6]]), 3.5, seed + k); }
    form(M([[mx, -h - 24], [mx + 48, -h - 32 + Math.sin(t * 6 + mx) * 6], [mx, -h - 8]]), RED, { sharp: true, seed: seed + 7, w: 3 });
    if (burn) flame(...R(mx + w * .1, -h * .55), s * 1.1, t, seed + mx);
  }
  form(M([[104, -34], [108, -74], [186, -86], [192, -40]]), BROWN, { sharp: true, seed: seed + 40, w: 4 });     // stern platform
  [-118, -86, -30, 4, 38, 92].forEach((u, i) => crew(...R(u, -30), s, seed + 60 + i * 4, i % 2 === 0));
  crew(...R(150, -80), s, seed + 90, false);
  const hull = [[-204, -54], [-150, -36], [120, -36], [210, -70], [184, -4], [146, 28], [-138, 28], [-186, -6]];
  form(M(hull), BROWN, { seed: seed + 2, w: 5 });
  line(M([[-184, -20], [-60, -14], [80, -14], [188, -30]]), 7 * s, seed + 3, YEL);
  line(M([[-150, -34], [-214, -50]]), 17 * s, seed + 4);          // the bow cannon
  form(ring(...R(-216, -51), 9 * s, 9 * s, 9), BROWN, { seed: seed + 8, w: 3 });
  if (burn) { flame(...R(-58, -36), s, t, seed + 11); flame(...R(64, -36), s * 1.2, t, seed + 12); }
  form(M([[-226, 14], [-100, 6], [20, 16], [140, 4], [232, 16], [180, 52], [-180, 52]]), BLUE, { w: 0, seed: seed + 5 });  // sits in the water
  line(M([[-220, 16], [-100, 8], [20, 18], [140, 6], [226, 18]]), 4, seed + 6, PAPER);
}
function farBank(t) {
  [[300, .9], [395, 1.15], [500, .8], [640, .65], [1030, .6], [1110, .9], [1215, .7], [1820, 1.1], [1900, .85]].forEach(([x, k], i) => mangrove(x, 556, k, 700 + i * 20));
  coconut(352, 552, 190, 26, t, 760); coconut(590, 552, 132, -20, t, 780); coconut(1150, 548, 150, 18, t, 790); coconut(1780, 550, 205, -34, t, 800);
  form([[-60, 540], [420, 530], [900, 546], [1350, 534], [1980, 542], [1980, 600], [-60, 600]], BROWN, { seed: 720, w: 5 });
  [450, 560, 700, 990, 1060, 1270, 1760].forEach((x, k) => [-2.3, -1.85, -1.4, -.95].forEach((a, i) => frond(x, 556, 62 + (i % 2) * 20, a, i % 2 ? LEAF : GREEN, 900 + k * 9 + i, Math.sin(t * 1.7 + k + i) * .05)));
  [0, 1, 2, 3, 4].forEach(i => {
    const x = 1270 + i * 42, k = .5, feet = 546 + (i % 2) * 5;
    all(g => { g.save(); g.translate(x, feet + Math.sin(t * 6 + i) * 2); g.scale(k, k); });
    soldier(0, -72, 800 + i * 9);
    all(g => g.restore());
  });
}
function fleet(t) {
  warBoat(1200, 634, .4, .02 * Math.sin(t * 2), t, 940, false);
  warBoat(386, 752, .96, -.04 + .02 * Math.sin(t * 2.1), t, 960, true);
  warBoat(1530, 752 + 14 * ss(t / DUR), 1.12, .08 + .06 * ss(t / DUR), t, 900, true);   // going down by the stern
}
// ---------- the far bank: flat delta country, a low mud bank with mangroves and coconut palms ----------
function mangrove(x, y, s, seed) {
  for (const d of [-1, -.35, .4, 1]) line([[x + d * 12 * s, y - 34 * s], [x + d * 34 * s, y - 14 * s], [x + d * 44 * s, y + 6]], 4, seed + d * 10);
  form([[x - 62 * s, y - 32 * s], [x - 50 * s, y - 68 * s], [x - 14 * s, y - 84 * s], [x + 30 * s, y - 78 * s], [x + 62 * s, y - 52 * s], [x + 54 * s, y - 28 * s], [x, y - 22 * s]], GREEN, { seed, w: 5 });
  for (let i = 0; i < 9; i++) { const u = x - 40 * s + (i % 5) * 20 * s, v = y - 64 * s + Math.floor(i / 5) * 20 * s; line([[u - 9, v + 3], [u, v - 4], [u + 9, v + 3]], 2.5, seed + i); }
}
function coconut(x, y, h, lean, t, seed) {
  const top = [x + lean, y - h];
  limb([[x, y], [x + lean * .3, y - h * .55], top], [17, 13, 10], BROWN, seed, 4);
  for (let i = 0; i < 7; i++) {
    const a = -Math.PI * (-.08 + 1.16 * i / 6) + Math.sin(t * 1.7 + seed + i) * .05, L = 82;
    const tip = [top[0] + Math.cos(a) * L, top[1] + Math.sin(a) * L + 26], mid = [top[0] + Math.cos(a) * L * .55, top[1] + Math.sin(a) * L * .55 - 8];
    form([top, [mid[0], mid[1] - 11], tip, [mid[0], mid[1] + 11]], LEAF, { seed: seed + i, w: 3.5 });
  }
}
// ---------- lettering, carved in the key block ----------
function words(t) {
  key.textBaseline = 'middle';                            // no caption here: the game draws the line itself
  {                                                    // fades in with the rest of the print, never pops on   // the title in the village's manner: Han characters in a column
    form([[84, 204], [236, 204], [236, 580], [84, 580]], null, { sharp: true, w: 6, seed: 3 });
    key.fillStyle = INK; key.textAlign = 'center'; key.font = '84px "Songti SC", serif';
    key.fillText('河', 160, 270); key.fillText('仙', 160, 376);
    key.font = '40px Itim'; key.fillText('Hà Tiên', 160, 480); key.fillText('1785', 160, 532);
  }
}
// ---------- shell-coated paper, brushed with pine needles; blocks that take ink unevenly ----------
function makePaper() {
  paper = mk(); const g = paper.getContext('2d'), r = rng(5);
  g.fillStyle = PAPER; g.fillRect(0, 0, W, H);
  for (let i = 0; i < 2600; i++) { g.strokeStyle = r() < .5 ? 'rgba(140,110,80,.055)' : 'rgba(255,252,244,.22)'; g.lineWidth = .6 + r() * 2.4; const x = r() * W - 200, y = r() * H; g.beginPath(); g.moveTo(x, y); g.lineTo(x + 120 + r() * 460, y + (r() - .5) * 4); g.stroke(); }
  for (let i = 0; i < 6000; i++) { const a = r(); g.fillStyle = a < .65 ? 'rgba(255,255,255,.75)' : 'rgba(100,75,50,.2)'; g.fillRect(r() * W, r() * H, 1 + r() * 2.4, 1 + r() * 2.4); }
  wear = mk(); const w = wear.getContext('2d'), q = rng(11);
  for (let i = 0; i < 15000; i++) { w.fillStyle = `rgba(0,0,0,${.2 + q() * .55})`; const rr = .6 + q() ** 3 * 2.6; w.beginPath(); w.ellipse(q() * W, q() * H, rr * (1 + q()), rr, q() * TAU, 0, TAU); w.fill(); }
  for (let i = 0; i < 700; i++) { const x = q() * W, y = q() * H, rr = 18 + q() * 55, gr = w.createRadialGradient(x, y, 0, x, y, rr); gr.addColorStop(0, `rgba(0,0,0,${.12 + q() * .26})`); gr.addColorStop(1, 'rgba(0,0,0,0)'); w.fillStyle = gr; w.fillRect(x - rr, y - rr, rr * 2, rr * 2); }
}
function print(plate, dx, dy, alpha, amount, y, s) {
  if (alpha <= 0) return;
  tmp.globalCompositeOperation = 'source-over'; tmp.clearRect(0, 0, W, H); tmp.drawImage(plate.canvas, 0, 0);
  tmp.globalCompositeOperation = 'destination-out'; tmp.globalAlpha = amount; tmp.drawImage(inked.canvas, 0, 0); tmp.globalAlpha = 1;
  out.save(); out.globalAlpha = alpha; out.translate(W / 2 + dx, H / 2 + dy + y); out.scale(s, s); out.drawImage(tmp.canvas, -W / 2, -H / 2); out.restore();
}
// The gaps in the ink belong to the block that prints them: where the two men are, the gaps travel with them.
function wearFor(p, step, ox) {
  const real = [plates, key];
  [plates, key] = spare;                                         // draw them once on spare blocks to find the area they cover
  for (const g of [...Object.values(plates), key]) { g.clearRect(0, 0, W, H); g.save(); g.translate(ox, 26); }
  figures(p, step);
  mask.clearRect(0, 0, W, H);
  for (const g of [...Object.values(plates), key]) { g.restore(); mask.drawImage(g.canvas, 0, 0); }
  [plates, key] = real;
  moved.clearRect(0, 0, W, H); moved.drawImage(wear, ox, 0);
  moved.globalCompositeOperation = 'destination-in'; moved.drawImage(mask.canvas, 0, 0); moved.globalCompositeOperation = 'source-over';
  inked.clearRect(0, 0, W, H); inked.drawImage(wear, 0, 0);
  inked.globalCompositeOperation = 'destination-out'; inked.drawImage(mask.canvas, 0, 0);
  inked.globalCompositeOperation = 'source-over'; inked.drawImage(moved.canvas, 0, 0);
}
const all = fn => [...Object.values(plates), key].forEach(fn);
return {
  init() {
    U.assertGlyphs('Itim', 'Hà Tiên 1785', 'dongho_hatien');
    plates = Object.fromEntries(colours.map(c => [c, mk().getContext('2d')]));
    key = mk().getContext('2d'); tmp = mk().getContext('2d'); makePaper();
    spare = [Object.fromEntries(colours.map(c => [c, mk().getContext('2d')])), mk().getContext('2d')];
    [inked, mask, moved] = [0, 1, 2].map(() => mk().getContext('2d'));
  },
  draw(c, lt) {
    const t = lt, step = U.stepTime(t, 12);      // figures move on twelves, like blocks being swapped
    out = c;
    for (const g of [...Object.values(plates), key]) g.clearRect(0, 0, W, H);
    const p = (step / CYCLE) % 1, ox = lerp(FROM, TO, step / SHOT);
    farBank(step); river(step); fleet(step);
    wearFor(p, step, ox);
    all(g => { g.save(); g.translate(ox, 26); });
    const wet = figures(p, step).map(x => x + ox);
    all(g => g.restore());
    frontWater(step, wet);
    if (step > 1.2) crocodile(step);
    palms(t);
    words(t);
    c.drawImage(paper, 0, 0);
    const zoom = 1 + .022 * ss(t / DUR);
    const k = ss(t / .35);                                // the whole print fades in at once: slow or dropping blocks are nauseating
    [PINK, SKIN, YEL, RED, BLUE, LEAF, GREEN, BROWN, WHITE].forEach(col => print(plates[col], 4, 3, k * .97, .75, 0, zoom));
    print(key, 0, 0, k, .22, 0, zoom);
    for (const [x, y, w, h] of [[0, 0, W, 46], [0, H - 46, W, 46], [0, 0, 46, H], [W - 46, 0, 46, H]]) c.drawImage(paper, x, y, w, h, x, y, w, h);
    c.strokeStyle = INK; c.lineWidth = 7; c.strokeRect(46, 46, W - 92, H - 92);
  },
};
})();
