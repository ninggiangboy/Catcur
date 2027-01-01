import Foundation

public enum PoseName: String, CaseIterable {
    case idle, walk, run, sit, loaf, sleep, swatL, swatR, stalk, pounce, roll, purr, dizzy, groom, yawn, tilt, stretch
}

/// Smoothstep of `k` clamped to 0...1.
public func ease(_ k: Double) -> Double {
    let c = max(0, min(1, k))
    return c * c * (3 - 2 * c)
}

public enum PoseLibrary {
    public static func pose(_ name: PoseName, _ t: Double) -> Pose {
        var p = Pose()
        let blink = t.truncatingRemainder(dividingBy: 3.4) > 3.26 ? 0.08 : 1.0
        let pi = Double.pi
        switch name {
        case .idle:
            let k = sin(t * 2)
            p.chest.z += k * 0.6
            p.head.z += k * 0.9
            p.tail[2] = sin(t * 1.6) * 0.3
            p.tail[3] = sin(t * 1.6 - 1) * 0.12
            p.eye = blink
        case .walk:
            let a = t / 0.72 * 2 * pi
            func step(_ paw: inout V3, _ offset: Double) {
                paw.x += sin(a + offset) * 9
                paw.z += max(0, cos(a + offset)) * 7
            }
            step(&p.fl, 0)
            step(&p.br, 0.35)
            step(&p.fr, pi)
            step(&p.bl, pi + 0.35)
            let k = cos(2 * a)
            p.hip.z += k * 1.2
            p.chest.z -= k * 1.2
            p.head.z += k * 1.3
            p.look.z = sin(a) * 0.05
            p.tail[2] = sin(a) * 0.25
            p.tail[3] = sin(a - 1) * 0.1
            p.wind = 0.5 + 0.12 * k
            p.eye = blink
        case .run:
            let a = t / 0.44 * 2 * pi
            func step(_ paw: inout V3, _ offset: Double) {
                paw.x += sin(a + offset) * 17
                paw.z += max(0, cos(a + offset)) * 11
            }
            step(&p.fl, 0)
            step(&p.fr, 0.45)
            step(&p.bl, pi)
            step(&p.br, pi + 0.45)
            let s = sin(a)
            p.lift = 4 + 4 * cos(a + 0.6)
            p.hip.z += s * 3.5
            p.chest.z -= s * 3
            p.hip.x -= 2
            p.chest.x += 3
            p.head = V3(30, 0, 47 - s * 2)
            p.tail = SIMD4(0.35 + s * 0.2, 0.06, 0, 0)
            p.ear = 0.75
            p.wind = 1 + s * 0.1
        case .sit:
            let k = sin(t * 1.9)
            p.hip = V3(-7, 0, 18)
            p.hipR = 18.5
            p.chest = V3(4, 0, 37 + k * 0.5)
            p.chestR = 11.5
            p.head = V3(9, 0, 64 + k * 0.9)
            p.fl = V3(13, -5.5, 5)
            p.fr = V3(13, 5.5, 5)
            p.bl = V3(6, -16, 5)
            p.br = V3(6, 16, 5)
            p.wrap = 1
            p.tail = SIMD4(-1, 0.2, 1.15, 0.17 + sin(t * 1.3) * 0.04)
            p.eye = blink
            p.wind = 0.05
        case .sleep:
            let k = sin(t * 1.5)
            p.hip = V3(-12, 0, 18 + k * 0.6)
            p.hipR = 20 + k * 0.5
            p.chest = V3(9, 2, 16)
            p.chestR = 16
            p.head = V3(17, 9, 24 + k * 0.4)
            p.look = V3(0.25, -0.22, 0.2)
            p.fl = V3(21, -7, 4)
            p.fr = V3(24, 7, 4)
            p.bl = V3(2, -17, 5)
            p.br = V3(2, 17, 5)
            p.wrap = 1
            p.tail = SIMD4(-0.8, 0.14, 1.2, 0.25)
            p.eye = 0
            p.zzz = 1
            p.wind = 0
            p.ear = 0.2
        case .swatL, .swatR:
            // Wind up, strike with overshoot, recover.
            p = pose(.sit, 0)
            let k = min(1, t / 0.5)
            let a: Double = name == .swatL ? -1 : 1
            let up = ease(k / 0.24) * (1 - ease((k - 0.24) / 0.14))
            let hit = ease((k - 0.24) / 0.14) * (1 - ease((k - 0.55) / 0.45))
            let paw = V3(13 + up * 5 + hit * 35, a * (5.5 + up * 9 - hit * 3), 5 + up * 52 + hit * 36)
            if a < 0 { p.fl = paw } else { p.fr = paw }
            p.chest.x += hit * 8 - up * 3
            p.chest.z -= hit * 3
            p.head.x += hit * 9 - up * 4
            p.head.z -= hit * 4
            p.look = V3(0, -hit * 0.15, a * (up * 0.2 - hit * 0.12))
            p.pupil = 1
            p.ear = up * 0.35
            p.tail[3] -= hit * 0.12
        case .stalk:
            let k = min(1, t / 0.3)
            let s = sin(t * 17) * k
            p.hip = V3(-17, s * 2.6, 24)
            p.chest = V3(13, 0, 17)
            p.head = V3(28, 0, 33)
            p.look = V3(0, 0.1, 0)
            p.fl = V3(27, -8, 5)
            p.fr = V3(23, 8, 5)
            p.bl.x = -14 + s
            p.br.x = -14 - s
            p.tail = SIMD4(0.05, 0.06, sin(t * 9) * 0.45, sin(t * 9 - 1) * 0.12)
            p.pupil = 1
            p.ear = 0.12
        case .pounce:
            let k = min(1, t)
            let a = 0.5 - k
            p.hip = V3(-15, 0, 26 - a * 14)
            p.chest = V3(15, 0, 27 + a * 16)
            p.head = V3(30, 0, 50 + a * 14)
            p.look = V3(0, a * 0.5, 0)
            p.fl = V3(33 - max(0, -a) * 8, -8, 24 - k * 16)
            p.fr = V3(36 - max(0, -a) * 8, 8, 26 - k * 16)
            p.bl = V3(-31 + k * 24, -9, 9)
            p.br = V3(-35 + k * 24, 9, 9)
            p.tail = SIMD4(0.25 + k * 0.8, 0.05, 0, 0)
            p.pupil = 1
            p.ear = 0.45
        case .loaf:
            let k = sin(t * 1.6)
            p.hip = V3(-12, 0, 16 + k * 0.4)
            p.hipR = 17.5
            p.chest = V3(8, 0, 18 + k * 0.4)
            p.chestR = 14.5
            p.head = V3(17, 0, 41 + k * 0.7)
            p.fl = V3(18, -5, 5)
            p.fr = V3(18, 5, 5)
            p.bl = V3(-4, -14, 5)
            p.br = V3(-4, 14, 5)
            p.wrap = 1
            p.tail = SIMD4(-0.8, 0.14, 1.2, 0.22)
            p.eye = 0.55
            p.pupil = 0
        case .groom:
            p = pose(.sit, t)
            let s = ease(t / 0.35) * (1 - ease((t - 2.5) / 0.4))
            let k = sin(t * 9)
            p.fr = p.fr + (V3(23, 3, 47 + k * 3.5) - p.fr) * s
            p.look = V3(s * 0.1, -s * (0.32 + k * 0.1), s * 0.18)
            p.head.z -= s * (3 + k)
            p.head.x += s * 2
            p.eye = 1 - s
        case .yawn:
            p = pose(.sit, t)
            let s = ease(t / 0.5) * (1 - ease((t - 1.1) / 0.5))
            p.mouth = s
            p.eye = 1 - s
            p.look = V3(0, s * 0.3, 0)
            p.ear = s * 0.55
            p.head.z += s * 2
        case .tilt:
            p = pose(.sit, t)
            let s = ease(t / 0.25) * (1 - ease((t - 1.5) / 0.35))
            p.look = V3(0, s * 0.05, s * 0.42)
            p.head.y += s * 3
            p.pupil = 0.3 + s * 0.6
        case .purr:
            p = pose(.sit, t)
            let s = sin(t * 3.6)
            p.happy = 1
            p.heart = 1
            p.head.y += s * 4
            p.head.x += 3
            p.look = V3(s * 0.2, 0.12, s * 0.2)
            p.fl.z += max(0, s) * 4
            p.fr.z += max(0, -s) * 4
            p.tail[2] += s * 0.12
        case .roll:
            p.hip = V3(-5, 0, 24)
            p.chest = V3(6, 0, 28)
            p.hipR = 23
            p.chestR = 22
            p.head = V3(15, 0, 42)
            p.look = V3(0, -0.45, 0)
            p.fl = V3(27, -9, 18)
            p.fr = V3(27, 9, 18)
            p.bl = V3(16, -11, 6)
            p.br = V3(16, 11, 6)
            p.tail = SIMD4(-1.3, -0.42, 0, 0)
            p.ball = 1
            p.spin = t / 0.66 * 2 * pi
            p.eye = 0
            p.happy = 1
            p.wind = 0
            p.ear = 0.8
        case .dizzy:
            p = pose(.sit, 0)
            let a = t * 6
            p.head.x += cos(a) * 4
            p.head.y += sin(a) * 6
            p.look = V3(sin(a) * 0.2, cos(a) * 0.14 - 0.05, sin(a) * 0.22)
            p.fl = V3(17, -13, 5)
            p.fr = V3(17, 13, 5)
            p.bl = V3(12, -19, 5)
            p.br = V3(12, 19, 5)
            p.dizzy = 1
            p.ear = 0.55
        case .stretch:
            let k = sin(min(1, t) * pi)
            p.hip.z += k * 5
            p.chest = V3(12 + k * 4, 0, 27 - k * 11)
            p.head = V3(23 + k * 11, 0, 55 - k * 25)
            p.fl.x += k * 23
            p.fr.x += k * 23
            p.look.y = k * 0.25
            p.eye = 1 - k
            p.happy = k
            p.tail = SIMD4(1.05 + k * 0.4, 0.1 - k * 0.25, 0, 0)
        }
        return p
    }
}
