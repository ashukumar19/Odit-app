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
    var merchant: String = ""
    var clientRequestID: String = ""

    init(amount: Double, paymentMethod: String, category: String, bank: String = "",
         merchant: String = "", clientRequestID: String = "", date: Date = .now) {
        self.amount = amount
        self.paymentMethod = paymentMethod
        self.category = category
        self.bank = bank
        self.merchant = merchant
        self.clientRequestID = clientRequestID
        self.date = date
    }

    var isCreditCard: Bool { paymentMethod.hasPrefix("CreditCard") }

    var methodLabel: String {
        (isCreditCard || bank.isEmpty) ? paymentMethod : "\(paymentMethod) · \(bank)"
    }
}
