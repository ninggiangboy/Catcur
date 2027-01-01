/// Size of the transparent window that carries the cat, and where the feet sit in it.
public struct PanelLayout: Equatable {
    public let side: Double
    /// Feet position, measured from the panel's top left.
    public let anchor: SIMD2<Double>

    public static let small = PanelLayout(side: 140, anchor: SIMD2(70, 104))
    public static let medium = PanelLayout(side: 200, anchor: SIMD2(100, 150))
    public static let large = PanelLayout(side: 260, anchor: SIMD2(130, 196))
}

public enum CatSize: String, CaseIterable {
    case small, medium, large

    public var points: Double {
        switch self {
        case .small: return 64
        case .medium: return 96
        case .large: return 128
        }
    }

    public var scale: Double { points / 100 }

    public var panel: PanelLayout {
        switch self {
        case .small: return .small
        case .medium: return .medium
        case .large: return .large
        }
    }
}
