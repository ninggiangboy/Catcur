import XCTest
@testable import CatcurCore

final class CatDesignTests: XCTestCase {
    func testEveryCatHasSeveralCoatsWithDistinctNames() {
        for kind in CatKind.allCases {
            XCTAssertGreaterThanOrEqual(kind.coats.count, 4, "\(kind)")
        }
        let ids = CatKind.allCases.flatMap { $0.coats.map(\.id) }
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testTheDefaultIsTheOriginalCat() {
        XCTAssertEqual(Preferences().look, CatLook(.catcur, coat: "midnight"))
        XCTAssertEqual(CatKind.catcur.shape, CatShape())
    }

    func testEachCatRemembersItsCoat() {
        var p = Preferences()
        p.setCoat("ginger")
        p.cat = .mochi
        XCTAssertEqual(p.look.coat.id, "cream")
        p.setCoat("tuxedo")
        p.cat = .catcur
        XCTAssertEqual(p.look.coat.id, "ginger")
        p.cat = .mochi
        XCTAssertEqual(p.look.coat.id, "tuxedo")
    }

    func testAnUnknownCoatFallsBackToTheDefault() {
        XCTAssertEqual(CatLook(.siamese, coat: "midnight").coat.id, "seal")
    }

    /// Every name the menu shows has a translation.
    func testEveryCatAndCoatIsNamedInBothLanguages() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Resources")
        let keys = CatKind.allCases.map { "cat.\($0.rawValue)" } + CatKind.allCases.flatMap { $0.coats.map { "coat.\($0.id)" } }
        for language in ["en", "vi"] {
            let table = try String(contentsOf: root.appendingPathComponent("\(language).lproj/Localizable.strings"), encoding: .utf8)
            for key in keys + ["Cat", "Color"] {
                XCTAssertTrue(table.contains("\"\(key)\" ="), "\(language) \(key)")
            }
        }
    }
}
