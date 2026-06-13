import Foundation

enum FestumPriceFormatter {
    static func currency(cents: Int) -> String {
        let pesos = Double(cents) / 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "MXN"
        formatter.maximumFractionDigits = cents % 100 == 0 ? 0 : 2
        formatter.locale = Locale(identifier: "es_MX")
        return formatter.string(from: NSNumber(value: pesos)) ?? "$\(pesos) MXN"
    }

    static func startingAt(cents: Int) -> String {
        let pesos = cents / 100
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "es_MX")
        let formatted = formatter.string(from: NSNumber(value: pesos)) ?? "\(pesos)"
        return "Desde $\(formatted) MXN"
    }
}
