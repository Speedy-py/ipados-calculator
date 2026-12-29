import SwiftUI

struct CalculatorView: View {
    @ObservedObject var engine: CalculatorEngine
    @ObservedObject var historyManager: HistoryManager
    @Binding var isScientific: Bool
    @Binding var showingHistory: Bool

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    // MARK: - Responsive metrics

    private struct Metrics {
        let contentWidth: CGFloat
        let availableKeypadHeight: CGFloat
        let horizontalPadding: CGFloat
        let topPadding: CGFloat
        let bottomPadding: CGFloat
        let headerButtonSize: CGFloat
        let displayToKeypadGap: CGFloat
        let isRegular: Bool
        let sideBySide: Bool
        let standardDiameter: CGFloat
        let standardSpacing: CGFloat
        let scientificDiameter: CGFloat
        let scientificSpacing: CGFloat
        let groupGap: CGFloat
        let stripDiameter: CGFloat
        let stripSpacing: CGFloat
    }

    private func metrics(for geo: GeometryProxy) -> Metrics {
        let isRegular = horizontalSizeClass == .regular
        let insets = geo.safeAreaInsets
        let width = geo.size.width
        let height = geo.size.height

        let horizontalPadding: CGFloat = isRegular
            ? min(56, max(24, width * 0.06))
            : min(26, max(14, width * 0.06))
        let contentWidth = width - horizontalPadding * 2

        let sideBySide = isScientific && (isRegular || width > height)
        let compactScientificStrip = isScientific && !sideBySide

        let headerButtonSize: CGFloat = isRegular ? 44 : 38
        let topPadding: CGFloat = compactScientificStrip ? 14 : (isRegular ? 20 : 15)
        let bottomPadding: CGFloat = isRegular ? 30 : (compactScientificStrip ? 30 : 38)
        let displayToKeypadGap: CGFloat = isRegular ? 22 : 18
        let displayEstimate: CGFloat = compactScientificStrip ? 96 : (isRegular ? 130 : 112)
        let memoryExtra: CGFloat = engine.hasMemory ? 18 : 0

        let availableKeypadHeight = max(
            260,
            height - insets.top - topPadding - headerButtonSize
                - displayEstimate - memoryExtra - displayToKeypadGap
                - insets.bottom - bottomPadding
        )

        var standardSpacing: CGFloat = max(8, min(14, contentWidth * 0.030))
        let standardRowSpacing = standardSpacing * 1.2
        var standardDiameter = (contentWidth - 3 * standardSpacing) / 4
        standardDiameter = min(standardDiameter, (availableKeypadHeight - 4 * standardRowSpacing) / 5)
        standardDiameter = min(standardDiameter, isRegular ? 92 : 82)

        var groupGap: CGFloat = 0
        var scientificSpacing: CGFloat = 8
        var scientificDiameter: CGFloat = 44
        var stripDiameter: CGFloat = 40
        let stripSpacing: CGFloat = 6

        if sideBySide {
            groupGap = max(16, contentWidth * 0.04)
            let remaining = contentWidth - groupGap
            let standardBudget = remaining * 0.54
            let scientificBudget = remaining * 0.46
            standardSpacing = max(8, min(12, standardBudget * 0.03))
            standardDiameter = min(
                (standardBudget - 3 * standardSpacing) / 4,
                (availableKeypadHeight - 4 * standardSpacing * 1.2) / 5,
                isRegular ? 92 : 78
            )
            scientificSpacing = max(5, min(9, scientificBudget * 0.02))
            let standardKeypadHeight = standardDiameter * 5 + standardSpacing * 1.2 * 4
            scientificDiameter = min(
                (scientificBudget - 5 * scientificSpacing) / 6,
                (standardKeypadHeight - 4 * scientificSpacing * 1.2) / 5,
                isRegular ? 68 : 54
            )
        } else if compactScientificStrip {
            let stripHeightBudget = availableKeypadHeight * 0.23
            stripDiameter = min(42, max(32, (stripHeightBudget - 2 * stripSpacing) / 3))
            let stripHeight = stripDiameter * 3 + stripSpacing * 2.2
            let remainingHeight = availableKeypadHeight - stripHeight - 12
            standardDiameter = min(
                standardDiameter,
                (remainingHeight - 4 * standardRowSpacing) / 5
            )
        }

        return Metrics(
            contentWidth: contentWidth,
            availableKeypadHeight: availableKeypadHeight,
            horizontalPadding: horizontalPadding,
            topPadding: topPadding,
            bottomPadding: bottomPadding,
            headerButtonSize: headerButtonSize,
            displayToKeypadGap: displayToKeypadGap,
            isRegular: isRegular,
            sideBySide: sideBySide,
            standardDiameter: standardDiameter,
            standardSpacing: standardSpacing,
            scientificDiameter: scientificDiameter,
            scientificSpacing: scientificSpacing,
            groupGap: groupGap,
            stripDiameter: stripDiameter,
            stripSpacing: stripSpacing
        )
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { geo in
            let m = metrics(for: geo)
            VStack(spacing: 0) {
                header(buttonSize: m.headerButtonSize, isRegular: m.isRegular)
                    .padding(.horizontal, m.isRegular ? 0 : 8)
                    .padding(.top, geo.safeAreaInsets.top + m.topPadding)

                Spacer(minLength: 0)

                VStack(spacing: m.displayToKeypadGap) {
                    DisplayView(
                        expression: engine.expression,
                        result: engine.display,
                        hasMemory: engine.hasMemory,
                        isRegular: m.isRegular
                    )
                    keypad(m)
                }
                .padding(.bottom, geo.safeAreaInsets.bottom + m.bottomPadding)
            }
            .padding(.horizontal, m.horizontalPadding)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(CalculatorTheme.background.ignoresSafeArea())
    }

    // MARK: - Header

    @ViewBuilder
    private func header(buttonSize: CGFloat, isRegular: Bool) -> some View {
        let historyButton = Button {
            Haptics.impact()
            showingHistory = true
        } label: {
            Image(systemName: "clock")
                .font(.system(size: buttonSize * 0.45, weight: .regular))
                .foregroundColor(.white)
                .frame(width: buttonSize, height: buttonSize)
                .background(Circle().fill(CalculatorTheme.headerButton))
                .contentShape(Circle())
        }
        .buttonStyle(CalculatorPressStyle(scale: 0.94))
        .accessibilityLabel("Calculation History")

        HStack(spacing: 0) {
            if isRegular {
                historyButton
                    .popover(isPresented: $showingHistory, arrowEdge: .top) {
                        HistoryView(historyManager: historyManager, engine: engine, isPopover: true)
                            .frame(width: 380, height: 540)
                    }
            } else {
                historyButton
                    .sheet(isPresented: $showingHistory) {
                        HistoryView(historyManager: historyManager, engine: engine, isPopover: false)
                            .presentationDetents([.medium, .large])
                    }
            }

            Spacer(minLength: 0)

            Button {
                Haptics.impact(.medium)
                withAnimation(.easeInOut(duration: 0.16)) {
                    isScientific.toggle()
                }
            } label: {
                Image(systemName: "calculator")
                    .font(.system(size: buttonSize * 0.45, weight: .regular))
                    .foregroundColor(isScientific ? CalculatorTheme.orange : .white)
                    .frame(width: buttonSize, height: buttonSize)
                    .background(Circle().fill(CalculatorTheme.headerButton))
                    .contentShape(Circle())
            }
            .buttonStyle(CalculatorPressStyle(scale: 0.94))
            .accessibilityLabel(isScientific ? "Standard Calculator" : "Scientific Calculator")
        }
    }

    // MARK: - Keypad

    @ViewBuilder
    private func keypad(_ m: Metrics) -> some View {
        let standard = StandardKeypad(
            engine: engine,
            diameter: m.standardDiameter,
            spacing: m.standardSpacing
        )

        if !isScientific {
            HStack {
                Spacer(minLength: 0)
                standard
                Spacer(minLength: 0)
            }
        } else if m.sideBySide {
            HStack(alignment: .bottom, spacing: m.groupGap) {
                Spacer(minLength: 0)
                ScientificGrid(
                    engine: engine,
                    diameter: m.scientificDiameter,
                    spacing: m.scientificSpacing
                )
                standard
                Spacer(minLength: 0)
            }
        } else {
            VStack(spacing: 12) {
                ScientificStrip(
                    engine: engine,
                    diameter: m.stripDiameter,
                    spacing: m.stripSpacing
                )
                HStack {
                    Spacer(minLength: 0)
                    standard
                    Spacer(minLength: 0)
                }
            }
        }
    }
}
