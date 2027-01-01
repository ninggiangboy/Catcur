/* Catcur: a cat made of 3D joints projected to 2D. Local axes: x forward, y to the cat's right, z up. */
(function () {
  var P = 0.42, SP = Math.sin(P), CP = Math.cos(P), PI = Math.PI;
  var C = { fur: '#2A2256', ear: '#46397F', paw: '#3B3172', tip: '#A08CFF', rim: '#CDC2FF', ink: '#1C1638', line: '#D9D0FF', blue: '#4FA3FF', green: '#3FD6A0', pink: '#FF8FA8', collar: '#FF5A5F', white: '#FFFFFF' };
  var sin = Math.sin, cos = Math.cos, max = Math.max, min = Math.min;

  function base() {
    return { hip: [-17, 0, 25], chest: [12, 0, 27], hipR: 15, chestR: 13.5, head: [23, 0, 57], look: [0, 0, 0],
      fl: [14, -9, 5], fr: [14, 9, 5], bl: [-19, -10, 5], br: [-19, 10, 5],
      tail: [1.05, 0.1, 0, 0], lift: 0, spin: 0, ear: 0, eye: 1, happy: 0, dizzy: 0, zzz: 0, wind: 0.2, pupil: 0.3, mouth: 0, heart: 0, ball: 0, wrap: 0 };
  }

  function pose(name, t) {
    var p = base(), a, k, s;
    var blink = (t % 3.4) > 3.26 ? 0.08 : 1;
    if (name === 'idle') {
      k = sin(t * 2); p.chest[2] += k * 0.6; p.head[2] += k * 0.9; p.tail[2] = sin(t * 1.6) * 0.3; p.tail[3] = sin(t * 1.6 - 1) * 0.12; p.eye = blink;
    } else if (name === 'walk') {
      a = t / 0.72 * 2 * PI;
      [['fl', 0], ['br', 0.35], ['fr', PI], ['bl', PI + 0.35]].forEach(function (l) { p[l[0]][0] += sin(a + l[1]) * 9; p[l[0]][2] += max(0, cos(a + l[1])) * 7; });
      k = cos(2 * a); p.hip[2] += k * 1.2; p.chest[2] -= k * 1.2; p.head[2] += k * 1.3; p.look[2] = sin(a) * 0.05;
      p.tail[2] = sin(a) * 0.25; p.tail[3] = sin(a - 1) * 0.1; p.wind = 0.5 + 0.12 * k; p.eye = blink;
    } else if (name === 'run') {
      a = t / 0.44 * 2 * PI;
      [['fl', 0], ['fr', 0.45], ['bl', PI], ['br', PI + 0.45]].forEach(function (l) { p[l[0]][0] += sin(a + l[1]) * 17; p[l[0]][2] += max(0, cos(a + l[1])) * 11; });
      s = sin(a); p.lift = 4 + 4 * cos(a + 0.6); p.hip[2] += s * 3.5; p.chest[2] -= s * 3; p.hip[0] -= 2; p.chest[0] += 3; p.head = [30, 0, 47 - s * 2];
      p.tail = [0.35 + s * 0.2, 0.06, 0, 0]; p.ear = 0.75; p.wind = 1 + s * 0.1;
    } else if (name === 'sit') {
      k = sin(t * 1.9); p.hip = [-7, 0, 18]; p.hipR = 18.5; p.chest = [4, 0, 37 + k * 0.5]; p.chestR = 11.5; p.head = [9, 0, 64 + k * 0.9];
      p.fl = [13, -5.5, 5]; p.fr = [13, 5.5, 5]; p.bl = [6, -16, 5]; p.br = [6, 16, 5];
      p.wrap = 1; p.tail = [-1, 0.2, 1.15, 0.17 + sin(t * 1.3) * 0.04]; p.eye = blink; p.wind = 0.05;
    } else if (name === 'sleep') {
      k = sin(t * 1.5); p.hip = [-12, 0, 18 + k * 0.6]; p.hipR = 20 + k * 0.5; p.chest = [9, 2, 16]; p.chestR = 16; p.head = [17, 9, 24 + k * 0.4]; p.look = [0.25, -0.22, 0.2];
      p.fl = [21, -7, 4]; p.fr = [24, 7, 4]; p.bl = [2, -17, 5]; p.br = [2, 17, 5];
      p.wrap = 1; p.tail = [-0.8, 0.14, 1.2, 0.25]; p.eye = 0; p.zzz = 1; p.wind = 0; p.ear = 0.2;
    } else if (name === 'swatL' || name === 'swatR') {
      /* wind up, strike with overshoot, recover */
      p = pose('sit', 0); k = min(1, t / 0.5); a = name === 'swatL' ? -1 : 1;
      var up = ease(k / 0.24) * (1 - ease((k - 0.24) / 0.14)), hit = ease((k - 0.24) / 0.14) * (1 - ease((k - 0.55) / 0.45));
      p[a < 0 ? 'fl' : 'fr'] = [13 + up * 5 + hit * 35, a * (5.5 + up * 9 - hit * 3), 5 + up * 52 + hit * 36];
      p.chest[0] += hit * 8 - up * 3; p.chest[2] -= hit * 3; p.head[0] += hit * 9 - up * 4; p.head[2] -= hit * 4; p.look = [0, -hit * 0.15, a * (up * 0.2 - hit * 0.12)];
      p.pupil = 1; p.ear = up * 0.35; p.tail[3] -= hit * 0.12;
    } else if (name === 'stalk') {
      k = min(1, t / 0.3); s = sin(t * 17) * k; p.hip = [-17, s * 2.6, 24]; p.chest = [13, 0, 17]; p.head = [28, 0, 33]; p.look = [0, 0.1, 0];
      p.fl = [27, -8, 5]; p.fr = [23, 8, 5]; p.bl[0] = -14 + s; p.br[0] = -14 - s; p.tail = [0.05, 0.06, sin(t * 9) * 0.45, sin(t * 9 - 1) * 0.12]; p.pupil = 1; p.ear = 0.12;
    } else if (name === 'pounce') {
      k = min(1, t); a = 0.5 - k; p.hip = [-15, 0, 26 - a * 14]; p.chest = [15, 0, 27 + a * 16]; p.head = [30, 0, 50 + a * 14]; p.look = [0, a * 0.5, 0];
      p.fl = [33 - max(0, -a) * 8, -8, 24 - k * 16]; p.fr = [36 - max(0, -a) * 8, 8, 26 - k * 16]; p.bl = [-31 + k * 24, -9, 9]; p.br = [-35 + k * 24, 9, 9]; p.tail = [0.25 + k * 0.8, 0.05, 0, 0]; p.pupil = 1; p.ear = 0.45;
    } else if (name === 'loaf') {
      k = sin(t * 1.6); p.hip = [-12, 0, 16 + k * 0.4]; p.hipR = 17.5; p.chest = [8, 0, 18 + k * 0.4]; p.chestR = 14.5; p.head = [17, 0, 41 + k * 0.7];
      p.fl = [18, -5, 5]; p.fr = [18, 5, 5]; p.bl = [-4, -14, 5]; p.br = [-4, 14, 5]; p.wrap = 1; p.tail = [-0.8, 0.14, 1.2, 0.22]; p.eye = 0.55; p.pupil = 0;
    } else if (name === 'groom') {
      p = pose('sit', t); s = ease(t / 0.35) * (1 - ease((t - 2.5) / 0.4)); k = sin(t * 9);
      p.fr = mix(p.fr, [23, 3, 47 + k * 3.5], s); p.look = [s * 0.1, -s * (0.32 + k * 0.1), s * 0.18]; p.head[2] -= s * (3 + k); p.head[0] += s * 2; p.eye = 1 - s;
    } else if (name === 'yawn') {
      p = pose('sit', t); s = ease(t / 0.5) * (1 - ease((t - 1.1) / 0.5)); p.mouth = s; p.eye = 1 - s; p.look = [0, s * 0.3, 0]; p.ear = s * 0.55; p.head[2] += s * 2;
    } else if (name === 'tilt') {
      p = pose('sit', t); s = ease(t / 0.25) * (1 - ease((t - 1.5) / 0.35)); p.look = [0, s * 0.05, s * 0.42]; p.head[1] += s * 3; p.pupil = 0.3 + s * 0.6;
    } else if (name === 'purr') {
      p = pose('sit', t); s = sin(t * 3.6); p.happy = 1; p.heart = 1; p.head[1] += s * 4; p.head[0] += 3; p.look = [s * 0.2, 0.12, s * 0.2]; p.fl[2] += max(0, s) * 4; p.fr[2] += max(0, -s) * 4; p.tail[2] += s * 0.12;
    } else if (name === 'roll') {
      p.hip = [-5, 0, 24]; p.chest = [6, 0, 28]; p.hipR = 23; p.chestR = 22; p.head = [15, 0, 42]; p.look = [0, -0.45, 0];
      p.fl = [27, -9, 18]; p.fr = [27, 9, 18]; p.bl = [16, -11, 6]; p.br = [16, 11, 6]; p.tail = [-1.3, -0.42, 0, 0];
      p.ball = 1; p.spin = t / 0.66 * 2 * PI; p.eye = 0; p.happy = 1; p.wind = 0; p.ear = 0.8;
    } else if (name === 'dizzy') {
      p = pose('sit', 0); a = t * 6; p.head[0] += cos(a) * 4; p.head[1] += sin(a) * 6; p.look = [sin(a) * 0.2, cos(a) * 0.14 - 0.05, sin(a) * 0.22];
      p.fl = [17, -13, 5]; p.fr = [17, 13, 5]; p.bl = [12, -19, 5]; p.br = [12, 19, 5]; p.dizzy = 1; p.ear = 0.55;
    } else if (name === 'stretch') {
      k = sin(min(1, t) * PI); p.hip[2] += k * 5; p.chest = [12 + k * 4, 0, 27 - k * 11]; p.head = [23 + k * 11, 0, 55 - k * 25];
      p.fl[0] += k * 23; p.fr[0] += k * 23; p.look[1] = k * 0.25; p.eye = 1 - k; p.happy = k; p.tail = [1.05 + k * 0.4, 0.1 - k * 0.25, 0, 0];
    }
    return p;
  }

  function mix(a, b, k) {
    if (typeof a === 'number') return a + (b - a) * k;
    if (Array.isArray(a)) return a.map(function (v, i) { return mix(v, b[i], k); });
    var o = {}; for (var i in a) o[i] = mix(a[i], b[i], k); return o;
  }

  function ease(k) { k = max(0, min(1, k)); return k * k * (3 - 2 * k); }

  function add(a, b, k) { return [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k]; }

  /* capsule with two radii: hull of two circles */
  function cap(g, x1, y1, r1, x2, y2, r2) {
    var dx = x2 - x1, dy = y2 - y1, d = Math.hypot(dx, dy);
    if (d <= Math.abs(r1 - r2) + 0.01) { var big = r1 > r2; g.moveTo((big ? x1 : x2) + max(r1, r2), big ? y1 : y2); g.arc(big ? x1 : x2, big ? y1 : y2, max(r1, r2), 0, 2 * PI); return; }
    var a = Math.atan2(dy, dx), b = Math.acos((r1 - r2) / d);
    g.moveTo(x1 + cos(a + b) * r1, y1 + sin(a + b) * r1);
    g.arc(x1, y1, r1, a + b, a - b + 2 * PI); g.arc(x2, y2, r2, a - b, a + b); g.closePath();
  }

  /* One liquid outline: smooth union of every limb on a coarse grid, traced as a single curve. */
  var N = 76, ST = 2.3, FA = new Float32Array(N * N), FB = new Float32Array(N * N);
  function field(F, limbs, ox, oy, k) {
    F.fill(99); var pad = k + 4;
    limbs.forEach(function (caps) {
      var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; caps.forEach(function (c) { x0 = min(x0, c[0] - c[2], c[3] - c[5]); x1 = max(x1, c[0] + c[2], c[3] + c[5]); y0 = min(y0, c[1] - c[2], c[4] - c[5]); y1 = max(y1, c[1] + c[2], c[4] + c[5]); });
      var i0 = max(0, Math.floor((x0 - pad - ox) / ST)), i1 = min(N - 1, Math.ceil((x1 + pad - ox) / ST)), j0 = max(0, Math.floor((y0 - pad - oy) / ST)), j1 = min(N - 1, Math.ceil((y1 + pad - oy) / ST)), n = caps.length;
      for (var j = j0; j <= j1; j++) for (var i = i0; i <= i1; i++) {
        var d = 99; for (var m = 0; m < n; m++) {
          var c = caps[m], px = ox + i * ST - c[0], py = oy + j * ST - c[1], dx = c[3] - c[0], dy = c[4] - c[1], L = dx * dx + dy * dy, u = L > 0.01 ? (px * dx + py * dy) / L : 0; u = u < 0 ? 0 : u > 1 ? 1 : u;
          var ex = px - dx * u, ey = py - dy * u, v = Math.sqrt(ex * ex + ey * ey) - c[2] - (c[5] - c[2]) * u; if (v < d) d = v;
        }
        var q = j * N + i, f = F[q], h = k - Math.abs(f - d); F[q] = (f < d ? f : d) - (h > 0 ? h * h / (4 * k) : 0);
      }
    });
  }
  function silhouette(g, body, tail) {
    var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; [].concat.apply([], body.concat(tail)).forEach(function (c) { x0 = min(x0, c[0] - c[2], c[3] - c[5]); x1 = max(x1, c[0] + c[2], c[3] + c[5]); y0 = min(y0, c[1] - c[2], c[4] - c[5]); y1 = max(y1, c[1] + c[2], c[4] + c[5]); });
    var ox = (x0 + x1) / 2 - N * ST / 2, oy = (y0 + y1) / 2 - N * ST / 2, next = {}, pt = {}, i, j; field(FA, body, ox, oy, 9); field(FB, tail, ox, oy, 12);
    for (i = 0; i < N * N; i++) if (FB[i] < FA[i]) FA[i] = FB[i];
    function edge(a, b) { var id = a < b ? a * 4 + (b - a === 1 ? 0 : 1) : b * 4 + (a - b === 1 ? 0 : 1); if (!pt[id]) { var t = FA[a] / (FA[a] - FA[b]), ax = a % N, ay = (a - ax) / N, bx = b % N, by = (b - bx) / N; pt[id] = [ox + (ax + (bx - ax) * t) * ST, oy + (ay + (by - ay) * t) * ST]; } return id; }
    for (j = 0; j < N - 1; j++) for (i = 0; i < N - 1; i++) {
      var a = j * N + i, b = a + 1, c = b + N, d = a + N, m = (FA[a] < 0 ? 1 : 0) | (FA[b] < 0 ? 2 : 0) | (FA[c] < 0 ? 4 : 0) | (FA[d] < 0 ? 8 : 0); if (m === 0 || m === 15) continue;
      var seg = [], v = [a, b, c, d];
      for (var e = 0; e < 4; e++) { var p = v[e], q = v[(e + 1) % 4]; if ((FA[p] < 0) !== (FA[q] < 0)) seg.push([edge(p, q), FA[p] < 0]); }
      /* walk with the inside on one hand: leave through in->out edges */
      if (seg.length === 2) { var o = seg[0][1] ? 0 : 1; next[seg[o][0]] = seg[1 - o][0]; } else if (seg.length === 4) { var s0 = seg[0][1] ? 0 : 1; next[seg[s0][0]] = seg[(s0 + 1) % 4][0]; next[seg[s0 + 2][0]] = seg[(s0 + 3) % 4][0]; }
    }
    g.beginPath();
    for (var k in next) { if (next[k] == null) continue; var run = [], z = k; while (next[z] != null) { run.push(pt[z]); var nz = next[z]; next[z] = null; z = nz; } if (run.length < 6) continue;
      var P0 = run[run.length - 1], P1 = run[0]; g.moveTo((P0[0] + P1[0]) / 2, (P0[1] + P1[1]) / 2);
      for (i = 0; i < run.length; i++) { var A = run[i], B = run[(i + 1) % run.length]; g.quadraticCurveTo(A[0], A[1], (A[0] + B[0]) / 2, (A[1] + B[1]) / 2); } g.closePath(); }
  }

  function draw(g, p, o) {
    var yaw = o.yaw == null ? 0.9 : o.yaw, s = o.s || 1, t = o.t || 0, cy = cos(yaw), sy = sin(yaw), cs = cos(p.spin), ss = sin(p.spin);
    function rot(v) { var x = v[0] * cs + v[2] * ss, z = -v[0] * ss + v[2] * cs; return [x * cy - v[1] * sy, x * sy + v[1] * cy, z]; }
    function world(v) { var q = rot([v[0], v[1], v[2] - 26]); q[2] += 26 + p.lift; return q; }
    function pr(w) { return [w[0], w[1] * SP - w[2] * CP]; }
    function dep(w) { return w[1] * CP + w[2] * SP; }
    var groups = [];
    function group(fill, hi, edge, caps, bias) {
      var d = 0; caps = caps.map(function (c) { var a = world(c[0]), b = world(c[2] || c[0]), A = pr(a), B = pr(b); d += (dep(a) + dep(b)) / 2; return [A[0], A[1], c[1], B[0], B[1], c[3] || c[1]]; });
      var gr = { fill: fill, hi: hi, edge: edge, caps: caps, d: d / caps.length + (bias || 0) }; groups.push(gr); return gr;
    }
    /* legs: upper part melts into the body, only the lower part gets a soft edge */
    [['fl', 'chest', -6, 2], ['fr', 'chest', 6, 2], ['bl', 'hip', -8, -1], ['br', 'hip', 8, -1]].forEach(function (l) {
      var j = p[l[1]], paw = p[l[0]], top = [j[0] + l[3], j[1] + l[2], j[2] - 5], mid = mix(top, paw, 0.5);
      var ank = mix(top, paw, 0.8); group(C.fur, C.fur, null, [[top, 6.6, mid, 5.4], [mid, 5.4, paw, 5], [paw, 5, add(paw, [1, 0, 0], 3.2), 5.4]], 0).from = 1; group(C.paw, C.paw, C.fur, [[mix(ank, paw, 0.6), 4.4, paw, 4.4], [paw, 4.4, add(paw, [1, 0, 0], 3.2), 4.8]], 1.5);
    });
    /* tail: long, tapering */
    var q = add(p.hip, [-1, 0, 0.1], p.hipR * 0.7), pt = p.tail[0], tm = 1 + (max(-1, min(1, cy * 3)) - 1) * p.wrap, yw = p.tail[2] * tm, pts = [q], i, tl = [];
    for (i = 0; i < 9; i++) { q = [q[0] - cos(pt) * cos(yw) * 7.4, q[1] + cos(pt) * sin(yw) * 7.4, max(5, q[2] + sin(pt) * 7.4)]; pts.push(q); pt += p.tail[1] * (i > 5 ? -2 : 1); yw += p.tail[3] * tm; tl.push([pts[i], 5.8 - i * 0.2, q, 5.6 - i * 0.2]); }
    var tg = group(C.fur, C.fur, null, tl, -2); tg.part = 'tail';
    tg.after = function () { g.beginPath(); tg.caps.slice(7).forEach(function (c) { cap(g, c[0], c[1], c[2] - 0.9, c[3], c[4], c[5] - 0.9); }); g.fillStyle = C.tip; g.fill(); };
    /* body and neck in one piece */
    var H = p.head, R = 22.5, nk = mix(p.chest, H, 0.62);
    group(C.fur, C.fur, null, [[p.hip, p.hipR, p.chest, p.chestR], [p.chest, p.chestR, nk, 10]], 0).part = 'torso';
    /* head frame */
    var hy = p.look[0], hp = p.look[1], hr = p.look[2];
    var F = [cos(hp) * cos(hy), cos(hp) * sin(hy), sin(hp)], L = [-sin(hy), cos(hy), 0], U = [-sin(hp) * cos(hy), -sin(hp) * sin(hy), cos(hp)];
    var L2 = [0, 1, 2].map(function (i) { return L[i] * cos(hr) + U[i] * sin(hr); }), U2 = [0, 1, 2].map(function (i) { return U[i] * cos(hr) - L[i] * sin(hr); }); L = L2; U = U2;
    function hd(f, l, u) { return add(add(add(H, F, f), L, l), U, u); }
    /* thin collar with a bell */
    var ax = [H[0] - p.chest[0], H[1] - p.chest[1], H[2] - p.chest[2]], al = Math.hypot(ax[0], ax[1], ax[2]) || 1; ax = ax.map(function (v) { return v / al; });
    var n = add(p.chest, ax, al * 0.1), e2 = [0, 1, 0], e1 = [ax[2], 0, -ax[0]], el = Math.hypot(e1[0], e1[2]) || 1; e1 = [e1[0] / el, 0, e1[2] / el];
    function ring(a, q) { return add(add(n, e1, cos(a) * (q || 12)), e2, sin(a) * (q || 12)); }
    var arcs = []; for (i = 0; i < 24; i++) arcs.push([ring(i / 24 * 2 * PI), 2.5, ring((i + 1) / 24 * 2 * PI), 2.5]);
    var cw = dep(world(n)), front = arcs.filter(function (c) { return dep(world(c[0])) >= cw - 0.5; });
    if (front.length && !(p.ball > 0.5)) group(C.collar, C.collar, null, front, 4);
    var bw = ring(0, 13.5); if (dep(world(bw)) > cw && !(p.ball > 0.5)) group('#FFC83D', '#FFC83D', C.fur, [[add(bw, [0, 0, 1], -3.2), 3]], 6);
    /* head: wide cheeks, tall ears flowing out of the skull */
    var ears = [-1, 1].map(function (k) { return [hd(-2, k * 12.5, 11), 9.5, hd(-3 - p.ear * 15, k * (18.5 + p.ear * 4), 33 - p.ear * 13), 2.4]; });
    var head = group(C.fur, C.fur, null, ears.concat([[hd(0, -4.5, 0), R, hd(0, 4.5, 0), R], [hd(3, -8, -7), 15, hd(3, 8, -7), 15]]), 6);
    var hw = world(H), fw = rot(F), lw = rot(L), uw = rot(U);
    function facing(v) { return v[1] * CP + v[2] * SP; }
    head.after = function () {
      if (facing(fw) > 0) ears.forEach(function (e) {
        var a = world(mix(e[0], e[2], 0.3)), b = world(mix(e[0], e[2], 0.84)), A = pr(a), B = pr(b);
        g.beginPath(); cap(g, A[0], A[1], 4.8, B[0], B[1], 1.4); g.fillStyle = C.ear; g.fill();
      });
      var sk = [head.caps[2], head.caps[3]], big = sk[0], G = C.fur;
      function skull() { g.beginPath(); sk.forEach(function (c) { cap(g, c[0], c[1], c[2], c[3], c[4], c[5]); }); }
      skull(); g.fillStyle = G; g.fill(); g.save(); skull(); g.clip();
      function decal(az, elv, fn) {
        var ca = cos(az), sa = sin(az), ce = cos(elv), se = sin(elv);
        function m(a, b, d) { return [0, 1, 2].map(function (i) { return fw[i] * a + lw[i] * b + uw[i] * d; }); }
        var nn = m(ce * ca, ce * sa, se); if (facing(nn) < 0.03) return;
        var t1 = pr(m(-sa, ca, 0)), t2 = pr(m(-se * ca, -se * sa, ce)), O = pr(add(add(hw, nn, R), lw, sa * 4.5));
        g.save(); g.transform(t1[0], t1[1], -t2[0], -t2[1], O[0], O[1]); fn(); g.restore();
      }
      function ell(x, y, a, b, f) { g.beginPath(); g.ellipse(x, y, a, b, 0, 0, 2 * PI); g.fillStyle = f; g.fill(); }
      function line(f, w, col) { g.beginPath(); f(); g.lineWidth = w; g.lineCap = 'round'; g.lineJoin = 'round'; g.strokeStyle = col; g.stroke(); }
      [-1, 1].forEach(function (k) {
        decal(k * 0.5, -0.03, function () {
          if (p.dizzy > 0.5) line(function () { for (var i = 0; i <= 28; i++) { var r = i * 0.23, a = i * 0.52 + t * 7; g[i ? 'lineTo' : 'moveTo'](cos(a) * r, sin(a) * r); } }, 1.8, C.line);
          else if (p.happy > 0.5) line(function () { g.arc(0, 3, 5.6, PI * 1.12, PI * 1.88); }, 2.3, C.line);
          else if (p.eye < 0.25) line(function () { g.arc(0, -2.4, 5.6, PI * 0.12, PI * 0.88); }, 2.3, C.line);
          else {
            var h = 8.4 * p.eye, u = p.pupil || 0; ell(0, 0, 7.2, h, k < 0 ? C.blue : C.green);
            ell(0, 0.1, 2.8 + u * 1.5, (6 + u * 0.9) * p.eye, C.ink); ell(-2, -3 * p.eye, 1.9, 2 * p.eye, C.white);
          }
        });
      });
      decal(0, -0.27, function () { g.beginPath(); g.moveTo(-2.1, -1.1); g.quadraticCurveTo(0, -1.9, 2.1, -1.1); g.quadraticCurveTo(1.4, 1.1, 0, 1.4); g.quadraticCurveTo(-1.4, 1.1, -2.1, -1.1); g.fillStyle = C.pink; g.fill(); });
      if (p.mouth > 0.15) decal(0, -0.5, function () { ell(0, 0.6, 3.4, 5 * p.mouth, C.pink); });
      else decal(0, -0.42, function () { line(function () { g.moveTo(-3.2, -0.7); g.quadraticCurveTo(-1.6, 1.5, 0, -0.7); g.quadraticCurveTo(1.6, 1.5, 3.2, -0.7); }, 1.2, C.line); });
      g.restore();
    };
    g.save(); g.translate(o.x || 0, o.y || 0); g.scale(s, s);
    if (o.shadow !== false) {
      var h0 = world(p.hip), c0 = world(p.chest), k = 1 - min(0.4, p.lift / 30);
      g.save(); g.translate(3, 2); g.scale(1, 0.42); g.beginPath(); cap(g, h0[0], h0[1] * SP / 0.42, p.hipR * 1.25 * k, c0[0], c0[1] * SP / 0.42, p.chestR * 1.35 * k); g.fillStyle = 'rgba(35,42,59,.16)'; g.fill(); g.restore();
    }
    groups.sort(function (a, b) { return a.d - b.d; });
    if (o.outline !== 0) {
      var body = [], tailCaps = [], ow = o.outline || 2.6;
      groups.forEach(function (gr) { if (gr.fill !== C.fur) return; if (gr.part === 'tail') tailCaps.push(gr.caps); else if (gr === head) { body.push([gr.caps[0]], [gr.caps[1]], gr.caps.slice(2)); } else body.push(gr.caps); if (gr.part === 'torso') tailCaps.push([gr.caps[0]]); });
      silhouette(g, body, tailCaps); g.lineJoin = 'round'; g.lineWidth = ow * 2; g.strokeStyle = C.rim; g.stroke(); g.fillStyle = C.fur; g.fill();
    }
    groups.forEach(function (gr) {
      if (gr.edge) { g.beginPath(); gr.caps.slice(gr.from || 0).forEach(function (c) { cap(g, c[0], c[1], c[2] + 0.8, c[3], c[4], c[5] + 0.8); }); g.fillStyle = gr.edge; g.fill(); }
      gr.caps.forEach(function (c) { g.beginPath(); cap(g, c[0], c[1], c[2], c[3], c[4], c[5]); g.fillStyle = gr.fill; g.fill(); });
      if (gr.after) gr.after();
    });
    if (o.bones) {
      g.strokeStyle = '#FF5A5F'; g.fillStyle = '#fff'; g.lineWidth = 1.6; var J = [p.hip, p.chest, p.head].map(function (v) { return pr(world(v)); });
      g.beginPath(); J.forEach(function (v, i) { g[i ? 'lineTo' : 'moveTo'](v[0], v[1]); });
      [['fl', 1], ['fr', 1], ['bl', 0], ['br', 0]].forEach(function (l) { var v = pr(world(p[l[0]])); g.moveTo(J[l[1]][0], J[l[1]][1]); g.lineTo(v[0], v[1]); J.push(v); });
      pts.forEach(function (v, i) { v = pr(world(v)); g[i ? 'lineTo' : 'moveTo'](v[0], v[1]); if (i % 2) J.push(v); }); g.stroke();
      J.forEach(function (v) { g.beginPath(); g.arc(v[0], v[1], 2.6, 0, 2 * PI); g.fill(); g.stroke(); });
    }
    var hs = pr(hw);
    if (p.zzz > 0.5) [0, 1, 2].forEach(function (i) {
      var u = (t * 0.35 + i / 3) % 1; g.save(); g.translate(hs[0] + 26 + u * 14 + sin(u * 6) * 2, hs[1] - 22 - u * 30); g.scale(0.55 + u * 0.55, 0.55 + u * 0.55); g.globalAlpha = sin(u * PI);
      [['#fff', 7], [C.ink, 2.8]].forEach(function (z) { g.beginPath(); g.moveTo(-4, -5); g.lineTo(4, -5); g.lineTo(-4, 5); g.lineTo(4, 5); g.lineWidth = z[1]; g.strokeStyle = z[0]; g.lineJoin = g.lineCap = 'round'; g.stroke(); }); g.restore();
    });
    if (p.heart > 0.5) [0, 1, 2].forEach(function (i) {
      var u = (t * 0.55 + i / 3) % 1; g.save(); g.translate(hs[0] + [-24, 4, 27][i] + sin(u * 7) * 3, hs[1] - 30 - u * 24); g.scale(0.5 + u * 0.4, 0.5 + u * 0.4); g.globalAlpha = sin(u * PI);
      g.beginPath(); g.moveTo(0, 7); g.bezierCurveTo(-14, -3, -6, -12, 0, -5); g.bezierCurveTo(6, -12, 14, -3, 0, 7); g.lineJoin = 'round'; g.lineWidth = 5; g.strokeStyle = C.ink; g.stroke(); g.fillStyle = C.collar; g.fill(); g.restore();
    });
    if (p.dizzy > 0.5) [0, 1, 2].forEach(function (i) {
      var a = t * 4 + i * 2.1, r1 = 5.6; g.save(); g.translate(hs[0] + cos(a) * 28, hs[1] - 33 + sin(a) * 7); g.beginPath();
      for (var j = 0; j < 10; j++) { var r = j % 2 ? r1 * 0.48 : r1, b = j * PI / 5 - PI / 2; g[j ? 'lineTo' : 'moveTo'](cos(b) * r, sin(b) * r); } g.closePath(); g.lineJoin = 'round'; g.lineWidth = 4; g.strokeStyle = '#fff'; g.stroke(); g.fillStyle = '#F6BE3B'; g.fill(); g.restore();
    });
    g.restore();
  }

  /* fit a canvas to its CSS box, return ctx in CSS px */
  function fit(c, w, h) { var k = 2; if (c.width !== w * k || c.height !== h * k) { c.width = w * k; c.height = h * k; } var g = c.getContext('2d'); g.setTransform(k, 0, 0, k, 0, 0); g.clearRect(0, 0, w, h); return g; }

  /* draws every <canvas data-pose> under root; loops unless motion is reduced */
  function board(root) {
    var last = 0, seen = new WeakMap(), io = new IntersectionObserver(function (es) { es.forEach(function (e) { seen.set(e.target, e.isIntersecting); }); }), mq = window.matchMedia('(prefers-reduced-motion: reduce)'), id = 0, list = Array.prototype.slice.call(root.querySelectorAll('canvas[data-pose]'));
    function one(c, now) {
      var d = c.dataset, w = +d.w, h = +d.h, len = { swatL: 1.6, swatR: 1.6, stretch: 2, stalk: 1.6, groom: 3.4, yawn: 2.6, tilt: 2.6, pounce: 1.5 }[d.pose], t = mq.matches || d.still ? +(d.at || 0) : now + (+(d.at || 0)); if (len) t = t % len;
      if (d.pose === 'laser') {
        var X = +d.x, Y = +d.y, L = { t: t }, S = +(d.s || 1); if (d.mode === 'click') L.click = mq.matches ? 0.1 : t % 1.4;
        if (d.mode === 'move') { var at = function (u) { return [X + cos(u * 2.6) * w * 0.33, Y + sin(u * 5.2) * h * 0.22]; }, u0 = mq.matches ? 0.5 : t; L.trail = []; for (var n = 10; n >= 0; n--) { var A = at(u0 - n * 0.014); L.trail.push([A[0], A[1], n / 10.5]); } A = at(u0); X = A[0]; Y = A[1]; }
        return laser(fit(c, w, h), X, Y, S, L);
      }
      var P0 = pose(d.pose, t);
      if (d.pose === 'pounce') { var v = t % 2; if (mq.matches) v = 1.1; P0 = v < 0.85 ? pose('stalk', v) : v < 1.25 ? pose('pounce', (v - 0.85) / 0.4) : pose('sit', t); if (v >= 0.85 && v < 1.25) { v = (v - 0.85) / 0.4; P0.lift = 150 * v * (1 - v); } }
      draw(fit(c, w, h), P0, { x: +(d.x || w / 2), y: +(d.y || h * 0.8), s: +(d.s || 1), yaw: +(d.yaw || 0.9), t: t, bones: !!d.bones, outline: d.outline ? +d.outline : undefined, shadow: d.shadow !== '0', lift: d.lift !== '0' });
    }
    function frame(ms) { if (!mq.matches && ms - last < 30) { id = requestAnimationFrame(frame); return; } last = ms; list.forEach(function (c) { if (!c.dataset.done && seen.get(c) !== false) { one(c, ms / 1000); if (c.dataset.still || mq.matches) c.dataset.done = 1; } }); id = mq.matches ? 0 : requestAnimationFrame(frame); }
    function change() { list.forEach(function (c) { delete c.dataset.done; }); if (!id) id = requestAnimationFrame(frame); }
    list.forEach(function (c) { io.observe(c); }); mq.addEventListener('change', change); id = requestAnimationFrame(frame);
    return function () { cancelAnimationFrame(id); io.disconnect(); mq.removeEventListener('change', change); };
  }

  /* laser: hot core on the pointer's hot spot, glow that melts away, a light streak when moving, a flash on click.
     o.trail = [[x, y, age 0..1], ...] newest last; o.click = seconds since the last click; */
  function laser(g, x, y, k, o) {
    k = k || 1; o = o || {}; var c = o.click == null ? 9 : o.click, hit = c < 0.32 ? 1 - c / 0.32 : 0, R = 11 * k * (1 + hit * 0.35), i, G;
    var tr = o.trail || [], m = tr.length;
    function streak(w, a) { /* one tapered ribbon, so overlapping segments never show */
      var L = [], Q = [], len = 0; for (i = 0; i < m; i++) {
        var p0 = tr[max(0, i - 1)], p1 = tr[min(m - 1, i + 1)], dx = p1[0] - p0[0], dy = p1[1] - p0[1], d = Math.hypot(dx, dy) || 1, h = w * k * Math.pow(i / (m - 1), 1.3); if (i) len += Math.hypot(tr[i][0] - tr[i - 1][0], tr[i][1] - tr[i - 1][1]);
        L.push([tr[i][0] - dy / d * h, tr[i][1] + dx / d * h]); Q.unshift([tr[i][0] + dy / d * h, tr[i][1] - dx / d * h]);
      }
      if (len < 2) return; var H = g.createLinearGradient(tr[0][0], tr[0][1], x, y); H.addColorStop(0, 'rgba(255,30,60,0)'); H.addColorStop(1, 'rgba(255,30,60,' + a + ')');
      g.beginPath(); L.concat(Q).forEach(function (v, n) { g[n ? 'lineTo' : 'moveTo'](v[0], v[1]); }); g.closePath(); g.fillStyle = H; g.fill();
    }
    if (m > 2) { streak(4.2, 0.16); streak(2.1, 0.75); }
    function blob(r, stops) { G = g.createRadialGradient(x, y, 0, x, y, r); stops.forEach(function (v) { G.addColorStop(v[0], v[1]); }); g.beginPath(); g.arc(x, y, r, 0, 2 * PI); g.fillStyle = G; g.fill(); }
    blob(R, [0.6, 0.5, 0.33, 0.2, 0.11, 0.05, 0.015, 0].map(function (v, n) { return [n / 7, 'rgba(255,24,58,' + v + ')']; }));
    if (hit) { var e = 1 - hit * hit; g.beginPath(); g.arc(x, y, (5 + 9 * e) * k, 0, 2 * PI); g.lineWidth = 1.1 * k * hit; g.strokeStyle = 'rgba(255,45,72,' + 0.7 * hit + ')'; g.stroke(); }
    var q = 3.3 * k * (1 - 0.2 * hit);
    blob(q * 1.75, [[0, 'rgba(255,170,182,.4)'], [0.55, 'rgba(255,170,182,.34)'], [1, 'rgba(255,205,212,0)']]);
    blob(q * 1.12, [[0, '#FFC9D0'], [0.22, '#FF8093'], [0.5, '#FF2A48'], [0.84, '#F60F35'], [1, 'rgba(246,15,53,0)']]);
  }

  /* live cat. T holds every threshold; the requirements doc lists the same values (pt, seconds). */
  var T = { gap: 16, start: 60, vmax: 950, brake: 1700, runAt: 260, notice: 0.12, sit: 1.2, loaf: 14, sleep: 32, swat: 0.5, stalk: 0.32, hunt: 0.95, leap: 0.4, leapMax: 340, scrollEnd: 0.35, dizzy: 2.3 };
  var RATE = { move: 26, idle: 11, sit: 9, loaf: 4.5, sleep: 3.5, swatL: 34, swatR: 34, stalk: 15, pounce: 26, roll: 20, dizzy: 13, stretch: 9, groom: 10, yawn: 9, tilt: 10, purr: 9 };
  var ACT = { groom: 3, yawn: 1.7, tilt: 2, stretch: 1.1 };

  function live(stage, canvas, onState, size) {
    var W = 0, Hh = 0, big = size || 1.4, menu = null, sc = big, off = 50 * sc + T.gap, mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    var x = 0, y = 0, vx = 0, vy = 0, yaw = 1.05, yawV = 0, phase = 0, side = -1, bare = false, trail = [], clickAt = -9, st = 'sit', clip = 0, now = 0, id = 0, shown = '';
    var mouse = null, since = 0, dot = true, cur = pose('sit', 0), acts = [], nextAct = 4, lastAct = '', hunt = 0, huntCool = 0, paw = 0, combo = 0;
    var dirX = 0, runX = 0, turns = [], cool = 0, wheelAt = -9, rollV = 0, spin = 0, leap = null, lean = 0, lastSp = 0;
    var tail = [0, 0], ear = [0, 0], sq = [0, 0], shake = 0, look = [0, 0, 0];
    function spring(q, to, k, c, dt) { q[1] += ((to - q[0]) * k - q[1] * c) * dt; q[0] += q[1] * dt; }
    function wrap(a) { return Math.atan2(sin(a), cos(a)); }
    function at(e) { var r = stage.getBoundingClientRect(), k = stage.offsetWidth / r.width; return [(e.clientX - r.left) * k, (e.clientY - r.top) * k]; }
    function go(n) { st = n; clip = 0; if (n === 'sit') nextAct = now + 2.5 + Math.random() * 3.5; }
    function busy() { return st === 'dizzy' || st === 'roll' || st === 'pounce'; }
    function swat() { go(paw++ % 2 ? 'swatR' : 'swatL'); }
    function spot() {
      if (!mouse) return [x, y];
      if ((x - mouse[0]) * side < -20) side = -side;
      if (mouse[0] + side * off < 55 * sc) side = 1; else if (mouse[0] + side * off > W - 55 * sc) side = -1;
      if (menu) { /* an open menu: slide along its edge, never over it */
        var gapX = 46 * sc + 8, left = menu[0] - gapX, right = menu[0] + menu[2] + gapX, goLeft = left > 40 * sc; side = goLeft ? -1 : 1;
        return [goLeft ? left : min(W - 40 * sc, right), min(Hh - 14 * sc, max(100 * sc, mouse[1] + 30 * sc))];
      }
      return [mouse[0] + side * off, min(Hh - 14 * sc, max(100 * sc, mouse[1] + 30 * sc))];
    }
    function startLeap() {
      var q = spot(), dx = q[0] - x, dy = q[1] - y, d = Math.hypot(dx, dy), k = d > T.leapMax ? T.leapMax / d : 1;
      leap = [x, y, x + dx * k, y + dy * k, min(1, d * k / 200)]; vx = vy = 0; go('pounce');
    }
    function move(e) {
      var m = at(e); if (mouse) {
        var dx = m[0] - mouse[0], d = Math.hypot(dx, m[1] - mouse[1]), dir = dx > 0 ? 1 : dx < 0 ? -1 : 0; if (d > 0.5) since = now;
        if (menu) { mouse = m; hunt = 0; turns = []; return; }
        if (d < 40) hunt += d;
        if (dir && dir !== dirX) { if (runX > 10) turns.push([now, runX]); runX = 0; dirX = dir; } runX += Math.abs(dx);
        turns = turns.filter(function (q) { return now - q[0] < 1.2; });
        var hard = turns.filter(function (q) { return now - q[0] < 0.7 && q[1] > 60; }), soft = turns.filter(function (q) { return q[1] <= 60; });
        if (now > cool && st !== 'pounce') {
          if (hard.length >= 4) { cool = now + 9.3; turns = []; vx = vy = 0; go('dizzy'); }
          else if (soft.length >= 5 && hard.length < 2 && st !== 'dizzy' && st !== 'roll') { cool = now + 4; turns = []; go('purr'); }
        }
      } mouse = m;
    }
    function down(e) {
      if (e.target.closest && e.target.closest('button,a')) return; move(e); since = now; clickAt = now; if (busy() || menu || e.button === 2) return;
      var q = spot(), d = Math.hypot(q[0] - x, q[1] - y);
      if (d > 70) { if (Math.hypot(vx, vy) > 200) startLeap(); else { go('stalk'); combo = -1; } } else { paw = st.indexOf('swat') < 0 ? 0 : paw; swat(); }
    }
    function wheel(e) { e.preventDefault(); since = now; if (menu || st === 'dizzy' || st === 'pounce') return; wheelAt = now; rollV = max(-620, min(620, rollV + e.deltaY * 2.2)); if (st !== 'roll') { spin = 0; vx = vy = 0; go('roll'); } }
    function noMenu(e) { e.preventDefault(); }

    function tick(ms) {
      var n = ms / 1000, dt = min(0.04, n - now || 0.016); now = n; clip += dt;
      if (stage.offsetWidth !== W || stage.offsetHeight !== Hh) { var first = !W; W = stage.offsetWidth; Hh = stage.offsetHeight; if (first) { x = W / 2; y = Hh * 0.62; } }
      sc += (big * (menu ? 0.45 : 1) - sc) * (1 - Math.exp(-dt * (menu ? 16 : 9))); off = 50 * sc + T.gap;
      var q = spot(), dx = q[0] - x, dy = q[1] - y, dist = Math.hypot(dx, dy), quiet = now - since;
      var covers = mouse && Math.abs(mouse[0] - x) < 50 * sc + 4 && mouse[1] > y - 100 * sc && mouse[1] < y + 12 * sc, away = dist > (menu ? 14 : T.start) || covers, faceMouse = mouse ? mouse[0] >= x : cos(yaw) >= 0;
      hunt = max(0, hunt - dt * 45);

      /* decisions */
      var calm = st === 'sit' || st === 'loaf' || ACT[st];
      if (calm && st !== 'stretch' && away) go('notice');
      else if (st === 'notice' && clip > T.notice) go(away ? 'move' : 'sit');
      else if (st === 'sleep' && clip > 1.6 && quiet < 0.1) { go('stretch'); shake = 1; }
      else if (ACT[st] && clip > ACT[st]) go('sit');
      else if (st === 'sit' && mouse && hunt > 130 && now > huntCool) { huntCool = now + 6; hunt = 0; combo = 2; go('stalk'); }
      else if (st === 'sit' && quiet > T.loaf) go('loaf');
      else if (st === 'sit' && !menu && now > nextAct && quiet > 1.5) { var c = ['groom', 'tilt', 'yawn', 'tilt', 'groom'].filter(function (v) { return v !== lastAct; }); lastAct = c[Math.floor(Math.random() * c.length)]; go(lastAct); }
      else if (st === 'loaf' && quiet > T.sleep) go('sleep');
      else if (st === 'stalk' && clip > (combo < 0 ? T.stalk : T.hunt)) { if (dist > 70) startLeap(); else { paw = 0; swat(); combo = max(0, combo - 1); } }
      else if ((st === 'swatL' || st === 'swatR') && clip > T.swat) { if (combo > 0) { combo--; swat(); } else go(away ? 'move' : 'sit'); }
      else if (st === 'purr' && clip > 2.6) go(away ? 'move' : 'sit');
      else if (st === 'dizzy' && clip > T.dizzy) { shake = 1; go('sit'); }
      else if (st === 'idle' && clip > T.sit) go('sit'); else if (st === 'idle' && away) go('move');

      /* motion: accelerate, cruise, brake on a curve */
      var goalYaw = null;
      if (st === 'move') {
        var want = min(T.vmax, Math.sqrt(2 * T.brake * dist)), ux = dist ? dx / dist : 0, uy = dist ? dy / dist : 0, sp0 = Math.hypot(vx, vy), k = 1 - Math.exp(-dt * (want < sp0 ? 18 : 6.5));
        vx += (ux * want - vx) * k; vy += (uy * want - vy) * k; var stepD = Math.hypot(vx, vy) * dt;
        if (dist < 3 || stepD >= dist) { x = q[0]; y = q[1]; vx = vy = 0; go('idle'); } else { x += vx * dt; y += vy * dt; }
        if (dist > 10) goalYaw = Math.atan2(uy, ux);
      } else if (st !== 'pounce') { vx = vy = 0; }
      if (st === 'pounce') {
        var u = min(1, clip / T.leap), e = u < 1 ? u : 1; x = leap[0] + (leap[2] - leap[0]) * e; y = leap[1] + (leap[3] - leap[1]) * e; goalYaw = Math.atan2(leap[3] - leap[1], leap[2] - leap[0]);
        if (u >= 1) { sq[1] += 5.5; ear[1] += 9; combo = 0; if (Math.hypot(q[0] - x, q[1] - y) < 90) { paw = 0; swat(); } else go('move'); }
      }
      if ((st === 'dizzy' || st === 'purr') && covers) { var dk = 1 - Math.exp(-dt * 3); x += dx * dk; y += dy * dk; }
      if (st === 'roll') {
        if (now - wheelAt > T.scrollEnd) rollV *= Math.exp(-dt * 5);
        var nx = max(70, min(W - 70, x + rollV * dt * (faceMouse ? 1 : -1))); if (!mouse || Math.abs(nx - mouse[0]) >= off || Math.abs(nx - mouse[0]) > Math.abs(x - mouse[0])) x = nx;
        if (!mq.matches) spin += rollV * dt / (25 * sc) * (Math.abs(rollV) < 60 ? 1.6 : 1);
        if (now - wheelAt > T.scrollEnd && Math.abs(rollV) < 70) { var full = Math.round(spin / (2 * PI)) * 2 * PI; spin += (full - spin) * (1 - Math.exp(-dt * 11)); if (Math.abs(full - spin) < 0.08) { spin = 0; rollV = 0; shake = 0.8; go('sit'); } }
      }
      var sp = Math.hypot(vx, vy);

      /* heading: the head turns first, the body follows on a spring */
      if (st === 'dizzy' && clip < 0.9 && !mq.matches) { yawV = 17 * (1 - clip / 0.9) + 1; }
      else {
        if (goalYaw == null) { var rest = st === 'sleep' || st === 'loaf' ? 0.6 : 1.05; goalYaw = st === 'stalk' ? Math.atan2(dist > 70 ? dy : 0.5, dist > 70 ? dx : faceMouse ? 1 : -1) : st === 'notice' ? yaw : st === 'roll' || st.indexOf('swat') === 0 ? (faceMouse ? 0.4 : PI - 0.4) : faceMouse ? rest : PI - rest; }
        var stiff = st === 'move' || st === 'pounce' ? 130 : 60; yawV += (wrap(goalYaw - yaw) * stiff - yawV * Math.sqrt(stiff) * 1.75) * dt;
      }
      yaw += yawV * dt;

      /* target pose */
      var name = st, goal, w = 0;
      if (st === 'move') {
        w = ease((sp / sc - T.runAt * 0.75) / (T.runAt * 0.7)); phase += sp * dt / ((58 + 92 * w) * sc);
        goal = mix(pose('idle', now), mix(pose('walk', phase * 0.72), pose('run', phase * 0.44), w), min(1, sp / 70)); name = w > 0.5 ? 'run' : 'walk';
      } else if (st === 'notice') { goal = pose('sit', now); goal.pupil = 1; goal.eye = 1; }
      else if (st === 'pounce') { goal = pose('pounce', clip / T.leap); goal.lift = 0; }
      else if (st === 'roll' && mq.matches) goal = pose('sit', now);
      else goal = pose(st, ACT[st] || busy() || st === 'stalk' || st.indexOf('swat') === 0 ? clip : now);
      goal.spin = 0;

      /* eyes and head track the dot */
      var ga = 0, gp = 0, track = { sit: 1, loaf: 0.7, notice: 1, idle: 1, stalk: 0.8, move: 0.5, tilt: 0.8, swatL: 0.6, swatR: 0.6 }[st] || 0;
      if (mouse && track) { var hx = mouse[0] - x, hyy = mouse[1] - y + 60 * sc; ga = max(-0.95, min(0.95, wrap(Math.atan2(hyy * 0.7 + 8, hx) - yaw))) * track; gp = max(-0.3, min(0.4, -hyy / 260)) * track; }
      if (st === 'move') { ga = max(-0.6, min(0.6, wrap(goalYaw - yaw) * 0.8)); gp = 0; }
      if (st !== 'sleep' && st !== 'roll' && !(st === 'dizzy' && clip < 0.9)) { var ha = yaw + ga; ga += max(-1.05, min(1.05, wrap(Math.atan2(max(sin(ha), 0.55), cos(ha)) - ha))); }
      var lk = 1 - Math.exp(-dt * (st === 'notice' ? 26 : 12)); look[0] += (ga - look[0]) * lk; look[1] += (gp - look[1]) * lk;

      cur = mix(cur, goal, 1 - Math.exp(-dt * (RATE[st] || 14)));
      var p = mix(cur, cur, 0);

      /* secondary motion layered on top */
      var acc = max(-1, min(1, (sp - lastSp) / dt / 2600)); lastSp = sp; lean += (acc - lean) * (1 - Math.exp(-dt * 12));
      spring(tail, max(-1.1, min(1.1, -yawV * 0.13)), 90, 9, dt); spring(ear, w * 0.15, 260, 13, dt); spring(sq, 0, 420, 24, dt); shake = max(0, shake - dt * 1.7);
      p.look[0] += look[0]; p.look[1] += look[1]; p.tail[2] += tail[0]; p.tail[3] += tail[0] * 0.13; p.ear += max(-0.3, ear[0]);
      if (st === 'move' || st === 'idle') {
        var br = max(0, -lean), ac = max(0, lean); p.hip[2] -= br * 6; p.hip[0] -= br * 4; p.fl[0] += br * 11; p.fr[0] += br * 11; p.head[0] -= br * 6; p.head[2] += br * 3; p.tail[0] += br * 0.7;
        p.chest[2] -= ac * 4; p.head[0] += ac * 5; p.head[2] -= ac * 4; p.ear += ac * 0.25;
      }
      if (shake > 0) { var sh = sin(now * 34) * shake; p.look[0] += sh * 0.42; p.look[2] += sh * 0.18; p.ear += Math.abs(sh) * 0.6; }
      var z = 1 - max(-0.12, min(0.3, sq[0])); p.hip[2] *= z; p.chest[2] *= z; p.head[2] *= z; p.hipR *= 1 + (1 - z) * 0.35; p.lift *= w || (st === 'move' ? 0 : 1);
      if (st === 'pounce') { var u2 = min(1, clip / T.leap); p.lift = 4 * u2 * (1 - u2) * (16 + 38 * leap[4]); }
      if (st === 'loaf' && (now % 5) > 4.4) p.eye = 0.05;
      p.spin = st === 'roll' ? spin : 0;

      var g = fit(canvas, W, Hh); draw(g, p, { x: x, y: y, s: sc, yaw: yaw, t: now }); 
      if (mouse) { var tl = trail[trail.length - 1]; if (!tl || tl[0] !== mouse[0] || tl[1] !== mouse[1]) trail.push([mouse[0], mouse[1], 0, now]); }
      trail = trail.filter(function (v) { v[2] = mq.matches ? 1 : (now - v[3]) / 0.14; return v[2] < 1; });
      if (dot && mouse) laser(g, mouse[0], mouse[1], bare ? 1.4 : 1, { trail: trail, click: now - clickAt, t: mq.matches ? 0 : now });
      if (name === 'notice') name = 'sit'; if (name !== shown) { shown = name; onState && onState(name); }
      id = requestAnimationFrame(tick);
    }
    stage.addEventListener('pointermove', move); stage.addEventListener('pointerdown', down); stage.addEventListener('wheel', wheel, { passive: false }); stage.addEventListener('contextmenu', noMenu); id = requestAnimationFrame(tick);
    return {
      play: function (n) {
        since = now; if (busy()) return;
        if (n === 'run') { mouse = [x < W / 2 ? W - 120 : 120, Hh * (0.3 + 0.35 * Math.random())]; return go('notice'); }
        if (n === 'pounce') { var d = x < W / 2 ? 1 : -1; mouse = [x + d * (260 + off), y - 30 * sc]; side = -d; combo = -1; return go('stalk'); }
        if (n === 'stalk') { combo = 2; return go('stalk'); }
        if (n === 'roll') { rollV = 520; wheelAt = now + 0.6; spin = 0; } if (n === 'sleep' || n === 'purr') mouse = null; if (n === 'dizzy') cool = now + 9.3; go(n);
      },
      laser: function (on) { dot = on; },
      /* rect = [x, y, w, h] of the open menu, or null when it closes */
      menu: function (rect) { if (rect && !menu && st !== 'move' && st !== 'sit' && st !== 'idle') { rollV = spin = 0; combo = 0; vx = vy = 0; go('idle'); } menu = rect; hunt = 0; turns = []; since = now; }, hideCursor: function (on) { bare = on; stage.style.cursor = on ? 'none' : ''; }, peek: function () { return { st: st, x: x, y: y, sp: lastSp, yaw: yaw, mouse: mouse }; },
      stop: function () { cancelAnimationFrame(id); stage.removeEventListener('pointermove', move); stage.removeEventListener('pointerdown', down); stage.removeEventListener('wheel', wheel); stage.removeEventListener('contextmenu', noMenu); }
    };
  }

  window.Catcur = { pose: pose, draw: draw, laser: laser, mix: mix, board: board, live: live, colors: C };
})();
