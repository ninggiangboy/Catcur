/* Runs after catcur.js in jsc. Prints poses and drawing call streams as JSON. */
var C = window.Catcur;

function num(v) { return Math.round(v * 1000) / 1000; }

function color(s) {
  var m = /^#([0-9a-f]{6})$/i.exec(s);
  if (m) { var n = parseInt(m[1], 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255, 1]; }
  if (/^#fff$/i.test(s)) return [255, 255, 255, 1];
  var p = s.replace(/^rgba?\(/, '').replace(/\)$/, '').split(',').map(Number);
  return [p[0], p[1], p[2], p.length > 3 ? p[3] : 1];
}

function recorder(ops) {
  var g = { fillStyle: '#000', strokeStyle: '#000', lineWidth: 1, globalAlpha: 1, lineCap: '', lineJoin: '' };
  function op(name, args) { ops.push([name].concat((args || []).map(num))); }
  function simple(name, as) { g[name] = function () { op(as || name, Array.prototype.slice.call(arguments)); }; }
  ['save', 'restore', 'translate', 'scale', 'transform', 'beginPath', 'closePath', 'clip'].forEach(function (n) { simple(n); });
  simple('moveTo', 'move'); simple('lineTo', 'line'); simple('quadraticCurveTo', 'quad'); simple('bezierCurveTo', 'curve');
  g.arc = function (x, y, r, a, b) { op('arc', [x, y, r, a, b]); };
  g.ellipse = function (x, y, rx, ry) { op('ellipse', [x, y, rx, ry]); };
  function gradient(kind, geometry) { var stops = []; return { kind: kind, geometry: geometry, stops: stops, addColorStop: function (at, c) { stops.push([at].concat(color(c))); } }; }
  g.createLinearGradient = function (x0, y0, x1, y1) { return gradient('fillLinear', [x0, y0, x1, y1]); };
  g.createRadialGradient = function (x0, y0, r0, x1, y1, r1) { return gradient('fillRadial', [x1, y1, r1]); };
  g.fill = function () {
    var s = g.fillStyle;
    if (typeof s === 'string') op('fill', color(s));
    else op(s.kind, s.geometry.concat([].concat.apply([], s.stops)));
  };
  g.stroke = function () { op('stroke', color(g.strokeStyle).concat([g.lineWidth])); };
  var alpha = 1;
  Object.defineProperty(g, 'globalAlpha', { set: function (v) { alpha = v; op('alpha', [v]); }, get: function () { return alpha; } });
  return g;
}

var names = ['idle', 'walk', 'run', 'sit', 'loaf', 'sleep', 'swatL', 'swatR', 'stalk', 'pounce', 'roll', 'purr', 'dizzy', 'groom', 'yawn', 'tilt', 'stretch'];
var times = [0, 0.13, 0.41, 0.9, 1.37, 3.3];

var poses = [];
names.forEach(function (name) {
  times.forEach(function (t) { poses.push({ name: name, t: t, pose: C.pose(name, t) }); });
});

var draws = [];
function record(name, t, yaw) {
  var ops = [];
  C.draw(recorder(ops), C.pose(name, t), { x: 100, y: 150, s: 0.96, yaw: yaw, t: t });
  draws.push({ name: name, t: t, yaw: yaw, ops: ops });
}
names.forEach(function (name, i) { record(name, 0.41, 0.7); record(name, 1.37, 0.2 + i * 0.37); });
for (var d = 0; d < 8; d++) record('walk', 0.13, d * Math.PI / 4 + 0.001);

var lasers = [];
[
  { scale: 1, click: null, trail: [] },
  { scale: 1.4, click: 0.1, trail: [] },
  { scale: 1, click: null, trail: [[60, 70, 0.9], [68, 74, 0.7], [79, 78, 0.4], [90, 85, 0.2], [100, 90, 0]] }
].forEach(function (l) {
  var ops = [];
  C.laser(recorder(ops), 100, 90, l.scale, { trail: l.trail, click: l.click == null ? undefined : l.click });
  lasers.push({ scale: l.scale, click: l.click, trail: l.trail, ops: ops });
});

print(JSON.stringify({ poses: poses, draws: draws, lasers: lasers }));
