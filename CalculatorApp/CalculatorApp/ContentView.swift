import SwiftUI

struct ContentView: View {
    @StateObject private var engine = CalculatorEngine()
    @StateObject private var historyManager = HistoryManager()

    @AppStorage("calculator.scientificMode") private var isScientific = false
    @AppStorage("calculator.angleMode") private var angleModeRaw = AngleMode.degrees.rawValue
    @AppStorage("calculator.memory") private var memoryValue: Double = 0

    @State private var showingHistory = false

    var body: some View {
        CalculatorView(
            engine: engine,
            historyManager: historyManager,
            isScientific: $isScientific,
            showingHistory: $showingHistory
        )
        .preferredColorScheme(.dark)
        .onAppear {
            engine.onCalculation = { [weak historyManager] entry in
                historyManager?.add(entry)
            }
            if let mode = AngleMode(rawValue: angleModeRaw) {
                engine.angleMode = mode
            }
            engine.restoreMemory(memoryValue)
            Haptics.prepare()
        }
        .onChange(of: engine.angleMode) { _, newValue in
            angleModeRaw = newValue.rawValue
        }
        .onChange(of: engine.memory) { _, newValue in
            memoryValue = newValue
        }
    }
}

#if DEBUG
#Preview {
    ContentView()
}
#endif
