import Foundation
import SwiftData

enum Options {
    static let paymentMethods = [
        "Slice", "GooglePay", "Amazon Pay UPI", "Paytm", "Cred UPI", "PhonePe",
        "CreditCard - Rupay", "CreditCard - Amazon", "CreditCard - StanC"
    ]
    static let categories = [
        "Grocery", "Food", "Commute", "ProtienGoals", "Daily Essentials", "Misc", "Others"
    ]
    static let banks = ["ICICI", "SBI", "StanC"]
}

@Model
final class Expense {
    var amount: Double
    var paymentMethod: String
    var category: String
    var date: Date
    var bank: String = ""

    init(amount: Double, paymentMethod: String, category: String, bank: String = "", date: Date = .now) {
        self.amount = amount
        self.paymentMethod = paymentMethod
        self.category = category
        self.bank = bank
        self.date = date
    }

    var isCreditCard: Bool { paymentMethod.hasPrefix("CreditCard") }

    // Shows "PhonePe · ICICI" for UPI, just the method for credit cards
    var methodLabel: String {
        (isCreditCard || bank.isEmpty) ? paymentMethod : "\(paymentMethod) · \(bank)"
    }
}
