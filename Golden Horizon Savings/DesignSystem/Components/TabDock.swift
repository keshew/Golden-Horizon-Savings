import SwiftUI

enum HomeTab: String, CaseIterable {
    case overview = "Overview", goals = "Goals", insights = "Insights", profile = "Profile"

    var icon: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .goals: return "flag"
        case .insights: return "chart.bar"
        case .profile: return "person"
        }
    }
}

struct TabDock: View {
    @Binding var selection: HomeTab
    @Namespace private var highlight
    @Environment(\.accessibilityReduceMotion) private var reduced

    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        HStack(spacing: 0) {
            ForEach(HomeTab.allCases, id: \.self) { tab in
                let selected = tab == selection
                Button {
                    if !selected {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(reduced ? nil : .spring(response: 0.34, dampingFraction: 0.86)) { selection = tab }
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon + (selected ? ".fill" : ""))
                            .font(.system(size: type.isAccessibilitySize ? 24 : 19, weight: .medium))
                            .scaleEffect(selected && !reduced ? 1.08 : 1)
                        if !type.isAccessibilitySize {
                            Text(tab.rawValue).font(.caption2.weight(.semibold)).fitting()
                        }
                    }
                    .foregroundColor(selected ? .highlight : .muted)
                    .padding(.horizontal, 3).frame(maxWidth: .infinity, minHeight: 55)
                    .background {
                        if selected {
                            ZStack(alignment: .top) {
                                RoundedRectangle(cornerRadius: 19).fill(Color.raised)
                                Capsule().fill(Color.highlight).frame(width: 19, height: 2)
                            }.matchedGeometryEffect(id: "selection", in: highlight)
                        }
                    }.contentShape(Rectangle())
                }.buttonStyle(PressStyle()).accessibilityLabel(tab.rawValue)
                    .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(6).background(Color.panel, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.border))
        .shadow(color: .black.opacity(0.16), radius: 16, y: 8)
        .padding(.horizontal, 14).padding(.bottom, 5)
        .background(LinearGradient(colors: [.clear, .canvas], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }
}
