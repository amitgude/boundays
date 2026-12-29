import Foundation
import StoreKit

/// A purchasable plan as the paywall shows it. All text comes from the App Store product, never hardcoded.
struct PlanOption: Identifiable, Equatable {
    enum Kind: String, CaseIterable { case yearly = "boundays.yearly", monthly = "boundays.monthly" }

    var kind: Kind
    var displayPrice: String
    var perWeekPrice: String?
    var trialDays: Int?
    var priceValue: Decimal
    var id: String { kind.rawValue }

    /// "Save 52%": yearly vs twelve months of the monthly plan.
    static func savingsPercent(yearly: Decimal, monthly: Decimal) -> Int? {
        guard monthly > 0 else { return nil }
        let full = monthly * 12
        let saved = (full - yearly) / full * 100
        let rounded = NSDecimalNumber(decimal: saved).doubleValue.rounded()
        return rounded > 0 ? Int(rounded) : nil
    }

    init(kind: Kind, displayPrice: String, perWeekPrice: String?, trialDays: Int?, priceValue: Decimal) {
        self.kind = kind
        self.displayPrice = displayPrice
        self.perWeekPrice = perWeekPrice
        self.trialDays = trialDays
        self.priceValue = priceValue
    }

    init?(product: Product, trialEligible: Bool) {
        guard let kind = Kind(rawValue: product.id) else { return nil }
        self.kind = kind
        displayPrice = product.displayPrice
        priceValue = product.price
        perWeekPrice = kind == .yearly ? product.priceFormatStyle.format(product.price / 52) : nil
        if trialEligible, let offer = product.subscription?.introductoryOffer, offer.paymentMode == .freeTrial {
            let unit = offer.period.unit
            let value = offer.period.value
            trialDays = unit == .day ? value : unit == .week ? value * 7 : unit == .month ? value * 30 : nil
        } else {
            trialDays = nil
        }
    }
}
