import CoreGraphics
import Foundation

/// Where the cat wants its feet: beside the pointer on the side it comes from,
/// or beside an open menu. Coordinates are y-down.
public struct StandingSpot {
    /// -1 stands left of the pointer, 1 right of it.
    public var side = -1.0

    public init() {}

    public static func offset(scale: Double) -> Double { 50 * scale + Tuning.standingGap }

    /// `clearOfText` keeps the line the pointer is on free: the cat stands below it, or above it
    /// where the screen has no room below.
    public mutating func target(cat: SIMD2<Double>, pointer: SIMD2<Double>, screen: CGRect, menu: CGRect?, scale: Double, clearOfText: Bool = false) -> SIMD2<Double> {
        let offset = Self.offset(scale: scale)
        let minX = Double(screen.minX), maxX = Double(screen.maxX)
        let minY = Double(screen.minY), maxY = Double(screen.maxY)
        if (cat.x - pointer.x) * side < -20 { side = -side }
        if pointer.x + side * offset < minX + 55 * scale {
            side = 1
        } else if pointer.x + side * offset > maxX - 55 * scale {
            side = -1
        }
        let reach = Tuning.catHeight * scale
        var y = min(maxY - 14 * scale, max(minY + reach, pointer.y + 30 * scale))
        if clearOfText && menu == nil {
            let below = pointer.y + Tuning.textGap + reach
            y = below <= maxY - 14 * scale ? below : max(minY + reach, pointer.y - Tuning.textGap)
        }
        if let menu {
            // Slide along the edge of an open menu, never over it.
            let gap = 46 * scale + 8
            let left = Double(menu.minX) - gap, right = Double(menu.maxX) + gap
            let goLeft = left > minX + 40 * scale
            side = goLeft ? -1 : 1
            return SIMD2(goLeft ? left : min(maxX - 40 * scale, right), y)
        }
        return SIMD2(pointer.x + side * offset, y)
    }

    /// The screen holding the point, or the nearest one.
    public static func screen(containing point: SIMD2<Double>, in screens: [CGRect]) -> CGRect {
        func distance(_ r: CGRect) -> Double {
            let dx = max(Double(r.minX) - point.x, 0, point.x - Double(r.maxX))
            let dy = max(Double(r.minY) - point.y, 0, point.y - Double(r.maxY))
            return dx * dx + dy * dy
        }
        return screens.min { distance($0) < distance($1) } ?? CGRect(x: -1e6, y: -1e6, width: 2e6, height: 2e6)
    }
}
