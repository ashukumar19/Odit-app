import SwiftUI
import SwiftData

struct AddExpenseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var amount = ""
    @State private var method = Options.paymentMethods[0]
    @State private var category = Options.categories[0]
    @State private var bank = Options.banks[0]
    @State private var date = Date()
    @State private var customCategory = ""
    @State private var showDatePicker = false

    private var finalCategory: String {
        let custom = customCategory.trimmingCharacters(in: .whitespaces)
        return category == "Others" ? custom : category
    }
    @FocusState private var focused: Bool

    private var value: Double? { Double(amount.replacingOccurrences(of: ",", with: ".")) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Amount (₹)", text: $amount)
                        .keyboardType(.decimalPad)
                        .focused($focused)
                    Picker("Payment Method", selection: $method) {
                        ForEach(Options.paymentMethods, id: \.self) { Text($0) }
                    }
                    Picker("Type of Expense", selection: $category) {
                        ForEach(Options.categories, id: \.self) { Text($0) }
                    }
                    if category == "Others" {
                        TextField("Custom type (e.g. Rent)", text: $customCategory)
                    }
                    Button { showDatePicker = true } label: {
                        HStack {
                            Text("Date & Time").foregroundStyle(.white)
                            Spacer()
                            Text(date.formatted(date: .abbreviated, time: .shortened))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(.plain)
                    if !method.hasPrefix("CreditCard") {
                        Picker("Bank", selection: $bank) {
                            ForEach(Options.banks, id: \.self) { Text($0) }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(.ultraThinMaterial)
            .navigationTitle("New Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let v = value {
                            context.insert(Expense(amount: v, paymentMethod: method, category: finalCategory, bank: method.hasPrefix("CreditCard") ? "" : bank, date: date))
                            try? context.save()
                            dismiss()
                        }
                    }
                    .disabled(value == nil || finalCategory.isEmpty)
                }
            }
            .onAppear { focused = true }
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
        .presentationDetents([.medium, .large])
    }
}
