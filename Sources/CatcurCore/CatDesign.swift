/// The cats to choose from.
public enum CatKind: String, CaseIterable {
    case catcur, mochi, bong, siamese
}

/// What sets one cat's body apart from another's. The defaults are the original Catcur,
/// and every cat shares its skeleton and poses.
public struct CatShape: Equatable {
    public enum Accessory: Equatable { case bell, bow, collar, none }

    public var bodyScale = 1.0
    public var legScale = 1.0
    public var headRadius = 22.5
    /// Right cheek, from the head's centre: forward, sideways, up.
    public var cheek = V3(3, 8, -7)
    public var cheekRadius = 15.0
    public var earBase = V3(-2, 12.5, 11)
    public var earBaseRadius = 9.5
    public var earTip = V3(-3, 18.5, 33)
    public var earTipRadius = 2.4
    public var innerEarScale = 1.0
    public var eyeScale = 1.0
    public var tailSegments = 9
    public var tailSegmentLength = 7.4
    public var tailRadius = 5.8
    /// How much thinner each tail segment is than the one before.
    public var tailTaper = 0.2
    /// Extra radius in the middle of the tail.
    public var tailPlume = 0.0
    /// Long hair: ruffs on the cheeks and chest, tufts on the ears.
    public var isFluffy = false
    public var accessory = Accessory.bell
}

/// One colouring of a cat. The optional colours are markings, drawn only when present.
public struct CatCoat: Equatable {
    public let id: String
    public var fur: RGBA
    public var innerEar: RGBA
    public var paw: RGBA
    public var tip: RGBA
    public var rim: RGBA
    /// Closed eyes and mouth, drawn on the fur.
    public var line: RGBA
    public var ink = CatPalette.ink
    public var leftEye = RGBA(hex: 0x4FA3FF)
    public var rightEye = RGBA(hex: 0x3FD6A0)
    public var nose = RGBA(hex: 0xFF8FA8)
    public var collar = CatPalette.collar
    public var bell = RGBA(hex: 0xFFC83D)
    public var ear: RGBA?
    public var tail: RGBA?
    public var mask: RGBA?
    public var muzzle: RGBA?
    /// The mouth's colour where it lies on the muzzle.
    public var muzzleLine = CatPalette.ink
    public var bib: RGBA?
    public var stripe: RGBA?

    init(_ id: String, fur: UInt32, innerEar: UInt32, paw: UInt32, tip: UInt32, rim: UInt32, line: UInt32,
         _ markings: (inout CatCoat) -> Void = { _ in }) {
        self.id = id
        self.fur = RGBA(hex: fur)
        self.innerEar = RGBA(hex: innerEar)
        self.paw = RGBA(hex: paw)
        self.tip = RGBA(hex: tip)
        self.rim = RGBA(hex: rim)
        self.line = RGBA(hex: line)
        markings(&self)
    }

    /// Eyes of one colour.
    mutating func eyes(_ color: UInt32) {
        leftEye = RGBA(hex: color)
        rightEye = RGBA(hex: color)
    }

    /// A pale coat with dark face, ears, paws and tail.
    static func pointed(_ id: String, body: UInt32, point: UInt32, rim: UInt32) -> CatCoat {
        CatCoat(id, fur: body, innerEar: 0xC99A98, paw: point, tip: point, rim: rim, line: 0xF6EBDD) {
            $0.ear = RGBA(hex: point)
            $0.tail = RGBA(hex: point)
            $0.mask = RGBA(hex: point)
            $0.eyes(0x58B4FF)
        }
    }
}

public extension CatKind {
    var shape: CatShape { Self.shapes[self]! }

    /// The first is the default.
    var coats: [CatCoat] { Self.allCoats[self]! }

    private static let shapes: [CatKind: CatShape] = {
        var mochi = CatShape()
        mochi.bodyScale = 1.38
        mochi.legScale = 1.35
        mochi.headRadius = 24.5
        mochi.cheek = V3(3, 13, -8)
        mochi.cheekRadius = 17
        mochi.earBase = V3(-2, 14, 14)
        mochi.earBaseRadius = 9
        mochi.earTip = V3(-2, 19, 28)
        mochi.earTipRadius = 4.2
        mochi.innerEarScale = 0.9
        mochi.eyeScale = 1.08
        mochi.tailSegments = 6
        mochi.tailSegmentLength = 7
        mochi.tailRadius = 8
        mochi.tailTaper = 0.25
        mochi.accessory = .bow

        var bong = CatShape()
        bong.bodyScale = 1.08
        bong.legScale = 1.1
        bong.headRadius = 22.5
        bong.tailSegments = 9
        bong.tailSegmentLength = 7
        bong.tailRadius = 7
        bong.tailTaper = 0.15
        bong.tailPlume = 7.5
        bong.isFluffy = true
        bong.accessory = .none

        var siamese = CatShape()
        siamese.bodyScale = 0.84
        siamese.legScale = 0.8
        siamese.headRadius = 20.5
        siamese.cheek = V3(5, 4, -8)
        siamese.cheekRadius = 12.5
        siamese.earBase = V3(-2, 12, 9)
        siamese.earBaseRadius = 10.5
        siamese.earTip = V3(-4, 22, 34)
        siamese.earTipRadius = 1.6
        siamese.innerEarScale = 1.2
        siamese.tailSegments = 11
        siamese.tailSegmentLength = 6.4
        siamese.tailRadius = 4.2
        siamese.tailTaper = 0.12
        siamese.accessory = .collar

        return [.catcur: CatShape(), .mochi: mochi, .bong: bong, .siamese: siamese]
    }()

