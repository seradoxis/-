import Foundation

/// Fixed-point helpers for demo amounts. No floating point is used for stored values.
public enum DemoAmount {
    /// Largest accepted single amount, in whole units, to keep every sum far from Int64 overflow.
    public static let maxWholeUnits: Int64 = 1_000_000_000

    /// `value * multiplier / divisor` without intermediate overflow for the ranges this store accepts.
    public static func multiplyDivide(_ value: Int64, _ multiplier: Int64, _ divisor: Int64) -> Int64 {
        guard divisor != 0 else {
            return 0
        }
        let product = value.multipliedReportingOverflow(by: multiplier)
        if !product.overflow {
            return product.partialValue / divisor
        }
        // Out of the ranges the store accepts: compute in floating point and clamp, never trap.
        let approximate = Double(value) * Double(multiplier) / Double(divisor)
        if approximate >= Double(Int64.max) {
            return Int64.max
        }
        if approximate <= Double(Int64.min) {
            return Int64.min
        }
        return Int64(approximate)
    }

    /// Parses user input like "12", "12.5", "12,5", "1 000.25" into minor units. Returns nil for invalid,
    /// negative or out-of-range input, or more fraction digits than the currency has.
    public static func parse(_ text: String, currency: DemoCurrency) -> Int64? {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned.replacingOccurrences(of: " ", with: "")
        cleaned = cleaned.replacingOccurrences(of: "\u{00A0}", with: "")
        cleaned = cleaned.replacingOccurrences(of: "\u{202F}", with: "")
        cleaned = cleaned.replacingOccurrences(of: ",", with: ".")
        if cleaned.isEmpty {
            return nil
        }
        let parts = cleaned.split(separator: ".", omittingEmptySubsequences: false)
        if parts.count > 2 {
            return nil
        }
        let integerPart = String(parts[0])
        let fractionPart = parts.count == 2 ? String(parts[1]) : ""
        if integerPart.isEmpty && fractionPart.isEmpty {
            return nil
        }
        let digits = CharacterSet(charactersIn: "0123456789")
        if integerPart.unicodeScalars.contains(where: { !digits.contains($0) }) || fractionPart.unicodeScalars.contains(where: { !digits.contains($0) }) {
            return nil
        }
        if fractionPart.count > currency.fractionDigits {
            return nil
        }
        if integerPart.count > 10 {
            return nil
        }
        let whole = Int64(integerPart.isEmpty ? "0" : integerPart) ?? -1
        if whole < 0 || whole > maxWholeUnits {
            return nil
        }
        var fraction: Int64 = 0
        if !fractionPart.isEmpty {
            let padded = fractionPart + String(repeating: "0", count: currency.fractionDigits - fractionPart.count)
            fraction = Int64(padded) ?? 0
        }
        return whole * currency.unitsPerWhole + fraction
    }

    /// Formats minor units with grouping, trimming trailing fraction zeros (keeping at least `minFractionDigits`).
    public static func format(_ value: Int64, currency: DemoCurrency, minFractionDigits: Int = 0, maxFractionDigits: Int? = nil, groupingSeparator: String = " ", decimalSeparator: String = ".") -> String {
        let negative = value < 0
        let magnitude = value.magnitude
        let unitsPerWhole = UInt64(currency.unitsPerWhole)
        let whole = magnitude / unitsPerWhole
        var fraction = magnitude % unitsPerWhole

        let maxDigits = min(maxFractionDigits ?? currency.fractionDigits, currency.fractionDigits)
        var fractionString = ""
        if currency.fractionDigits > 0 {
            if maxDigits < currency.fractionDigits {
                var divisor: UInt64 = 1
                for _ in 0 ..< (currency.fractionDigits - maxDigits) {
                    divisor *= 10
                }
                fraction = fraction / divisor
            }
            if maxDigits > 0 {
                var raw = String(fraction)
                raw = String(repeating: "0", count: max(0, maxDigits - raw.count)) + raw
                while raw.count > minFractionDigits, raw.hasSuffix("0") {
                    raw.removeLast()
                }
                fractionString = raw
            }
        }

        var wholeString = String(whole)
        if wholeString.count > 3 {
            var groups: [String] = []
            while wholeString.count > 3 {
                groups.insert(String(wholeString.suffix(3)), at: 0)
                wholeString.removeLast(3)
            }
            groups.insert(wholeString, at: 0)
            wholeString = groups.joined(separator: groupingSeparator)
        }

        var result = (negative ? "-" : "") + wholeString
        if !fractionString.isEmpty {
            result += decimalSeparator + fractionString
        }
        return result
    }

    /// "+12.5 TON", "-300 ⭐️"
    public static func signedDisplay(_ value: Int64, currency: DemoCurrency) -> String {
        let sign = value > 0 ? "+" : ""
        return sign + format(value, currency: currency, maxFractionDigits: 4) + " " + currency.ticker
    }

    public static func formatUsdCents(_ cents: Int64) -> String {
        let dollars = cents / 100
        let rest = abs(cents % 100)
        let dollarsString = format(dollars, currency: .stars, groupingSeparator: ",")
        return "$" + dollarsString + "." + (rest < 10 ? "0" : "") + String(rest)
    }
}
