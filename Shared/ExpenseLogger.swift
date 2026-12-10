import Foundation
import SwiftData

enum ExpenseLogger {
    /// Saves the expense. Returns false if this screenshot was already logged.
    @MainActor
    static func log(_ parsed: ParsedExpense) throws -> Bool {
        let context = ModelContext(SharedStore.container)
        let id = parsed.requestID

        // Is there already an expense saved from this same screenshot?
        var descriptor = FetchDescriptor<Expense>(
            predicate: #Predicate<Expense> { $0.clientRequestID == id }
        )
        descriptor.fetchLimit = 1
        let matches = try context.fetchCount(descriptor)
        if matches > 0 { return false }

        context.insert(Expense(amount: parsed.amount,
                               paymentMethod: parsed.paymentMethod,
                               category: parsed.category,
                               bank: parsed.bank,
                               merchant: parsed.merchant,
                               clientRequestID: id,
                               date: parsed.date))
        try context.save()
        return true
    }
}
