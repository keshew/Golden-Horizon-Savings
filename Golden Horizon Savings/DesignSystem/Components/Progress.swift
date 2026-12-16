import SwiftUI

struct SavingsRing: View {
    let progress: Decimal
    var tint = Color.champagne
    var size: CGFloat = 120
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let width = size * 0.068
        let ratio = visible || reduced ? CGFloat(min(1, max(0, progress)).scalar) : 0
        ZStack {
            Circle().fill(RadialGradient(colors: [Color.night.opacity(0.7), Color.black.opacity(0.42)],
                                         center: .center, startRadius: 0, endRadius: size * 0.5))
            Circle().strokeBorder(tint.opacity(0.3), lineWidth: 0.7)
            DialTicks().stroke(tint.opacity(0.75), lineWidth: 1).padding(size * 0.03)
            ZStack {
                Circle().stroke(Color.black.opacity(0.35), lineWidth: width + 3)
                Circle().stroke(Color.ivory.opacity(0.16), lineWidth: width)
                if progress > 0 {
                    Circle().trim(from: 0, to: ratio)
                        .stroke(AngularGradient(colors: [tint, .ivory, tint.opacity(0.84), tint], center: .center),
                                style: StrokeStyle(lineWidth: width, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: tint.opacity(0.4), radius: 5)
                    Circle().fill(Color.ivory)
                        .frame(width: width * 0.78, height: width * 0.78)
                        .overlay(Circle().strokeBorder(tint))
                        .shadow(color: tint, radius: 4)
                        .offset(y: -size * 0.392)
                        .rotationEffect(.degrees(Double(ratio) * 360))
                }
            }.padding(size * 0.108)
            Circle().strokeBorder(Color.ivory.opacity(0.14), lineWidth: 0.7).padding(size * 0.17)
            Text(progress.percentage)
                .font(.system(size: size * 0.17, weight: .semibold, design: .rounded))
                .monospacedDigit().foregroundColor(.ivory).fitting().padding(.horizontal, size * 0.19)
        }
        .frame(width: size, height: size)
        .animation(reduced ? nil : .timingCurve(0.18, 0.68, 0.25, 1, duration: 0.85), value: ratio)
        .onAppear { visible = true }
        .accessibilityElement(children: .ignore).accessibilityLabel("Progress").accessibilityValue(progress.percentage)
    }
}

struct DialTicks: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        for i in 0..<60 {
            let angle = Double(i) * .pi / 30
            func point(_ r: CGFloat) -> CGPoint {
                CGPoint(x: rect.midX + CGFloat(cos(angle)) * r, y: rect.midY + CGFloat(sin(angle)) * r)
            }
            path.move(to: point(radius))
            path.addLine(to: point(radius * (i.isMultiple(of: 5) ? 0.91 : 0.965)))
        }
        return path
    }
}

struct ProgressTrack: View {
    let amount: Decimal
    var color = Color.mintTint
    var divisions = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var ready = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width.isFinite ? max(0, proxy.size.width) : 0
            let ratio = ready || reduced ? CGFloat(min(max(amount, 0), 1).scalar) : 0
            Capsule().fill(Color.muted.opacity(0.19))
                .overlay(alignment: .leading) {
                    Capsule().fill(color)
                        .overlay(alignment: .top) {
                            Capsule().fill(Color.white.opacity(0.2)).frame(height: 1).padding(.horizontal, 4)
                        }
                        .frame(width: width * ratio)
                        .animation(reduced ? nil : .easeOut(duration: 0.58), value: ratio)
                }
                .overlay {
                    if divisions {
                        ForEach(1...3, id: \.self) { index in
                            Rectangle().fill(Color.panel.opacity(0.78)).frame(width: 1.5)
                                .position(x: width * CGFloat(index) / 4, y: proxy.size.height / 2)
                        }
                    }
                }
        }.frame(height: divisions ? 9 : 6).onAppear { ready = true }.accessibilityHidden(true)
    }
}
