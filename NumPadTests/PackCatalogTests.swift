import XCTest
@testable import NumPad

final class PackCatalogTests: XCTestCase {
    func test_packs_areTheCuratedSeven() {
        XCTAssertEqual(KeyboardType.packs, [.math, .math2, .finance, .symbols, .programmer, .datetime, .units, .cooking])
    }
    func test_allPackProductIDs_areTheSixPremium() {
        XCTAssertEqual(Set(ProductCatalog.allPackProductIDs),
            ["numpad.pack.finance", "numpad.pack.symbols", "numpad.pack.programmer", "numpad.pack.datetime", "numpad.pack.units", "numpad.pack.cooking"])
    }
    func test_catalog_totalsNineProducts() {
        // 6 packs + pro + earlybird + the onboarding timed-sale Pro SKU (grants identical Pro;
        // dormant until it exists in App Store Connect AND onboarding_pro_sale_enabled flips on).
        XCTAssertEqual(ProductCatalog.allProductIDs.count, 9)
        XCTAssertTrue(ProductCatalog.allProductIDs.contains(ProductCatalog.proSale))
    }
    func test_proProductIDs_coverEveryProGrantingSKU() {
        // Regression: refreshEntitlements once enumerated the Pro SKUs inline and missed the
        // timed-sale one — a sale buyer's Pro flag was cleared on the very next foreground walk.
        // Every Pro-granting SKU must be in this set, and no pack SKU may sneak in.
        XCTAssertEqual(ProductCatalog.proProductIDs,
                       [ProductCatalog.pro, ProductCatalog.proEarlyBird, ProductCatalog.proSale])
        XCTAssertTrue(ProductCatalog.proProductIDs.isDisjoint(with: ProductCatalog.allPackProductIDs))
        // Sanity: every catalog product grants either Pro or exactly one pack.
        for id in ProductCatalog.allProductIDs {
            XCTAssertTrue(ProductCatalog.proProductIDs.contains(id) || ProductCatalog.allPackProductIDs.contains(id))
        }
    }
    func test_droppedPacks_haveNoProductID() {
        // `.units` and `.cooking` were revived/added as real à la carte packs (see UnitsPackTests,
        // CookingPackTests) — the rest stay dropped.
        for p in [KeyboardType.scientific, .business, .international, .programmerPlus] {
            XCTAssertNil(ProductCatalog.packProductID(for: p))
        }
    }
    func test_mergedRows_haveExpectedKeys() {
        XCTAssertEqual(PackKeys.symbols(for: .symbols).first, "%")
        XCTAssertTrue(PackKeys.symbols(for: .symbols).contains("√"))
        XCTAssertTrue(PackKeys.symbols(for: .finance).contains("₹"))
        XCTAssertTrue(PackKeys.symbols(for: .programmer).contains("0b"))
        XCTAssertEqual(KeyboardType.symbols.name, "Symbols & Science")
    }
    func test_newUser_premiumPacksLockedUntilOwned() {
        XCTAssertTrue(Monetization.isPackLocked(.finance, proEntitled: false, ownedPackProductIDs: []))
        XCTAssertFalse(Monetization.isPackLocked(.finance, proEntitled: false,
            ownedPackProductIDs: ["numpad.pack.finance"]))
        XCTAssertFalse(Monetization.isPackLocked(.math, proEntitled: false, ownedPackProductIDs: []))
    }
    func test_grandfatheredOrPro_unlocksEverySeven() {
        for p in KeyboardType.packs {
            XCTAssertFalse(Monetization.isPackLocked(p, proEntitled: true, ownedPackProductIDs: []))
        }
    }
}
