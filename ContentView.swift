import SwiftUI
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers

struct CSVFile: Transferable {
    let text: String
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { file in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(file.name)
            try file.text.write(to: url, atomically: true, encoding: .utf8)
            return SentTransferredFile(url)
        }
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Expense.date, order: .reverse) private var all: [Expense]
    @Bindable private var app = AppState.shared

    @State private var month = Date()
    @State private var filter = "All"
    @State private var editing: Expense?

    private let filters = ["All", "UPI", "Credit Card"]

    private var monthExpenses: [Expense] {
        all.filter { Calendar.current.isDate($0.date, equalTo: month, toGranularity: .month) }
    }

    private var shown: [Expense] {
        switch filter {
        case "UPI": return monthExpenses.filter { !$0.isCreditCard }
        case "Credit Card": return monthExpenses.filter { $0.isCreditCard }
        default: return monthExpenses
        }
    }

    private var total: Double { shown.reduce(0) { $0 + $1.amount } }

    private var monthTitle: String {
        month.formatted(.dateTime.month(.wide).year())
    }

    private var csvFile: CSVFile {
        var text = "Date,Time,Amount,Payment Method,Bank,Type of Expense,Category\n"
        for e in monthExpenses.sorted(by: { $0.date < $1.date }) {
            let d = e.date.formatted(.dateTime.day().month().year())
            let t = e.date.formatted(date: .omitted, time: .shortened)
            text += "\(d),\(t),\(e.amount),\(e.paymentMethod),\(e.bank),\(e.category),\(e.isCreditCard ? "Credit Card" : "UPI")\n"
        }
        return CSVFile(text: text, name: "Odit-\(monthTitle).csv")
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [.black, Color(white: 0.11)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                VStack(spacing: 12) {
                    // Month switcher
                    HStack {
                        Button { shift(-1) } label: {
                            Image(systemName: "chevron.left")
                                .font(.title3.weight(.semibold))
                                .frame(width: 44, height: 44)
                        }
                        Spacer()
                        Text(monthTitle).font(.title3.weight(.semibold))
                        Spacer()
                        Button { shift(1) } label: {
                            Image(systemName: "chevron.right")
                                .font(.title3.weight(.semibold))
                                .frame(width: 44, height: 44)
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal)

                    // Filter toggle
                    HStack(spacing: 8) {
                        ForEach(filters, id: \.self) { f in
                            Button { filter = f } label: {
                                Text(f)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 50)
                                    .background(filter == f ? Color.white.opacity(0.25) : Color.white.opacity(0.08),
                                                in: RoundedRectangle(cornerRadius: 14))
                            }
                        }
                    }
                    .padding(.horizontal)

                    // Total
                    VStack(spacing: 4) {
                        Text(filter == "All" ? "Total" : "\(filter) Total")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Text("₹\(total, specifier: "%.2f")")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal)

                    // List
                    List {
                        ForEach(shown) { e in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(e.category).font(.headline)
                                    if !e.merchant.isEmpty { Text(e.merchant).font(.subheadline) }
                                    Text(e.methodLabel).font(.subheadline).foregroundStyle(.secondary)
                                    Text(e.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("₹\(e.amount, specifier: "%.2f")").font(.headline)
                            }
                            .listRowBackground(Rectangle().fill(.ultraThinMaterial))
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { delete(e) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                Button { editing = e } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.gray)
                            }
                        }

                    }
                    .scrollContentBackground(.hidden)
                    .overlay {
                        if shown.isEmpty {
                            Text("No expenses").foregroundStyle(.secondary)
                        }
                    }
                }
                // Bottom buttons, below the list
                .safeAreaInset(edge: .bottom) {
                    HStack {
                        Button { app.showAdd = true } label: {
                            Image(systemName: "plus")
                                .font(.title.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 64, height: 64)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        Spacer()
                        ShareLink(item: csvFile, preview: SharePreview(csvFile.name)) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 64, height: 64)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Odit")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                }
            }
            .sheet(isPresented: $app.showAdd) { AddExpenseView() }
            .sheet(item: $editing) { EditExpenseView(expense: $0) }
        }
    }

    private func shift(_ value: Int) {
        month = Calendar.current.date(byAdding: .month, value: value, to: month) ?? month
    }
    private func delete(_ expense: Expense) {
        context.delete(expense)
        try? context.save()
    }
}
