import SwiftUI

struct ChapterArt: View {
    let stage: Int
    let selected: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var risen = false

    var body: some View {
        GeometryReader { proxy in
            let side = max(0, min(proxy.size.width, proxy.size.height))
            ZStack {
                ForEach(0..<5, id: \.self) { index in
                    Circle().stroke(Color.champagne.opacity(0.24 - Double(index) * 0.04), lineWidth: 0.8)
                        .padding(side * CGFloat(index) * 0.047)
                }
                DialTicks().stroke(Color.champagne.opacity(0.4), lineWidth: 0.85)
                    .padding(side * 0.028)
                Circle().fill(RadialGradient(colors: [.champagne.opacity(0.24), .clear],
                                             center: .center, startRadius: 0, endRadius: side / 2))
                switch stage {
                case 0:
                    HorizonMark().padding(side * 0.09).offset(y: risen ? 0 : side * 0.14)
                case 1:
                    HStack(alignment: .bottom, spacing: side * 0.04) {
                        ForEach(1...4, id: \.self) { level in
                            ZStack(alignment: .top) {
                                Capsule().fill(LinearGradient(colors: [.champagne, Color(hex: 0x94753D), .night],
                                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                                Circle().fill(Color.metal).padding(3)
                            }.frame(width: side * 0.112, height: side * (0.13 + (risen ? CGFloat(level) * 0.095 : 0)))
                        }
                    }.offset(y: side * 0.05)
                default:
                    GrowthLine().trim(from: 0, to: risen ? 1 : 0)
                        .stroke(Color.metal, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .padding(side * 0.17)
                    Image(systemName: "sparkle").font(.title).foregroundColor(.champagne)
                        .offset(x: side * 0.33, y: -side * 0.28).opacity(risen ? 1 : 0)
                }
                Contours().frame(height: side * 0.33).offset(y: side * 0.28)
            }.frame(width: side, height: side).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { animate(selected) }
        .onChange(of: selected, perform: animate)
        .accessibilityHidden(true)
    }

    private func animate(_ active: Bool) {
        withAnimation(reduced || !active ? nil : .easeOut(duration: 0.75)) { risen = active || reduced }
    }
}

private struct GrowthLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height * 0.84))
        path.addCurve(to: CGPoint(x: rect.width, y: rect.height * 0.08),
                      control1: CGPoint(x: rect.width * 0.55, y: rect.height * 0.82),
                      control2: CGPoint(x: rect.width * 0.54, y: rect.height * 0.38))
        return path
    }
}
