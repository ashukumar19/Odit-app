import AppIntents
import Observation

@MainActor
@Observable
final class AppState {
    static let shared = AppState()
    var showAdd = false
}

struct AddExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Expense"
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppState.shared.showAdd = true
        return .result()
    }
}
