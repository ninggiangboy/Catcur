"use strict";

/* The cats' drawing, ported from Sources/CatcurCore so the site shows what the app draws.
   WebParityTests compares the two call by call. Local axes: x forward, y to the cat's right, z up. */
(function (root) {
  const PI = Math.PI, sin = Math.sin, cos = Math.cos, max = Math.max, min = Math.min;
  const PITCH = 0.42, SP = sin(PITCH), CP = cos(PITCH);
  const INK = "#1C1638", COLLAR = "#FF5A5F", STAR = "#F6BE3B", WHITE = "#FFFFFF";

  // ---------- Cats and coats ----------

  const SHAPE = {
    bodyScale: 1, legScale: 1, headRadius: 22.5, cheek: [3, 8, -7], cheekRadius: 15,
    earBase: [-2, 12.5, 11], earBaseRadius: 9.5, earTip: [-3, 18.5, 33], earTipRadius: 2.4,
    innerEarScale: 1, eyeScale: 1, tailSegments: 9, tailSegmentLength: 7.4, tailRadius: 5.8,
    tailTaper: 0.2, tailPlume: 0, fluffy: false, accessory: "bell",
  };

  function coat(id, name, fur, innerEar, paw, tip, rim, line, extra) {
    return Object.assign({
      id, name, fur, innerEar, paw, tip, rim, line, ink: INK, leftEye: "#4FA3FF", rightEye: "#3FD6A0",
      nose: "#FF8FA8", collar: COLLAR, bell: "#FFC83D", muzzleLine: INK,
    }, extra);
  }
  const eyes = (color, extra) => Object.assign({ leftEye: color, rightEye: color }, extra);
  const pointed = (id, name, body, point, rim) =>
    coat(id, name, body, "#C99A98", point, point, rim, "#F6EBDD", eyes("#58B4FF", { ear: point, tail: point, mask: point }));

  const cats = [
    {
      id: "catcur", name: "Luna", shape: SHAPE,
      coats: [
        coat("midnight", "Midnight Blue", "#2A2256", "#46397F", "#3B3172", "#A08CFF", "#CDC2FF", "#D9D0FF"),
        coat("black", "Black", "#1F1E24", "#4A3A46", "#33323B", "#6B6878", "#D6D3E0", "#E8E6F0", { leftEye: "#FFC83D", rightEye: "#A6E05A" }),
        coat("ginger", "Ginger", "#E8822C", "#FFB9A0", "#FFF1DE", "#FFF1DE", "#8A4310", "#4A2408", eyes("#7BC950", { collar: "#2E8BC0" })),
        coat("snow", "Snow", "#F8F6F1", "#FFC2CF", "#FFFFFF", "#C9C2E8", "#8A83A6", "#3A3450"),
        coat("pink", "Pink", "#FF9DBB", "#FFD3DF", "#FFD3DF", "#FFFFFF", "#A33F66", "#571F38", { collar: "#7B5BD6" }),
      ],
    },
    {
      id: "mochi", name: "Mochi",
      shape: Object.assign({}, SHAPE, {
        bodyScale: 1.38, legScale: 1.35, headRadius: 24.5, cheek: [3, 13, -8], cheekRadius: 17,
        earBase: [-2, 14, 14], earBaseRadius: 9, earTip: [-2, 19, 28], earTipRadius: 4.2, innerEarScale: 0.9,
        eyeScale: 1.08, tailSegments: 6, tailSegmentLength: 7, tailRadius: 8, tailTaper: 0.25, accessory: "bow",
      }),
      coats: [
        coat("cream", "Cream", "#F6DCAE", "#F7B3A6", "#FFF4E0", "#E0B273", "#9C7442", "#533A1C", eyes("#8A5A2B", { muzzle: "#FFF6E6" })),
        coat("greyTabby", "Grey Tabby", "#9C9DAA", "#E2A9B4", "#EDEDF3", "#565769", "#4A4B5C", "#24252F", eyes("#9BCB4C", { muzzle: "#EDEDF3", stripe: "#565769" })),
        coat("orangeTabby", "Orange Tabby", "#F2A64C", "#FFBFA8", "#FFF0D9", "#B9631A", "#8C4B12", "#4A2708", eyes("#6FBF5A", { muzzle: "#FFF0D9", stripe: "#B9631A", collar: "#2E9E8F" })),
        coat("tuxedo", "Tuxedo", "#26262E", "#5A4552", "#F8F6F1", "#F8F6F1", "#D6D3E0", "#E8E6F0", eyes("#FFC83D", { muzzle: "#F8F6F1", bib: "#F8F6F1" })),
      ],
    },
    {
      id: "bong", name: "Cotton",
      shape: Object.assign({}, SHAPE, {
        bodyScale: 1.08, legScale: 1.1, tailSegments: 9, tailSegmentLength: 7, tailRadius: 7, tailTaper: 0.15,
        tailPlume: 7.5, fluffy: true, accessory: "none",
      }),
      coats: [
        coat("cloud", "Cloud White", "#FAFAFD", "#FFC6D4", "#FFFFFF", "#D7DCF0", "#8F93AD", "#3A3D55", eyes("#4FA3FF")),
        coat("smoke", "Smoke", "#7E8294", "#D7A5B6", "#D9DBE4", "#D9DBE4", "#E4E6EF", "#1E2030", eyes("#FFB13D", { bib: "#D9DBE4" })),
        coat("honey", "Honey", "#E0A658", "#FFC9AE", "#FFF0D2", "#FFF0D2", "#85561A", "#47300F", eyes("#58B98A", { bib: "#FFF0D2" })),
        coat("charcoal", "Charcoal", "#35343F", "#6A5068", "#55546A", "#9A98B5", "#CFCBE6", "#E6E3F5", eyes("#57E0C2", { bib: "#57556A" })),
        coat("lavender", "Lavender", "#B9A5EA", "#F3C1DC", "#EFE8FF", "#FFFFFF", "#5F4A99", "#2F2157", eyes("#7A4FD0", { bib: "#EFE8FF" })),
      ],
    },
    {
      id: "siamese", name: "Siamese",
      shape: Object.assign({}, SHAPE, {
        bodyScale: 0.84, legScale: 0.8, headRadius: 20.5, cheek: [5, 4, -8], cheekRadius: 12.5,
        earBase: [-2, 12, 9], earBaseRadius: 10.5, earTip: [-4, 22, 34], earTipRadius: 1.6, innerEarScale: 1.2,
        tailSegments: 11, tailSegmentLength: 6.4, tailRadius: 4.2, tailTaper: 0.12, accessory: "collar",
      }),
      coats: [
        pointed("seal", "Seal Point", "#EBDCC3", "#4B342C", "#7C6152"),
        pointed("blue", "Blue Point", "#E6E8EC", "#5D6A84", "#737B8E"),
        pointed("chocolate", "Chocolate Point", "#F4E6CF", "#85533A", "#8F6C52"),
        pointed("flame", "Flame Point", "#FAEEDB", "#D6742F", "#9A6636"),
      ],
    },
  ];

  /** A cat in one of its coats. An unknown or missing coat gives the cat's first one. */
  function look(catID, coatID) {
    const cat = cats.find((c) => c.id === catID) || cats[0];
    return { cat, shape: cat.shape, coat: cat.coats.find((c) => c.id === coatID) || cat.coats[0] };
  }

  // ---------- Poses ----------

  function ease(k) { k = max(0, min(1, k)); return k * k * (3 - 2 * k); }

  function mix(a, b, k) {
    if (typeof a === "number") return a + (b - a) * k;
    if (Array.isArray(a)) return a.map((v, i) => mix(v, b[i], k));
    const o = {};
    for (const i in a) o[i] = mix(a[i], b[i], k);
    return o;
  }

  function base() {
    return {
      hip: [-17, 0, 25], chest: [12, 0, 27], hipR: 15, chestR: 13.5, head: [23, 0, 57], look: [0, 0, 0],
      fl: [14, -9, 5], fr: [14, 9, 5], bl: [-19, -10, 5], br: [-19, 10, 5],
      tail: [1.05, 0.1, 0, 0], lift: 0, spin: 0, ear: 0, eye: 1, happy: 0, dizzy: 0, zzz: 0, wind: 0.2, pupil: 0.3, mouth: 0, heart: 0, ball: 0, wrap: 0,
    };
  }

  function pose(name, t) {
    let p = base(), a, k, s;
    const blink = (t % 3.4) > 3.26 ? 0.08 : 1;
    if (name === "idle") {
      k = sin(t * 2); p.chest[2] += k * 0.6; p.head[2] += k * 0.9; p.tail[2] = sin(t * 1.6) * 0.3; p.tail[3] = sin(t * 1.6 - 1) * 0.12; p.eye = blink;
    } else if (name === "walk") {
      a = t / 0.72 * 2 * PI;
      for (const [leg, off] of [["fl", 0], ["br", 0.35], ["fr", PI], ["bl", PI + 0.35]]) { p[leg][0] += sin(a + off) * 9; p[leg][2] += max(0, cos(a + off)) * 7; }
      k = cos(2 * a); p.hip[2] += k * 1.2; p.chest[2] -= k * 1.2; p.head[2] += k * 1.3; p.look[2] = sin(a) * 0.05;
      p.tail[2] = sin(a) * 0.25; p.tail[3] = sin(a - 1) * 0.1; p.wind = 0.5 + 0.12 * k; p.eye = blink;
    } else if (name === "run") {
      a = t / 0.44 * 2 * PI;
      for (const [leg, off] of [["fl", 0], ["fr", 0.45], ["bl", PI], ["br", PI + 0.45]]) { p[leg][0] += sin(a + off) * 17; p[leg][2] += max(0, cos(a + off)) * 11; }
      s = sin(a); p.lift = 4 + 4 * cos(a + 0.6); p.hip[2] += s * 3.5; p.chest[2] -= s * 3; p.hip[0] -= 2; p.chest[0] += 3; p.head = [30, 0, 47 - s * 2];
      p.tail = [0.35 + s * 0.2, 0.06, 0, 0]; p.ear = 0.75; p.wind = 1 + s * 0.1;
    } else if (name === "sit") {
      k = sin(t * 1.9); p.hip = [-7, 0, 18]; p.hipR = 18.5; p.chest = [4, 0, 37 + k * 0.5]; p.chestR = 11.5; p.head = [9, 0, 64 + k * 0.9];
      p.fl = [13, -5.5, 5]; p.fr = [13, 5.5, 5]; p.bl = [6, -16, 5]; p.br = [6, 16, 5];
      p.wrap = 1; p.tail = [-1, 0.2, 1.15, 0.17 + sin(t * 1.3) * 0.04]; p.eye = blink; p.wind = 0.05;
    } else if (name === "sleep") {
      k = sin(t * 1.5); p.hip = [-12, 0, 18 + k * 0.6]; p.hipR = 20 + k * 0.5; p.chest = [9, 2, 16]; p.chestR = 16; p.head = [17, 9, 24 + k * 0.4]; p.look = [0.25, -0.22, 0.2];
      p.fl = [21, -7, 4]; p.fr = [24, 7, 4]; p.bl = [2, -17, 5]; p.br = [2, 17, 5];
      p.wrap = 1; p.tail = [-0.8, 0.14, 1.2, 0.25]; p.eye = 0; p.zzz = 1; p.wind = 0; p.ear = 0.2;
    } else if (name === "swatL" || name === "swatR") {
      // Wind up, strike with overshoot, recover.
      p = pose("sit", 0); k = min(1, t / 0.5); a = name === "swatL" ? -1 : 1;
      const up = ease(k / 0.24) * (1 - ease((k - 0.24) / 0.14)), hit = ease((k - 0.24) / 0.14) * (1 - ease((k - 0.55) / 0.45));
      p[a < 0 ? "fl" : "fr"] = [13 + up * 5 + hit * 35, a * (5.5 + up * 9 - hit * 3), 5 + up * 52 + hit * 36];
      p.chest[0] += hit * 8 - up * 3; p.chest[2] -= hit * 3; p.head[0] += hit * 9 - up * 4; p.head[2] -= hit * 4; p.look = [0, -hit * 0.15, a * (up * 0.2 - hit * 0.12)];
      p.pupil = 1; p.ear = up * 0.35; p.tail[3] -= hit * 0.12;
    } else if (name === "stalk") {
      k = min(1, t / 0.3); s = sin(t * 17) * k; p.hip = [-17, s * 2.6, 24]; p.chest = [13, 0, 17]; p.head = [28, 0, 33]; p.look = [0, 0.1, 0];
      p.fl = [27, -8, 5]; p.fr = [23, 8, 5]; p.bl[0] = -14 + s; p.br[0] = -14 - s; p.tail = [0.05, 0.06, sin(t * 9) * 0.45, sin(t * 9 - 1) * 0.12]; p.pupil = 1; p.ear = 0.12;
    } else if (name === "pounce") {
      k = min(1, t); a = 0.5 - k; p.hip = [-15, 0, 26 - a * 14]; p.chest = [15, 0, 27 + a * 16]; p.head = [30, 0, 50 + a * 14]; p.look = [0, a * 0.5, 0];
      p.fl = [33 - max(0, -a) * 8, -8, 24 - k * 16]; p.fr = [36 - max(0, -a) * 8, 8, 26 - k * 16]; p.bl = [-31 + k * 24, -9, 9]; p.br = [-35 + k * 24, 9, 9]; p.tail = [0.25 + k * 0.8, 0.05, 0, 0]; p.pupil = 1; p.ear = 0.45;
    } else if (name === "loaf") {
      k = sin(t * 1.6); p.hip = [-12, 0, 16 + k * 0.4]; p.hipR = 17.5; p.chest = [8, 0, 18 + k * 0.4]; p.chestR = 14.5; p.head = [17, 0, 41 + k * 0.7];
      p.fl = [18, -5, 5]; p.fr = [18, 5, 5]; p.bl = [-4, -14, 5]; p.br = [-4, 14, 5]; p.wrap = 1; p.tail = [-0.8, 0.14, 1.2, 0.22]; p.eye = 0.55; p.pupil = 0;
    } else if (name === "groom") {
      p = pose("sit", t); s = ease(t / 0.35) * (1 - ease((t - 2.5) / 0.4)); k = sin(t * 9);
      p.fr = mix(p.fr, [23, 3, 47 + k * 3.5], s); p.look = [s * 0.1, -s * (0.32 + k * 0.1), s * 0.18]; p.head[2] -= s * (3 + k); p.head[0] += s * 2; p.eye = 1 - s;
    } else if (name === "yawn") {
      p = pose("sit", t); s = ease(t / 0.5) * (1 - ease((t - 1.1) / 0.5)); p.mouth = s; p.eye = 1 - s; p.look = [0, s * 0.3, 0]; p.ear = s * 0.55; p.head[2] += s * 2;
    } else if (name === "tilt") {
      p = pose("sit", t); s = ease(t / 0.25) * (1 - ease((t - 1.5) / 0.35)); p.look = [0, s * 0.05, s * 0.42]; p.head[1] += s * 3; p.pupil = 0.3 + s * 0.6;
    } else if (name === "purr") {
      p = pose("sit", t); s = sin(t * 3.6); p.happy = 1; p.heart = 1; p.head[1] += s * 4; p.head[0] += 3; p.look = [s * 0.2, 0.12, s * 0.2]; p.fl[2] += max(0, s) * 4; p.fr[2] += max(0, -s) * 4; p.tail[2] += s * 0.12;
    } else if (name === "roll") {
      p.hip = [-5, 0, 24]; p.chest = [6, 0, 28]; p.hipR = 23; p.chestR = 22; p.head = [15, 0, 42]; p.look = [0, -0.45, 0];
      p.fl = [27, -9, 18]; p.fr = [27, 9, 18]; p.bl = [16, -11, 6]; p.br = [16, 11, 6]; p.tail = [-1.3, -0.42, 0, 0];
      p.ball = 1; p.spin = t / 0.66 * 2 * PI; p.eye = 0; p.happy = 1; p.wind = 0; p.ear = 0.8;
    } else if (name === "dizzy") {
      p = pose("sit", 0); a = t * 6; p.head[0] += cos(a) * 4; p.head[1] += sin(a) * 6; p.look = [sin(a) * 0.2, cos(a) * 0.14 - 0.05, sin(a) * 0.22];
      p.fl = [17, -13, 5]; p.fr = [17, 13, 5]; p.bl = [12, -19, 5]; p.br = [12, 19, 5]; p.dizzy = 1; p.ear = 0.55;
    } else if (name === "stretch") {
      k = sin(min(1, t) * PI); p.hip[2] += k * 5; p.chest = [12 + k * 4, 0, 27 - k * 11]; p.head = [23 + k * 11, 0, 55 - k * 25];
      p.fl[0] += k * 23; p.fr[0] += k * 23; p.look[1] = k * 0.25; p.eye = 1 - k; p.happy = k; p.tail = [1.05 + k * 0.4, 0.1 - k * 0.25, 0, 0];
    }
    return p;
  }

  // ---------- Drawing ----------

  const add = (a, b, k) => [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k];

  /* A capsule with two radii: the hull of two circles. */
  function cap(g, c, grow) {
    const x1 = c[0], y1 = c[1], r1 = c[2] + (grow || 0), x2 = c[3], y2 = c[4], r2 = c[5] + (grow || 0);
    const dx = x2 - x1, dy = y2 - y1, d = Math.hypot(dx, dy);
    if (d <= Math.abs(r1 - r2) + 0.01) {
      const big = r1 > r2, x = big ? x1 : x2, y = big ? y1 : y2;
      g.moveTo(x + max(r1, r2), y); g.arc(x, y, max(r1, r2), 0, 2 * PI);
      return;
    }
    const a = Math.atan2(dy, dx), b = Math.acos((r1 - r2) / d);
    g.moveTo(x1 + cos(a + b) * r1, y1 + sin(a + b) * r1);
    g.arc(x1, y1, r1, a + b, a - b + 2 * PI); g.arc(x2, y2, r2, a - b, a + b); g.closePath();
  }

  /* One liquid outline: a smooth union of every limb on a coarse grid, traced as a single curve. */
  const N = 76, ST = 2.3, FA = new Float32Array(N * N), FB = new Float32Array(N * N);
  function field(F, limbs, ox, oy, k) {
    F.fill(99);
    const pad = k + 4;
    for (const caps of limbs) {
      let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
      for (const c of caps) { x0 = min(x0, c[0] - c[2], c[3] - c[5]); x1 = max(x1, c[0] + c[2], c[3] + c[5]); y0 = min(y0, c[1] - c[2], c[4] - c[5]); y1 = max(y1, c[1] + c[2], c[4] + c[5]); }
      const i0 = max(0, Math.floor((x0 - pad - ox) / ST)), i1 = min(N - 1, Math.ceil((x1 + pad - ox) / ST));
      const j0 = max(0, Math.floor((y0 - pad - oy) / ST)), j1 = min(N - 1, Math.ceil((y1 + pad - oy) / ST));
      for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
        let d = 99;
        for (const c of caps) {
          const px = ox + i * ST - c[0], py = oy + j * ST - c[1], dx = c[3] - c[0], dy = c[4] - c[1], L = dx * dx + dy * dy;
          let u = L > 0.01 ? (px * dx + py * dy) / L : 0; u = u < 0 ? 0 : u > 1 ? 1 : u;
          const ex = px - dx * u, ey = py - dy * u, v = Math.sqrt(ex * ex + ey * ey) - c[2] - (c[5] - c[2]) * u;
          if (v < d) d = v;
        }
        const q = j * N + i, f = F[q], h = k - Math.abs(f - d);
        F[q] = (f < d ? f : d) - (h > 0 ? h * h / (4 * k) : 0);
      }
    }
  }

  function silhouette(g, body, tail) {
    let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (const limb of body.concat(tail)) for (const c of limb) { x0 = min(x0, c[0] - c[2], c[3] - c[5]); x1 = max(x1, c[0] + c[2], c[3] + c[5]); y0 = min(y0, c[1] - c[2], c[4] - c[5]); y1 = max(y1, c[1] + c[2], c[4] + c[5]); }
    const ox = (x0 + x1) / 2 - N * ST / 2, oy = (y0 + y1) / 2 - N * ST / 2, next = {}, pt = {};
    field(FA, body, ox, oy, 9); field(FB, tail, ox, oy, 12);
    for (let i = 0; i < N * N; i++) if (FB[i] < FA[i]) FA[i] = FB[i];
    function edge(a, b) {
      const id = a < b ? a * 4 + (b - a === 1 ? 0 : 1) : b * 4 + (a - b === 1 ? 0 : 1);
      if (!pt[id]) {
        const t = FA[a] / (FA[a] - FA[b]), ax = a % N, ay = (a - ax) / N, bx = b % N, by = (b - bx) / N;
        pt[id] = [ox + (ax + (bx - ax) * t) * ST, oy + (ay + (by - ay) * t) * ST];
      }
      return id;
    }
    for (let j = 0; j < N - 1; j++) for (let i = 0; i < N - 1; i++) {
      const a = j * N + i, b = a + 1, c = b + N, d = a + N, m = (FA[a] < 0 ? 1 : 0) | (FA[b] < 0 ? 2 : 0) | (FA[c] < 0 ? 4 : 0) | (FA[d] < 0 ? 8 : 0);
      if (m === 0 || m === 15) continue;
      const seg = [], v = [a, b, c, d];
      for (let e = 0; e < 4; e++) { const p = v[e], q = v[(e + 1) % 4]; if ((FA[p] < 0) !== (FA[q] < 0)) seg.push([edge(p, q), FA[p] < 0]); }
      // Walk with the inside on one hand: leave through in-to-out edges.
      if (seg.length === 2) { const o = seg[0][1] ? 0 : 1; next[seg[o][0]] = seg[1 - o][0]; }
      else if (seg.length === 4) { const s0 = seg[0][1] ? 0 : 1; next[seg[s0][0]] = seg[(s0 + 1) % 4][0]; next[seg[s0 + 2][0]] = seg[(s0 + 3) % 4][0]; }
    }
    g.beginPath();
    for (const k in next) {
      if (next[k] == null) continue;
      const run = [];
      let z = k;
      while (next[z] != null) { run.push(pt[z]); const nz = next[z]; next[z] = null; z = nz; }
      if (run.length < 6) continue;
      const P0 = run[run.length - 1], P1 = run[0];
      g.moveTo((P0[0] + P1[0]) / 2, (P0[1] + P1[1]) / 2);
      for (let i = 0; i < run.length; i++) { const A = run[i], B = run[(i + 1) % run.length]; g.quadraticCurveTo(A[0], A[1], (A[0] + B[0]) / 2, (A[1] + B[1]) / 2); }
      g.closePath();
    }
  }

  /**
   * Draws one pose. `o`: x, y (the feet), s (size in points / 100), yaw (0 faces right, π/2 the viewer),
   * t (seconds), look, and shadow: false to leave it out.
   */
  function draw(g, source, o) {
    const shape = o.look.shape, coat = o.look.coat;
    const p = Object.assign({}, source, { hipR: source.hipR * shape.bodyScale, chestR: source.chestR * shape.bodyScale });
    const yaw = o.yaw == null ? 0.9 : o.yaw, s = o.s || 1, t = o.t || 0;
    const cy = cos(yaw), sy = sin(yaw), cs = cos(p.spin), ss = sin(p.spin);
    const rot = (v) => { const x = v[0] * cs + v[2] * ss, z = -v[0] * ss + v[2] * cs; return [x * cy - v[1] * sy, x * sy + v[1] * cy, z]; };
    const world = (v) => { const q = rot([v[0], v[1], v[2] - 26]); q[2] += 26 + p.lift; return q; };
    const pr = (w) => [w[0], w[1] * SP - w[2] * CP];
    const dep = (w) => w[1] * CP + w[2] * SP;

    const groups = [];
    /* Each segment is [from, radius, to, radius]. */
    function group(part, segments, bias, fill, options) {
      let depth = 0;
      const caps = segments.map((c) => {
        const a = world(c[0]), b = world(c[2]), A = pr(a), B = pr(b);
        depth += (dep(a) + dep(b)) / 2;
        return [A[0], A[1], c[1], B[0], B[1], c[3]];
      });
      groups.push(Object.assign({ part, fill, caps, depth: depth / caps.length + bias, from: 0 }, options));
    }

    // Legs: the upper part melts into the body, only the lower part gets a soft edge.
    for (const [name, joint, side, along] of [["fl", "chest", -6, 2], ["fr", "chest", 6, 2], ["bl", "hip", -8, -1], ["br", "hip", 8, -1]]) {
      const j = p[joint], paw = p[name], top = [j[0] + along, j[1] + side, j[2] - 5], mid = mix(top, paw, 0.5), ankle = mix(top, paw, 0.8);
      const toe = add(paw, [1, 0, 0], 3.2), w = shape.legScale;
      group("leg", [[top, 6.6 * w, mid, 5.4 * w], [mid, 5.4 * w, paw, 5 * w], [paw, 5 * w, toe, 5.4 * w]], 0, coat.fur, { outlined: true, from: 1 });
      group("paw", [[mix(ankle, paw, 0.6), 4.4 * w, paw, 4.4 * w], [paw, 4.4 * w, toe, 4.8 * w]], 1.5, coat.paw, { edge: coat.fur });
    }

    // Tail: long and tapering. The whole tail curves as much as Luna's, whatever its number of segments.
    {
      let q = add(p.hip, [-1, 0, 0.1], p.hipR * 0.7), pitch = p.tail[0];
      const turn = 1 + (max(-1, min(1, cy * 3)) - 1) * p.wrap;
      let tw = p.tail[2] * turn;
      const n = shape.tailSegments, length = shape.tailSegmentLength, bend = 9 / n, floor = 5 + shape.tailPlume * 0.8;
      const plume = (i) => shape.tailPlume * sin(PI * i / n);
      const tail = [];
      for (let i = 0; i < n; i++) {
        const prev = q;
        q = [q[0] - cos(pitch) * cos(tw) * length, q[1] + cos(pitch) * sin(tw) * length, max(floor, q[2] + sin(pitch) * length)];
        pitch += p.tail[1] * (i > n - 4 ? -2 : 1) * bend;
        tw += p.tail[3] * turn * bend;
        const thinning = i * shape.tailTaper;
        tail.push([prev, shape.tailRadius - thinning + plume(i), q, shape.tailRadius - shape.tailTaper - thinning + plume(i + 1)]);
      }
      group("tail", tail, -2, coat.tail || coat.fur, { outlined: true });
    }

    // Body and neck in one piece.
    const h = p.head, r = shape.headRadius, neck = mix(p.chest, h, 0.62);
    const torso = [[p.hip, p.hipR, p.chest, p.chestR], [p.chest, p.chestR, neck, 10]];
    if (shape.fluffy) torso.push([add(p.chest, [5, 0, 1], 1), p.chestR * 0.95, add(p.chest, [11, 0, -9], 1), 3]);
    group("torso", torso, 0, coat.fur, { outlined: true });

    // A pale chest, shrinking away as the cat turns its side or back.
    if (coat.bib && !(p.ball > 0.5)) {
      const facing = min(1, (dep(rot([1, 0, 0])) - 0.15) * 2.5);
      if (facing > 0) group("bib", [[add(p.chest, [9, 0, 1], 1), 7.5 * facing, add(p.chest, [11, 0, -8], 1), 3.5 * facing]], 3, coat.bib);
    }

    // Head frame.
    const hy = p.look[0], hp = p.look[1], hr = p.look[2];
    const forward = [cos(hp) * cos(hy), cos(hp) * sin(hy), sin(hp)], side0 = [-sin(hy), cos(hy), 0];
    const up0 = [-sin(hp) * cos(hy), -sin(hp) * sin(hy), cos(hp)];
    const side = [0, 1, 2].map((i) => side0[i] * cos(hr) + up0[i] * sin(hr));
    const up = [0, 1, 2].map((i) => up0[i] * cos(hr) - side0[i] * sin(hr));
    const hd = (f, l, u) => add(add(add(h, forward, f), side, l), up, u);

    // Thin collar with a bell or a bow.
    let axis = [h[0] - p.chest[0], h[1] - p.chest[1], h[2] - p.chest[2]];
    const axisLength = Math.hypot(axis[0], axis[1], axis[2]);
    axis = axis.map((v) => v / (axisLength || 1));
    const nape = add(p.chest, axis, axisLength ? axisLength * 0.1 : 0.1);
    let e1 = [axis[2], 0, -axis[0]];
    const e1Length = Math.hypot(e1[0], e1[2]) || 1;
    e1 = [e1[0] / e1Length, 0, e1[2] / e1Length];
    const ring = (a, radius) => add(add(nape, e1, cos(a) * (radius || 12)), [0, 1, 0], sin(a) * (radius || 12));
    const center = dep(world(nape));
    if (shape.accessory !== "none" && !(p.ball > 0.5)) {
      const front = [];
      for (let i = 0; i < 24; i++) {
        const a = ring(i / 24 * 2 * PI);
        if (dep(world(a)) >= center - 0.5) front.push([a, 2.5, ring((i + 1) / 24 * 2 * PI), 2.5]);
      }
      if (front.length) group("collar", front, 4, coat.collar);
    }
    const bell = ring(0, 13.5);
    if (dep(world(bell)) > center && !(p.ball > 0.5)) {
      const low = add(bell, [0, 0, 1], -3.2);
      if (shape.accessory === "bell") {
        group("bell", [[low, 3, low, 3]], 6, coat.bell, { edge: coat.fur });
      } else if (shape.accessory === "bow") {
        const knot = add(bell, [1.5, 0, -2], 1);
        group("bow", [[knot, 1.8, add(knot, [0, -8.5, 0.5], 1), 5], [knot, 1.8, add(knot, [0, 8.5, 0.5], 1), 5]], 6, coat.collar, { edge: coat.fur });
        group("knot", [[knot, 2.8, knot, 2.8]], 6.5, coat.bell);
      }
    }

    // Head: wide cheeks, tall ears flowing out of the skull.
    const eb = shape.earBase, et = shape.earTip;
    const earTip = (k) => hd(et[0] - p.ear * 15, k * (et[1] + p.ear * 4), et[2] - p.ear * 13);
    const ears = [-1, 1].map((k) => [hd(eb[0], k * eb[1], eb[2]), shape.earBaseRadius, earTip(k), shape.earTipRadius]);
    const cheek = shape.cheek;
    const skullAndHair = [
      [hd(0, -4.5, 0), r, hd(0, 4.5, 0), r],
      [hd(cheek[0], -cheek[1], cheek[2]), shape.cheekRadius, hd(cheek[0], cheek[1], cheek[2]), shape.cheekRadius],
    ];
    if (shape.fluffy) {
      for (const k of [-1, 1]) {
        skullAndHair.push([hd(0, k * 16, -8), 9, hd(-2, k * 35, -11), 0.8]);
        skullAndHair.push([hd(0, k * 13, -13), 8, hd(-1, k * 27, -24), 0.8]);
        skullAndHair.push([earTip(k), shape.earTipRadius, add(add(earTip(k), up, 9), side, k * 4), 0.5]);
      }
    }
    group("head", ears.concat(skullAndHair), 6, coat.fur, { outlined: true });

    g.save(); g.translate(o.x || 0, o.y || 0); g.scale(s, s);
    if (o.shadow !== false) {
      const h0 = world(p.hip), c0 = world(p.chest), k = 1 - min(0.4, p.lift / 30);
      g.save(); g.translate(3, 2); g.scale(1, 0.42); g.beginPath();
      cap(g, [h0[0], h0[1] * SP / 0.42, p.hipR * 1.25 * k, c0[0], c0[1] * SP / 0.42, p.chestR * 1.35 * k]);
      g.fillStyle = "rgba(35,42,59,0.16)"; g.fill(); g.restore();
    }
    groups.sort((a, b) => a.depth - b.depth);

    const bodyLimbs = [], tailLimbs = [];
    for (const gr of groups) {
      if (!gr.outlined) continue;
      if (gr.part === "tail") tailLimbs.push(gr.caps);
      else if (gr.part === "head") bodyLimbs.push([gr.caps[0]], [gr.caps[1]], gr.caps.slice(2));
      else bodyLimbs.push(gr.caps);
      if (gr.part === "torso") tailLimbs.push([gr.caps[0]]);
    }
    silhouette(g, bodyLimbs, tailLimbs);
    g.lineJoin = "round"; g.lineWidth = 5.2; g.strokeStyle = coat.rim; g.stroke(); g.fillStyle = coat.fur; g.fill();

    const headWorld = world(h), fw = rot(forward), lw = rot(side), uw = rot(up);

    function ellipse(x, y, a, b, color) { g.beginPath(); g.ellipse(x, y, a, b, 0, 0, 2 * PI); g.fillStyle = color; g.fill(); }
    function line(width, color, path) { g.beginPath(); path(); g.lineWidth = width; g.lineCap = "round"; g.lineJoin = "round"; g.strokeStyle = color; g.stroke(); }

    function face(gr) {
      if (coat.ear) {
        g.beginPath(); for (const c of gr.caps.slice(0, 2)) cap(g, c); g.fillStyle = coat.ear; g.fill();
      }
      if (dep(fw) > 0) {
        for (const e of ears) {
          const A = pr(world(mix(e[0], e[2], 0.3))), B = pr(world(mix(e[0], e[2], 0.84)));
          g.beginPath(); cap(g, [A[0], A[1], 4.8 * shape.innerEarScale, B[0], B[1], 1.4 * shape.innerEarScale]); g.fillStyle = coat.innerEar; g.fill();
        }
      }
      const skull = () => { g.beginPath(); cap(g, gr.caps[2]); cap(g, gr.caps[3]); };
      skull(); g.fillStyle = coat.fur; g.fill(); g.save(); skull(); g.clip();

      /* Maps a flat face feature onto the head's surface, if that spot faces the viewer. */
      function decal(azimuth, elevation, body) {
        const ca = cos(azimuth), sa = sin(azimuth), ce = cos(elevation), se = sin(elevation);
        const m = (a, b, d) => [0, 1, 2].map((i) => fw[i] * a + lw[i] * b + uw[i] * d);
        const normal = m(ce * ca, ce * sa, se);
        if (dep(normal) < 0.03) return;
        const t1 = pr(m(-sa, ca, 0)), t2 = pr(m(-se * ca, -se * sa, ce)), origin = pr(add(add(headWorld, normal, r), lw, sa * 4.5));
        g.save(); g.transform(t1[0], t1[1], -t2[0], -t2[1], origin[0], origin[1]); body(); g.restore();
      }
      // Markings lie under the face.
      if (coat.mask) {
        for (const k of [-1, 1]) decal(k * 0.42, -0.1, () => ellipse(0, 0, 10.5, 11, coat.mask));
        decal(0, -0.28, () => ellipse(0, 0, 13, 12, coat.mask));
      }
      if (coat.muzzle) decal(0, -0.42, () => ellipse(0, 0, 11.5, 8.5, coat.muzzle));
      if (coat.stripe) {
        for (const azimuth of [0, PI]) {
          decal(azimuth, 0.68, () => line(2.8, coat.stripe, () => {
            for (const x of [-6.5, 0, 6.5]) { g.moveTo(x, x === 0 ? -8 : -5); g.lineTo(x * 0.8, x === 0 ? 4 : 2); }
          }));
        }
        for (const k of [-1, 1]) {
          decal(k * 1.15, -0.12, () => line(2.4, coat.stripe, () => {
            for (const y of [-2.5, 3]) { g.moveTo(-5 * k, y); g.lineTo(5 * k, y + 1); }
          }));
        }
      }
      for (const k of [-1, 1]) {
        decal(k * 0.5, -0.03, () => {
          if (p.dizzy > 0.5) line(1.8, coat.line, () => { for (let i = 0; i <= 28; i++) { const radius = i * 0.23, a = i * 0.52 + t * 7; g[i ? "lineTo" : "moveTo"](cos(a) * radius, sin(a) * radius); } });
          else if (p.happy > 0.5) line(2.3, coat.line, () => g.arc(0, 3, 5.6, PI * 1.12, PI * 1.88));
          else if (p.eye < 0.25) line(2.3, coat.line, () => g.arc(0, -2.4, 5.6, PI * 0.12, PI * 0.88));
          else {
            const height = 8.4 * p.eye, u = p.pupil, e = shape.eyeScale;
            ellipse(0, 0, 7.2 * e, height * e, k < 0 ? coat.leftEye : coat.rightEye);
            ellipse(0, 0.1, (2.8 + u * 1.5) * e, (6 + u * 0.9) * p.eye * e, coat.ink);
            ellipse(-2, -3 * p.eye, 1.9, 2 * p.eye, WHITE);
          }
        });
      }
      decal(0, -0.27, () => { g.beginPath(); g.moveTo(-2.1, -1.1); g.quadraticCurveTo(0, -1.9, 2.1, -1.1); g.quadraticCurveTo(1.4, 1.1, 0, 1.4); g.quadraticCurveTo(-1.4, 1.1, -2.1, -1.1); g.fillStyle = coat.nose; g.fill(); });
      if (p.mouth > 0.15) decal(0, -0.5, () => ellipse(0, 0.6, 3.4, 5 * p.mouth, coat.nose));
      else decal(0, -0.42, () => line(1.2, coat.muzzle ? coat.muzzleLine : coat.line, () => { g.moveTo(-3.2, -0.7); g.quadraticCurveTo(-1.6, 1.5, 0, -0.7); g.quadraticCurveTo(1.6, 1.5, 3.2, -0.7); }));
      g.restore();
    }

    for (const gr of groups) {
      if (gr.edge) { g.beginPath(); for (const c of gr.caps.slice(gr.from)) cap(g, c, 0.8); g.fillStyle = gr.edge; g.fill(); }
      for (const c of gr.caps) { g.beginPath(); cap(g, c); g.fillStyle = gr.fill; g.fill(); }
      if (gr.part === "tail") {
        if (coat.stripe) {
          for (let i = 1; i < gr.caps.length - 2; i += 2) {
            const c = gr.caps[i];
            const along = (u) => [c[0] + (c[3] - c[0]) * u, c[1] + (c[4] - c[1]) * u, c[2] + (c[5] - c[2]) * u];
            g.beginPath(); cap(g, along(0.25).concat(along(0.75)), -0.3); g.fillStyle = coat.stripe; g.fill();
          }
        }
        // A plume's tip is narrower than the plume, or it reads as a spot seen end-on.
        g.beginPath(); for (const c of gr.caps.slice(-2)) cap(g, c, -0.9 - shape.tailPlume * 0.45); g.fillStyle = coat.tip; g.fill();
      }
      if (gr.part === "head") face(gr);
    }

    effects(g, p, pr(headWorld), t);
    g.restore();
  }

  /* Zs, hearts and dizzy stars around the head. */
  function effects(g, p, hs, t) {
    if (p.zzz > 0.5) {
      for (let i = 0; i < 3; i++) {
        const u = (t * 0.35 + i / 3) % 1;
        g.save(); g.translate(hs[0] + 26 + u * 14 + sin(u * 6) * 2, hs[1] - 22 - u * 30); g.scale(0.55 + u * 0.55, 0.55 + u * 0.55); g.globalAlpha = sin(u * PI);
        for (const [color, width] of [[WHITE, 7], [INK, 2.8]]) {
          g.beginPath(); g.moveTo(-4, -5); g.lineTo(4, -5); g.lineTo(-4, 5); g.lineTo(4, 5); g.lineWidth = width; g.strokeStyle = color; g.lineJoin = g.lineCap = "round"; g.stroke();
        }
        g.restore();
      }
    }
    if (p.heart > 0.5) {
      for (let i = 0; i < 3; i++) {
        const u = (t * 0.55 + i / 3) % 1;
        g.save(); g.translate(hs[0] + [-24, 4, 27][i] + sin(u * 7) * 3, hs[1] - 30 - u * 24); g.scale(0.5 + u * 0.4, 0.5 + u * 0.4); g.globalAlpha = sin(u * PI);
        g.beginPath(); g.moveTo(0, 7); g.bezierCurveTo(-14, -3, -6, -12, 0, -5); g.bezierCurveTo(6, -12, 14, -3, 0, 7); g.lineJoin = "round"; g.lineWidth = 5; g.strokeStyle = INK; g.stroke(); g.fillStyle = COLLAR; g.fill();
        g.restore();
      }
    }
    if (p.dizzy > 0.5) {
      for (let i = 0; i < 3; i++) {
        const a = t * 4 + i * 2.1, r1 = 5.6;
        g.save(); g.translate(hs[0] + cos(a) * 28, hs[1] - 33 + sin(a) * 7); g.beginPath();
        for (let j = 0; j < 10; j++) { const radius = j % 2 ? r1 * 0.48 : r1, b = j * PI / 5 - PI / 2; g[j ? "lineTo" : "moveTo"](cos(b) * radius, sin(b) * radius); }
        g.closePath(); g.lineJoin = "round"; g.lineWidth = 4; g.strokeStyle = WHITE; g.stroke(); g.fillStyle = STAR; g.fill();
        g.restore();
      }
    }
  }

  // ---------- Laser dot ----------

  /* Hot core on the pointer's hot spot, a glow that melts away, a light streak when moving, a flash on click.
     trail = [[x, y], ...] newest last; sinceClick = seconds since the last click. */
  function laser(g, x, y, k, trail, sinceClick) {
    const c = sinceClick == null ? 9 : sinceClick, hit = c < 0.32 ? 1 - c / 0.32 : 0, R = 11 * k * (1 + hit * 0.35);
    const m = trail.length;
    function streak(w, a) { // one tapered ribbon, so overlapping segments never show
      const left = [], right = [];
      let length = 0;
      for (let i = 0; i < m; i++) {
        const p0 = trail[max(0, i - 1)], p1 = trail[min(m - 1, i + 1)], dx = p1[0] - p0[0], dy = p1[1] - p0[1], d = Math.hypot(dx, dy) || 1, h = w * k * Math.pow(i / (m - 1), 1.3);
        if (i) length += Math.hypot(trail[i][0] - trail[i - 1][0], trail[i][1] - trail[i - 1][1]);
        left.push([trail[i][0] - dy / d * h, trail[i][1] + dx / d * h]); right.unshift([trail[i][0] + dy / d * h, trail[i][1] - dx / d * h]);
      }
      if (length < 2) return;
      const H = g.createLinearGradient(trail[0][0], trail[0][1], x, y);
      H.addColorStop(0, "rgba(255,30,60,0)"); H.addColorStop(1, "rgba(255,30,60," + a + ")");
      g.beginPath(); left.concat(right).forEach((v, n) => g[n ? "lineTo" : "moveTo"](v[0], v[1])); g.closePath(); g.fillStyle = H; g.fill();
    }
    if (m > 2) { streak(4.2, 0.16); streak(2.1, 0.75); }
    function blob(r, stops) {
      const G = g.createRadialGradient(x, y, 0, x, y, r);
      for (const v of stops) G.addColorStop(v[0], v[1]);
      g.beginPath(); g.arc(x, y, r, 0, 2 * PI); g.fillStyle = G; g.fill();
    }
    blob(R, [0.6, 0.5, 0.33, 0.2, 0.11, 0.05, 0.015, 0].map((v, n) => [n / 7, "rgba(255,24,58," + v + ")"]));
    if (hit) { const e = 1 - hit * hit; g.beginPath(); g.arc(x, y, (5 + 9 * e) * k, 0, 2 * PI); g.lineWidth = 1.1 * k * hit; g.strokeStyle = "rgba(255,45,72," + 0.7 * hit + ")"; g.stroke(); }
    const q = 3.3 * k * (1 - 0.2 * hit);
    blob(q * 1.75, [[0, "rgba(255,170,182,.4)"], [0.55, "rgba(255,170,182,.34)"], [1, "rgba(255,205,212,0)"]]);
    blob(q * 1.12, [[0, "#FFC9D0"], [0.22, "#FF8093"], [0.5, "#FF2A48"], [0.84, "#F60F35"], [1, "rgba(246,15,53,0)"]]);
  }

  /** Sizes a canvas to its CSS box and returns a cleared context in CSS pixels. */
  function fit(canvas, w, h) {
    const k = Math.min(3, root.devicePixelRatio || 1);
    const pw = Math.round(w * k), ph = Math.round(h * k);
    if (canvas.width !== pw || canvas.height !== ph) { canvas.width = pw; canvas.height = ph; }
    const g = canvas.getContext("2d");
    g.setTransform(k, 0, 0, k, 0, 0); g.clearRect(0, 0, w, h);
    return g;
  }

  root.CatArt = { cats, look, pose, mix, ease, draw, laser, fit };
})(globalThis);
