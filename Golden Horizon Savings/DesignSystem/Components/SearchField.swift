import SwiftUI

struct SearchField: View {
    let title: String
    @Binding var text: String
    @FocusState private var active: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundColor(.muted).accessibilityHidden(true)
            TextField(title, text: $text).focused($active)
                .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.search)
                .onSubmit { active = false }
            if !text.isEmpty || active {
                Button { text = ""; active = false } label: {
                    Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                }.accessibilityLabel("Clear search")
            }
        }.frame(minHeight: 46).padding(.leading, 14)
            .background(Color.panel, in: RoundedRectangle(cornerRadius: Layout.control))
            .overlay(RoundedRectangle(cornerRadius: Layout.control).strokeBorder(active ? Color.highlight : .border))
    }
}