    private static let allCoats: [CatKind: [CatCoat]] = [
        .catcur: [
            CatCoat("midnight", fur: 0x2A2256, innerEar: 0x46397F, paw: 0x3B3172, tip: 0xA08CFF, rim: 0xCDC2FF, line: 0xD9D0FF),
            CatCoat("black", fur: 0x1F1E24, innerEar: 0x4A3A46, paw: 0x33323B, tip: 0x6B6878, rim: 0xD6D3E0, line: 0xE8E6F0) {
                $0.leftEye = RGBA(hex: 0xFFC83D)
                $0.rightEye = RGBA(hex: 0xA6E05A)
            },
            CatCoat("ginger", fur: 0xE8822C, innerEar: 0xFFB9A0, paw: 0xFFF1DE, tip: 0xFFF1DE, rim: 0x8A4310, line: 0x4A2408) {
                $0.eyes(0x7BC950)
                $0.collar = RGBA(hex: 0x2E8BC0)
            },
            CatCoat("snow", fur: 0xF8F6F1, innerEar: 0xFFC2CF, paw: 0xFFFFFF, tip: 0xC9C2E8, rim: 0x8A83A6, line: 0x3A3450),
            CatCoat("pink", fur: 0xFF9DBB, innerEar: 0xFFD3DF, paw: 0xFFD3DF, tip: 0xFFFFFF, rim: 0xA33F66, line: 0x571F38) {
                $0.collar = RGBA(hex: 0x7B5BD6)
            },
        ],
        .mochi: [
            CatCoat("cream", fur: 0xF6DCAE, innerEar: 0xF7B3A6, paw: 0xFFF4E0, tip: 0xE0B273, rim: 0x9C7442, line: 0x533A1C) {
                $0.muzzle = RGBA(hex: 0xFFF6E6)
                $0.eyes(0x8A5A2B)
            },
            CatCoat("greyTabby", fur: 0x9C9DAA, innerEar: 0xE2A9B4, paw: 0xEDEDF3, tip: 0x565769, rim: 0x4A4B5C, line: 0x24252F) {
                $0.muzzle = RGBA(hex: 0xEDEDF3)
                $0.stripe = RGBA(hex: 0x565769)
                $0.eyes(0x9BCB4C)
            },
            CatCoat("orangeTabby", fur: 0xF2A64C, innerEar: 0xFFBFA8, paw: 0xFFF0D9, tip: 0xB9631A, rim: 0x8C4B12, line: 0x4A2708) {
                $0.muzzle = RGBA(hex: 0xFFF0D9)
                $0.stripe = RGBA(hex: 0xB9631A)
                $0.eyes(0x6FBF5A)
                $0.collar = RGBA(hex: 0x2E9E8F)
            },
            CatCoat("tuxedo", fur: 0x26262E, innerEar: 0x5A4552, paw: 0xF8F6F1, tip: 0xF8F6F1, rim: 0xD6D3E0, line: 0xE8E6F0) {
                $0.muzzle = RGBA(hex: 0xF8F6F1)
                $0.bib = RGBA(hex: 0xF8F6F1)
                $0.eyes(0xFFC83D)
            },
        ],
        .bong: [
            CatCoat("cloud", fur: 0xFAFAFD, innerEar: 0xFFC6D4, paw: 0xFFFFFF, tip: 0xD7DCF0, rim: 0x8F93AD, line: 0x3A3D55) {
                $0.eyes(0x4FA3FF)
            },
            CatCoat("smoke", fur: 0x7E8294, innerEar: 0xD7A5B6, paw: 0xD9DBE4, tip: 0xD9DBE4, rim: 0xE4E6EF, line: 0x1E2030) {
                $0.bib = RGBA(hex: 0xD9DBE4)
                $0.eyes(0xFFB13D)
            },
            CatCoat("honey", fur: 0xE0A658, innerEar: 0xFFC9AE, paw: 0xFFF0D2, tip: 0xFFF0D2, rim: 0x85561A, line: 0x47300F) {
                $0.bib = RGBA(hex: 0xFFF0D2)
                $0.eyes(0x58B98A)
            },
            CatCoat("charcoal", fur: 0x35343F, innerEar: 0x6A5068, paw: 0x55546A, tip: 0x9A98B5, rim: 0xCFCBE6, line: 0xE6E3F5) {
                $0.bib = RGBA(hex: 0x57556A)
                $0.eyes(0x57E0C2)
            },
            CatCoat("lavender", fur: 0xB9A5EA, innerEar: 0xF3C1DC, paw: 0xEFE8FF, tip: 0xFFFFFF, rim: 0x5F4A99, line: 0x2F2157) {
                $0.bib = RGBA(hex: 0xEFE8FF)
                $0.eyes(0x7A4FD0)
            },
        ],
        .siamese: [
            .pointed("seal", body: 0xEBDCC3, point: 0x4B342C, rim: 0x7C6152),
            .pointed("blue", body: 0xE6E8EC, point: 0x5D6A84, rim: 0x737B8E),
            .pointed("chocolate", body: 0xF4E6CF, point: 0x85533A, rim: 0x8F6C52),
            .pointed("flame", body: 0xFAEEDB, point: 0xD6742F, rim: 0x9A6636),
        ],
    ]
}

/// A cat in one of its coats.
public struct CatLook: Equatable {
    public let kind: CatKind
    public let coat: CatCoat

    /// An unknown or missing coat gives the cat's default one.
    public init(_ kind: CatKind = .catcur, coat id: String? = nil) {
        self.kind = kind
        coat = kind.coats.first { $0.id == id } ?? kind.coats[0]
    }
}
