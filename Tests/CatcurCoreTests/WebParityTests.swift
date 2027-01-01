import CoreGraphics
import JavaScriptCore
import XCTest
@testable import CatcurCore

/// Runs the website's port of the cat, site/cat-art.js and site/cat-brain.js, beside the app's code.
/// A change to the drawing or the behavior has to be made in both.
final class WebParityTests: XCTestCase {
    private var js: JSContext!

    override func setUpWithError() throws {
        js = JSContext()
        js.exceptionHandler = { _, error in XCTFail("JavaScript: \(error!)") }
        let site = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("site")
        for file in ["cat-art.js", "cat-brain.js"] {
            js.evaluateScript(try String(contentsOf: site.appendingPathComponent(file), encoding: .utf8))
        }
        js.evaluateScript(Self.harness)
    }

    func testCatsAndCoatsAreTheSame() {
        let web = js.evaluateScript("CatArt.cats.map(c => c.id + ':' + c.coats.map(k => k.id).join(','))")!.toArray() as! [String]
        XCTAssertEqual(web, CatKind.allCases.map { "\($0.rawValue):\($0.coats.map(\.id).joined(separator: ","))" })
    }

    func testDrawingMatches() {
        var looks: [(CatKind, String, [PoseName])] = []
        for kind in CatKind.allCases {
            for (i, coat) in kind.coats.enumerated() {
                looks.append((kind, coat.id, i == 0 ? PoseName.allCases : [.sit, .run, .sleep]))
            }
        }
        let drawer = CatDrawer()
        for (kind, coat, poses) in looks {
            for (i, name) in poses.enumerated() {
                // Turn a little between poses, so markings are seen from many sides.
                let t = 0.41 + Double(i % 3) * 0.48, yaw = 0.2 + Double(i) * 0.37
                let recorder = RecordingCanvas()
                drawer.draw(recorder, PoseLibrary.pose(name, t), DrawOptions(x: 100, y: 150, scale: 0.96, yaw: yaw, time: t, look: CatLook(kind, coat: coat)))
                let web = js.objectForKeyedSubscript("drawOps").call(withArguments: [kind.rawValue, coat, name.rawValue, t, yaw])!.toArray() as! [[Any]]
                if !assertSame(recorder.ops, web, "\(kind) \(coat) \(name) yaw=\(yaw)") { return }
            }
        }
    }

    func testLaserMatches() {
        let trail = [(60.0, 70.0), (68, 74), (79, 78), (90, 85), (100, 90)]
        for (scale, click) in [(1.0, nil), (1.4, 0.1)] as [(Double, Double?)] {
            let recorder = RecordingCanvas()
            LaserDrawing.draw(recorder, x: 100, y: 90, scale: scale, trail: trail.map { TrailPoint(SIMD2($0.0, $0.1), age: 0) }, sinceClick: click)
            let web = js.objectForKeyedSubscript("laserOps").call(withArguments: [scale, trail.map { [$0.0, $0.1] }, click ?? 9])!.toArray() as! [[Any]]
            assertSame(recorder.ops, web, "laser scale=\(scale)")
        }
    }

    // MARK: - Behavior

    private enum Event {
        case move(Double, Double)
        case click
        case scroll(Double)
        case text(Bool)
        case key
        case menu(Bool)
        case sleep(Bool)
    }

    /// Feeds both the same events, 60 frames a second, and compares the cat after every frame.
    /// Idle actions are random, so no script lets a sitting cat rest for 1.5 s.
    private func run(_ script: [(Double, Event)], seconds: Double, file: StaticString = #filePath, line: UInt = #line) -> Set<String> {
        let brain = CatBrain()
        brain.screens = [CGRect(x: 0, y: 0, width: 1000, height: 700)]
        js.evaluateScript("brain = new CatBrain(); brain.screen = { minX: 0, minY: 0, maxX: 1000, maxY: 700 };")
        func web(_ call: String) { js.evaluateScript("brain.\(call)") }

        brain.teleport(to: SIMD2(300, 430))
        web("teleport({ x: 300, y: 430 })")
        brain.pointerMoved(to: SIMD2(380, 400), at: 0)
        web("pointerMoved({ x: 380, y: 400 }, 0)")

        var pending = script.sorted { $0.0 < $1.0 }[...]
        var states: Set<String> = []
        for frame in 0...Int(seconds * 60) {
            let t = Double(frame) / 60
            while let (time, event) = pending.first, time <= t {
                pending.removeFirst()
                switch event {
                case .move(let x, let y):
                    brain.pointerMoved(to: SIMD2(x, y), at: t)
                    web("pointerMoved({ x: \(x), y: \(y) }, \(t))")
                case .click:
                    brain.leftClick(at: t)
                    web("leftClick(\(t))")
                case .scroll(let delta):
                    brain.scroll(delta, at: t)
                    web("scroll(\(delta), \(t))")
                case .text(let on):
                    brain.setOverText(on, at: t)
                    web("setOverText(\(on), \(t))")
                case .key:
                    brain.typed(at: t)
                    web("typed(\(t))")
                case .menu(let open):
                    brain.setMenu(open ? CGRect(x: 500, y: 300, width: 160, height: 200) : nil, at: t)
                    web("setMenu(\(open ? "{ x: 500, y: 300, width: 160, height: 200 }" : "null"), \(t))")
                case .sleep(let on):
                    brain.setForcedSleep(on, at: t)
                    web("setForcedSleep(\(on), \(t))")
                }
            }
            brain.update(to: t)
            web("update(\(t))")
            let shot = js.evaluateScript("snapshot()")!.toArray()!
            let now = brain.frame
            let want = [now.position.x, now.position.y, now.yaw, now.scale, now.pose.hip.x, now.pose.head.z, now.pose.look.x, now.pose.tail[2], now.pose.lift, now.pose.spin, now.pose.eye]
            let state = shot[0] as! String
            let got = shot.dropFirst().map { ($0 as! NSNumber).doubleValue }
            states.insert(state)
            if state != brain.state.rawValue || zip(got, want).contains(where: { abs($0 - $1) > 0.01 }) {
                XCTFail("t=\(t): web \(state) \(got), app \(brain.state.rawValue) \(want)", file: file, line: line)
                break
            }
        }
        return states
    }

