import SwiftUI

struct HistoryView: View {
    @ObservedObject var historyManager: HistoryManager
    @ObservedObject var engine: CalculatorEngine
    let isPopover: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var confirmingClear = false

    private struct HistorySection: Identifiable {
        let title: String
        var entries: [HistoryEntry]
        var id: String { title }
    }

    private var sections: [HistorySection] {
        let calendar = Calendar.current
        var groups: [HistorySection] = []
        for entry in historyManager.entries {
            let title: String
            if calendar.isDateInToday(entry.date) {
                title = "Today"
            } else if calendar.isDateInYesterday(entry.date) {
                title = "Yesterday"
            } else {
                title = entry.date.formatted(.dateTime.month(.wide).day().year())
            }
            if let index = groups.firstIndex(where: { $0.title == title }) {
                groups[index].entries.append(entry)
            } else {
                groups.append(HistorySection(title: title, entries: [entry]))
            }
        }
        return groups
    }

    var body: some View {
        NavigationStack {
            Group {
                if historyManager.entries.isEmpty {
                    emptyState
                } else {
                    historyList
                }
            }
            .background(CalculatorTheme.background.ignoresSafeArea())
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear") { confirmingClear = true }
                        .disabled(historyManager.entries.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isPopover ? "Done" : "Close") { dismiss() }
                }
            }
            .alert("Clear History", isPresented: $confirmingClear) {
                Button("Cancel", role: .cancel) {}
                Button("Clear", role: .destructive) { historyManager.clear() }
            } message: {
                Text("All saved calculations will be deleted.")
            }
        }
        .preferredColorScheme(.dark)
    }

    private var historyList: some View {
        List {
            ForEach(sections, id: \.title) { section in
                Section {
                    ForEach(section.entries) { entry in
                        Button {
                            Haptics.impact()
                            engine.reuseResult(entry.value)
                            dismiss()
                        } label: {
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(entry.expression)
                                    .font(.system(size: 15, weight: .regular))
                                    .foregroundColor(CalculatorTheme.historyText)
                                    .minimumScaleFactor(0.6)
                                    .lineLimit(1)
                                Text("= \(entry.result)")
                                    .font(.system(size: 24, weight: .light))
                                    .foregroundColor(.white)
                                    .minimumScaleFactor(0.5)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                historyManager.delete(entry)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text(section.title)
                        .font(.footnote)
                        .textCase(.uppercase)
                        .foregroundColor(CalculatorTheme.historyText)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "clock")
                .font(.system(size: 38, weight: .light))
                .foregroundColor(CalculatorTheme.historyText)
                .frame(width: 72, height: 72)
                .background(Circle().fill(CalculatorTheme.headerButton))
            Text("No History")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white)
            Text("Calculations you complete will appear here.")
                .font(.footnote)
                .foregroundColor(CalculatorTheme.historyText)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }
}
