import Foundation
import CryptoKit

struct ParsedExpense {
    var amount: Double
    var merchant: String
    var date: Date
    var paymentMethod: String
    var bank: String
    var category: String
    var requestID: String
}

enum ReceiptParser {

    /// Returns nil when no amount can be found.
    static func parse(lines: [String]) -> ParsedExpense? {
        guard let amount = findAmount(in: lines) else { return nil }
        let raw = lines.joined(separator: "\n")

        return ParsedExpense(
            amount: amount,
            merchant: findMerchant(in: lines),
            date: findDate(in: lines),
            paymentMethod: firstHit(in: raw, hints: paymentHints) ?? "Unknown",
            bank: firstHit(in: raw, hints: bankHints) ?? "",
            category: firstHit(in: raw, hints: categoryHints) ?? "Misc",
            requestID: SHA256.hash(data: Data(raw.utf8)).map { String(format: "%02x", $0) }.joined()
        )
    }

    // MARK: - Amount

    private static let currencyAmount = #/(?i)(?:₹|\b(?:rs|inr)\b\.?)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)/#
    private static let decimalAmount  = #/([0-9][0-9,]*\.[0-9]{2})/#
    private static let standaloneNumber = #/\W{0,3}([0-9][0-9,]{0,7})\s*/#

    /// Strongest first. The LAST line with a keyword wins, because totals sit at the bottom.
    private static let priorityKeywords = ["grand total", "net amount", "amount payable", "total", "paid", "amount"]

    /// Lines that hold reference numbers, card digits, subtotals and similar. Never an amount.
    private static let ignoredLine =
        #"\b(ref|reference|txn|utr|transaction id|order id|upi id|balance|sub ?total|cashback|rewards?|ending)\b|x{3,}"#

    private static func findAmount(in lines: [String]) -> Double? {
        let usable = lines.indices.filter { !has(lines[$0], ignoredLine) }

        // 1. Lines like "Total ₹250" or "Paid to X" followed by "₹250"
        for keyword in priorityKeywords {
            for i in usable.reversed() where lines[i].lowercased().contains(keyword) {
                if let value = amounts(in: lines[i]).max() { return value }
                if usable.contains(i + 1), let value = amounts(in: lines[i + 1]).max() { return value }
            }
        }
        // 2. Otherwise the biggest ₹-marked amount
        let marked = usable.flatMap { lines[$0].matches(of: currencyAmount).compactMap { toDouble($0.output.1) } }
        if let value = marked.max() { return value }

        // 3. Otherwise the biggest number with decimals
        let decimals = usable.flatMap { lines[$0].matches(of: decimalAmount).compactMap { toDouble($0.output.1) } }
        if let value = decimals.max() { return value }

        // 4. Last resort: a line that is only a number (OCR dropped the ₹). Top-most wins.
        for i in usable {
            if let match = lines[i].wholeMatch(of: standaloneNumber), let value = toDouble(match.output.1) {
                return value
            }
        }
        return nil
    }

    private static func amounts(in line: String) -> [Double] {
        let marked = line.matches(of: currencyAmount).compactMap { toDouble($0.output.1) }
        if !marked.isEmpty { return marked }
        return line.matches(of: decimalAmount).compactMap { toDouble($0.output.1) }
    }

    private static func toDouble(_ text: Substring) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: ""))
    }

    // MARK: - Merchant and date

    private static let merchantPattern = #/(?i)(?:paid to|payment to|sent to)\s*:?\s*(.*)/#

    private static func findMerchant(in lines: [String]) -> String {
        for (i, line) in lines.enumerated() {
            guard let match = line.firstMatch(of: merchantPattern) else { continue }
            let name = String(match.output.1).trimmingCharacters(in: .whitespaces)
            if !name.isEmpty { return name }
            if i + 1 < lines.count { return lines[i + 1 ] }   // name is on the next line
        }
        return ""
    }

    /// First date found that is not in the future. Falls back to now.
    private static func findDate(in lines: [String]) -> Date {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        let now = Date()
        for line in lines {
            let range = NSRange(line.startIndex..., in: line)
            if let date = detector?.firstMatch(in: line, range: range)?.date, date <= now {
                return date
            }
        }
        return now
    }

    // MARK: - Hints (edit these lists freely)

    private static let paymentHints: [(pattern: String, value: String)] = [
        (#"google ?pay|\bg ?pay\b"#, "GooglePay"),
        (#"phone ?pe"#, "PhonePe"),
        (#"paytm"#, "Paytm"),
        (#"\bslice\b"#, "Slice"),
        (#"\bcred\b"#, "Cred UPI"),
        (#"amazon ?pay"#, "Amazon Pay UPI"),
    ]

    private static let bankHints: [(pattern: String, value: String)] = [
        (#"icici"#, "ICICI"),
        (#"\bsbi\b|state bank"#, "SBI"),
        (#"standard chartered|stanc"#, "StanC"),
    ]

    private static let categoryHints: [(pattern: String, value: String)] = [
        (#"\b(zomato|swiggy|restaurant|cafe|pizza|burger|dominos|kfc)\b"#, "Food"),
        (#"\b(blinkit|zepto|instamart|bigbasket|dmart|grocery|supermarket)\b"#, "Grocery"),
        (#"\b(uber|ola|rapido|metro|irctc|redbus|petrol|fuel)\b"#, "Commute"),
    ]

    // MARK: - Helpers

    private static func has(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func firstHit(in text: String, hints: [(pattern: String, value: String)]) -> String? {
        hints.first { has(text, $0.pattern) }?.value
    }
}
