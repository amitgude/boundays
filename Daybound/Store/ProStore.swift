import Foundation
import StoreKit
import Observation

/// StoreKit 2 wrapper: loads products, buys, restores and keeps `isPro` in step with the entitlements.
/// Entitlements are re-checked on launch and whenever a transaction update arrives.
@Observable @MainActor
final class ProStore {
    enum LoadState: Equatable { case idle, loading, ready, failed }
    enum PurchaseResult: Equatable { case success, cancelled, pending, failed(String) }

    private(set) var plans: [PlanOption] = []
    private(set) var loadState: LoadState = .idle
    private(set) var isPro: Bool
    private(set) var isBusy = false

    private static let cacheKey = "isProCached"
    private var products: [String: Product] = [:]
    private var updatesTask: Task<Void, Never>?

    init() {
        // The cache only avoids a flash of "free" on launch; StoreKit remains the source of truth.
        isPro = UserDefaults.standard.bool(forKey: Self.cacheKey)
    }

    /// Call once at launch: listen for transactions, then refresh products and entitlements.
    func start() {
        if updatesTask == nil {
            updatesTask = Task { [weak self] in
                for await update in Transaction.updates {
                    guard let self else { return }
                    if case .verified(let transaction) = update { await transaction.finish() }
                    await self.refreshEntitlements()
                }
            }
        }
        Task {
            await refreshEntitlements()
            await loadProducts()
        }
    }

    func loadProducts() async {
        loadState = .loading
        do {
            let fetched = try await Product.products(for: PlanOption.Kind.allCases.map(\.rawValue))
            guard !fetched.isEmpty else { loadState = .failed; return }
            var options: [PlanOption] = []
            for product in fetched {
                products[product.id] = product
                let eligible = await product.subscription?.isEligibleForIntroOffer ?? false
                if let option = PlanOption(product: product, trialEligible: eligible) { options.append(option) }
            }
            plans = options.sorted { $0.kind == .yearly && $1.kind != .yearly }
            loadState = .ready
        } catch {
            loadState = .failed
        }
    }

    func purchase(_ plan: PlanOption) async -> PurchaseResult {
        guard let product = products[plan.id] else { return .failed("That plan isn't available right now.") }
        isBusy = true
        defer { isBusy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    return .failed("The App Store couldn't verify that purchase.")
                }
                await transaction.finish()
                await refreshEntitlements()
                return isPro ? .success : .failed("Purchase finished but Pro isn't active yet. Try Restore.")
            case .userCancelled: return .cancelled
            case .pending: return .pending
            @unknown default: return .failed("Something unexpected happened.")
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// Syncs with the App Store, then re-reads entitlements. Returns whether Pro is active afterwards.
    func restore() async -> Bool {
        isBusy = true
        defer { isBusy = false }
        try? await AppStore.sync()
        await refreshEntitlements()
        return isPro
    }

    func refreshEntitlements() async {
        #if DEBUG
        if debugForcePro { setPro(true); return }
        #endif
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  PlanOption.Kind(rawValue: transaction.productID) != nil,
                  transaction.revocationDate == nil else { continue }
            if let expiry = transaction.expirationDate, expiry < .now { continue }
            active = true
        }
        setPro(active)
    }

    private func setPro(_ value: Bool) {
        isPro = value
        UserDefaults.standard.set(value, forKey: Self.cacheKey)
    }

    #if DEBUG
    /// Debug-only: lets the paywall be checked in the Simulator without Xcode's StoreKit config
    /// (`-mockStore` launch argument). Prices mirror Daybound.storekit.
    func installMockPlans() {
        plans = [
            PlanOption(kind: .yearly, displayPrice: "$39.99", perWeekPrice: "$0.77", trialDays: 7, priceValue: 39.99),
            PlanOption(kind: .monthly, displayPrice: "$6.99", perWeekPrice: nil, trialDays: 7, priceValue: 6.99),
        ]
        loadState = .ready
    }

    private(set) var debugForcePro = false
    func debugSetPro(_ value: Bool) { debugForcePro = value; setPro(value) }
    #endif
}
