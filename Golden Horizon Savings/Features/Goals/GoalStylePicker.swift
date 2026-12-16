import SwiftUI

struct GoalStylePicker: View {
    @Binding var goal: SavingsGoal
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            FieldGroup(label: "Category") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: type.isAccessibilitySize ? 200 : 131), spacing: 8)], spacing: 8) {
                    ForEach(Category.allCases, id: \.self) { category in
                        let selected = goal.category == category
                        Button {
                            guard !selected else { return }
                            UISelectionFeedbackGenerator().selectionChanged()
                            goal.category = category
                            goal.icon = category.icon
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: selected ? "checkmark.circle.fill" : category.icon)
                                    .frame(width: 20).foregroundColor(selected ? goal.hue.tint : .muted)
                                Text(category.rawValue).multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .font(.footnote.weight(.medium)).foregroundColor(selected ? .ivory : .ink)
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .frame(maxWidth: .infinity, minHeight: 47, alignment: .leading)
                            .background(selected ? goal.hue.deep : .panel, in: RoundedRectangle(cornerRadius: 13))
                        }.buttonStyle(PressStyle()).accessibilityLabel(category.rawValue)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            FieldGroup(label: "Color · " + goal.hue.rawValue.capitalized) {
                HStack(spacing: 0) {
                    ForEach(Hue.allCases, id: \.self) { hue in
                        let selected = goal.hue == hue
                        Button {
                            goal.hue = hue
                            UISelectionFeedbackGenerator().selectionChanged()
                        } label: {
                            Circle().fill(hue.tint).frame(width: 30, height: 30)
                                .overlay(Circle().strokeBorder(hue.deep.opacity(0.35)))
                                .overlay { if selected { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundColor(.night) } }
                                .padding(4).overlay(Circle().strokeBorder(selected ? hue.adaptive : .clear, lineWidth: 2))
                                .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(PressStyle()).accessibilityLabel(hue.rawValue.capitalized)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            FieldGroup(label: "Icon") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: type.isAccessibilitySize ? 60 : 46))], spacing: 8) {
                    ForEach(Category.icons, id: \.self) { icon in
                        let selected = goal.icon == icon
                        Button { goal.icon = icon } label: {
                            Image(systemName: icon).foregroundColor(selected ? goal.hue.tint : .ink)
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(selected ? goal.hue.deep : .panel, in: RoundedRectangle(cornerRadius: 13))
                        }.buttonStyle(PressStyle())
                            .overlay(alignment: .topTrailing) {
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.caption).foregroundColor(.ivory).padding(3)
                                        .accessibilityHidden(true).allowsHitTesting(false)
                                }
                            }
                            .accessibilityLabel(icon.replacingOccurrences(of: ".fill", with: "").replacingOccurrences(of: ".", with: " "))
                            .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
        }
        .animation(reduced ? nil : .easeInOut(duration: 0.18), value: goal.hue)
    }
}