    /// Small movements back and forth, to keep a cat from settling into an idle action.
    private func sweep(from a: (Double, Double), to b: (Double, Double), start: Double, duration: Double) -> [(Double, Event)] {
        let steps = Int(duration * 60)
        return (1...steps).map { i in
            let k = Double(i) / Double(steps)
            return (start + Double(i) / 60, .move(a.0 + (b.0 - a.0) * k, a.1 + (b.1 - a.1) * k))
        }
    }

    func testFollowingAndClickingMatch() {
        // The cat has sat down by 1.4 s, so it looks first and then follows.
        var script = sweep(from: (380, 400), to: (820, 250), start: 1.4, duration: 0.3)
        script += [(2.8, .click), (3.2, .click)]
        script += sweep(from: (820, 250), to: (120, 500), start: 4.0, duration: 0.1)
        script += [(4.3, .click)]
        let states = run(script, seconds: 5.7)
        XCTAssertTrue(states.isSuperset(of: ["notice", "move", "arrived", "swatL", "swatR", "crouch", "pounce"]), "\(states)")
    }

    func testRollingAndShakingMatch() {
        var script: [(Double, Event)] = [(0.3, .scroll(120)), (0.4, .scroll(120))]
        for i in 0..<12 { script.append((2.0 + Double(i) * 0.07, .move(i % 2 == 0 ? 520 : 380, 400))) }
        for i in 0..<16 { script.append((5.0 + Double(i) * 0.08, .move(i % 2 == 0 ? 405 : 375, 400))) }
        let states = run(script, seconds: 7)
        XCTAssertTrue(states.isSuperset(of: ["roll", "dizzy", "purr"]), "\(states)")
    }

    func testTextMenuAndSleepMatch() {
        var script: [(Double, Event)] = [(0.2, .text(true)), (1.0, .key)]
        script += sweep(from: (380, 400), to: (480, 320), start: 1.8, duration: 0.3)
        script += [(2.2, .text(false)), (3.0, .menu(true)), (3.6, .click), (4.2, .menu(false)), (4.8, .sleep(true)), (6.0, .sleep(false))]
        let states = run(script, seconds: 8)
        XCTAssertTrue(states.isSuperset(of: ["sleep", "stretch", "move"]), "\(states)")
    }

    // MARK: - Comparison

    @discardableResult
    private func assertSame(_ actual: [RecordingCanvas.Op], _ web: [[Any]], _ label: String, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        for (index, (a, w)) in zip(actual, web).enumerated() {
            let name = w[0] as! String
            let values = w.dropFirst().map { ($0 as! NSNumber).doubleValue }
            if a.name != name || a.values.count != values.count || zip(a.values, values).contains(where: { abs($0 - $1) > 0.01 }) {
                XCTFail("\(label) op \(index): web \(name) \(values), app \(a.name) \(a.values)", file: file, line: line)
                return false
            }
        }
        XCTAssertEqual(web.count, actual.count, label, file: file, line: line)
        return web.count == actual.count
    }

    /// A canvas that records calls in the same form as RecordingCanvas.
    private static let harness = """
    var brain;
    function snapshot() {
      var p = brain.output;
      return [brain.state, brain.position.x, brain.position.y, brain.yaw, brain.scale, p.hip[0], p.head[2], p.look[0], p.tail[2], p.lift, p.spin, p.eye];
    }
    function color(s) {
      var m = /^#([0-9a-f]{6})$/i.exec(s);
      if (m) { var n = parseInt(m[1], 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255, 1]; }
      var p = s.replace(/^rgba?\\(/, '').replace(/\\)$/, '').split(',').map(Number);
      return [p[0], p[1], p[2], p.length > 3 ? p[3] : 1];
    }
    function recorder(ops) {
      var g = { fillStyle: '#000000', strokeStyle: '#000000', lineWidth: 1 };
      function op(name, args) { ops.push([name].concat(args || [])); }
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
      Object.defineProperty(g, 'globalAlpha', { set: function (v) { op('alpha', [v]); } });
      return g;
    }
    function drawOps(cat, coat, name, t, yaw) {
      var ops = [];
      CatArt.draw(recorder(ops), CatArt.pose(name, t), { x: 100, y: 150, s: 0.96, yaw: yaw, t: t, look: CatArt.look(cat, coat) });
      return ops;
    }
    function laserOps(scale, trail, click) {
      var ops = [];
      CatArt.laser(recorder(ops), 100, 90, scale, trail, click);
      return ops;
    }
    """
}
