import XCTest
import StoreKit
import StoreKitTest
@testable import Daybound

final class EntitlementTests: XCTestCase {
    func testFreeUsersGetExactlyOneCounter() {
        XCTAssertTrue(Entitlement.canAddCounter(currentCount: 0, isPro: false))
        XCTAssertFalse(Entitlement.canAddCounter(currentCount: 1, isPro: false))
        XCTAssertTrue(Entitlement.canAddCounter(currentCount: 12, isPro: true))
    }

    func testOnlyTheFirstCounterStaysLiveOnFree() {
        XCTAssertFalse(Entitlement.isCounterLocked(index: 0, isPro: false))
        XCTAssertTrue(Entitlement.isCounterLocked(index: 1, isPro: false))
        XCTAssertFalse(Entitlement.isCounterLocked(index: 3, isPro: true))   // never lock a Pro user's data
    }

    func testSavingsPercentComesFromThePrices() {
        XCTAssertEqual(PlanOption.savingsPercent(yearly: 39.99, monthly: 6.99), 52)
        XCTAssertNil(PlanOption.savingsPercent(yearly: 100, monthly: 6.99))     // yearly dearer: no badge
        XCTAssertNil(PlanOption.savingsPercent(yearly: 10, monthly: 0))
    }
}

/// Runs the real ProStore against Daybound.storekit using StoreKitTest (no App Store account needed).
@MainActor
final class ProStoreTests: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Daybound", withExtension: "storekit"))
        session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        UserDefaults.standard.removeObject(forKey: "isProCached")
        // StoreKitTest doesn't activate in some headless simulators (even a minimal config returns no products).
        // Skip rather than fail there; on a normal Xcode setup these run for real.
        let probe = try await Product.products(for: ["daybound.yearly"])
        try XCTSkipIf(probe.isEmpty, "StoreKit test session isn't active in this simulator.")
    }

    func testLoadsBothPlansWithPricesFromStoreKit() async throws {
        let store = ProStore()
        await store.loadProducts()
        XCTAssertEqual(store.loadState, .ready)
        let yearly = try XCTUnwrap(store.plans.first { $0.kind == .yearly })
        let monthly = try XCTUnwrap(store.plans.first { $0.kind == .monthly })
        XCTAssertEqual(store.plans.first?.kind, .yearly)           // yearly is listed (and pre-selected) first
        XCTAssertEqual(yearly.displayPrice, "$39.99")
        XCTAssertEqual(monthly.displayPrice, "$6.99")
        XCTAssertEqual(yearly.perWeekPrice, "$0.77")
        XCTAssertEqual(yearly.trialDays, 7)
        XCTAssertEqual(monthly.trialDays, 7)
    }

    func testPurchaseTurnsProOnAndEntitlementsSurviveARefresh() async throws {
        let store = ProStore()
        await store.loadProducts()
        XCTAssertFalse(store.isPro)
        let yearly = try XCTUnwrap(store.plans.first { $0.kind == .yearly })
        let result = await store.purchase(yearly)
        XCTAssertEqual(result, .success)
        XCTAssertTrue(store.isPro)

        let relaunched = ProStore()                    // a fresh store reads entitlements from StoreKit
        await relaunched.refreshEntitlements()
        XCTAssertTrue(relaunched.isPro)
    }

    func testRestoreFindsAnExistingPurchase() async throws {
        try await session.buyProduct(identifier: "daybound.monthly")
        let store = ProStore()
        let restored = await store.restore()
        XCTAssertTrue(restored)
    }

    func testNothingToRestoreStaysFree() async {
        let store = ProStore()
        let restored = await store.restore()
        XCTAssertFalse(restored)
        XCTAssertFalse(store.isPro)
    }

    func testExpiredSubscriptionTurnsProOff() async throws {
        try await session.buyProduct(identifier: "daybound.monthly")
        let store = ProStore()
        await store.refreshEntitlements()
        XCTAssertTrue(store.isPro)
        try session.expireSubscription(productIdentifier: "daybound.monthly")
        await store.refreshEntitlements()
        XCTAssertFalse(store.isPro)
    }
}
