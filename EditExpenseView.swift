import SwiftUI
import SwiftData

struct EditExpenseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let expense: Expense
    private let methodOptions: [String]

    @State private var amount: String
    @State private var method: String
    @State private var category: String
    @State private var customCategory: String
    @State private var bank: String
    @State private var merchant: String
    @State private var date: Date
    @State private var showDatePicker = false

    init(expense: Expense) {
        self.expense = expense

        // Keep values that aren't in the dropdown lists (e.g. "Unknown" or a custom type) editable.
        var methods = Options.paymentMethods
        if !methods.contains(expense.paymentMethod) { methods.append(expense.paymentMethod) }
        methodOptions = methods

        let isListed = Options.categories.contains(expense.category)

        _amount = State(initialValue: expense.amount.formatted(.number.grouping(.never).precision(.fractionLength(0...2))))
        _method = State(initialValue: expense.paymentMethod)
        _category = State(initialValue: isListed ? expense.category : "Others")
        _customCategory = State(initialValue: isListed ? "" : expense.category)
        _bank = State(initialValue: expense.bank)
        _merchant = State(initialValue: expense.merchant)
        _date = State(initialValue: expense.date)
    }

    private var value: Double? { Double(amount.replacingOccurrences(of: ",", with: ".")) }

    private var finalCategory: String {
        let custom = customCategory.trimmingCharacters(in: .whitespaces)
        return category == "Others" ? custom : category
    }

    private var isCreditCard: Bool { method.hasPrefix("CreditCard") }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Amount (₹)", text: $amount)
                        .keyboardType(.decimalPad)

                    Picker("Payment Method", selection: $method) {
                        ForEach(methodOptions, id: \.self) { Text($0) }
                    }

                    Picker("Type of Expense", selection: $category) {
                        ForEach(Options.categories, id: \.self) { Text($0) }
                    }
                    if category == "Others" {
                        TextField("Custom type (e.g. Rent)", text: $customCategory)
                    }

                    if !isCreditCard {
                        Picker("Bank", selection: $bank) {
                            Text("None").tag("")
                            ForEach(Options.banks, id: \.self) { Text($0) }
                        }
                    }

                    TextField("Merchant (optional)", text: $merchant)

                    Button { showDatePicker = true } label: {
                        HStack {
                            Text("Date & Time").foregroundStyle(.white)
                            Spacer()
                            Text(date.formatted(date: .abbreviated, time: .shortened))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .scrollContentBackground(.hidden)
            .background(.ultraThinMaterial)
            .navigationTitle("Edit Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(value == nil || finalCategory.isEmpty)
                }
            }
            .sheet(isPresented: $showDatePicker) {
                NavigationStack {
                    ScrollView {
                        DatePicker("", selection: $date, in: ...Date(),
                                   displayedComponents: [.date, .hourAndMinute])
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .tint(.white)
                            .padding()
                    }
                    .navigationTitle("Date & Time")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showDatePicker = false }
                                .fontWeight(.semibold)
                                .tint(.white)
                        }
                    }
                }
                .presentationDetents([.large])
            }
        }
        .presentationDetents([.large])
    }

    private func save() {
        guard let v = value else { return }
        expense.amount = v
        expense.paymentMethod = method
        expense.category = finalCategory
        expense.bank = isCreditCard ? "" : bank
        expense.merchant = merchant.trimmingCharacters(in: .whitespaces)
        expense.date = date
        try? context.save()
        dismiss()
    }
}
