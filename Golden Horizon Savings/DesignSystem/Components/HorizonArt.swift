import SwiftUI

struct HorizonMark: View {
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            context.scaleBy(x: scale, y: scale)
            let gold = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [.champagne, .ivory, Color(hex: 0xD09E53)]),
                startPoint: .zero, endPoint: CGPoint(x: 86, y: 80))
            var sun = Path()
            sun.addArc(center: CGPoint(x: 50, y: 52), radius: 28,
                       startAngle: .degrees(178), endAngle: .degrees(343), clockwise: false)
            sun.addCurve(to: CGPoint(x: 22, y: 53), control1: CGPoint(x: 54, y: 38), control2: CGPoint(x: 41, y: 58))
            context.fill(sun, with: gold)
            var rim = Path()
            rim.addArc(center: CGPoint(x: 50, y: 52), radius: 37,
                       startAngle: .degrees(190), endAngle: .degrees(348), clockwise: false)
            context.stroke(rim, with: gold, lineWidth: 2)
            for i in 0..<3 {
                let x = CGFloat(5 + i * 10)
                let y = CGFloat(57 + i * 13)
                var wave = Path()
                wave.move(to: CGPoint(x: x, y: y))
                wave.addCurve(to: CGPoint(x: 100 - x, y: y - 4),
                              control1: CGPoint(x: 48, y: y + 11), control2: CGPoint(x: 55, y: y - 20))
                wave.addCurve(to: CGPoint(x: x, y: y),
                              control1: CGPoint(x: 55, y: y - 3), control2: CGPoint(x: 47, y: y + 26))
                context.fill(wave, with: gold)
            }
        }.aspectRatio(1, contentMode: .fit).accessibilityHidden(true)
    }
}

struct Contours: View {
    var color = Color.champagne
    var bend: CGFloat = 0

    var body: some View {
        Canvas { context, size in
            for index in 0..<35 {
                let fraction = CGFloat(index) / 34
                let y = size.height * (0.12 + fraction * 0.96)
                var path = Path()
                path.move(to: CGPoint(x: -1, y: y))
                path.addCurve(to: CGPoint(x: size.width, y: size.height * (0.47 - fraction * 0.5)),
                              control1: CGPoint(x: size.width * (0.35 + bend), y: y + size.height * 0.38),
                              control2: CGPoint(x: size.width * 0.76, y: y - size.height * 0.84))
                context.stroke(path, with: .color(color.opacity(0.06 + fraction * 0.19)), lineWidth: 0.65)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct HeroSurface: View {
    var hue = Hue.jade
    var bend: CGFloat = 0
    var body: some View {
        ZStack {
            LinearGradient(colors: [hue.deep, Color(hex: 0x103631), Color(hex: 0x092621)],
                           startPoint: .topTrailing, endPoint: .bottomLeading)
            Contours(color: hue.tint, bend: bend)
                .mask(LinearGradient(colors: [.clear, .white], startPoint: .leading, endPoint: .trailing))
            RadialGradient(colors: [Color.champagne.opacity(0.12), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 190)
        }
    }
}

struct GoalBadge: View {
    let goal: SavingsGoal
    var size: CGFloat = 48
    var body: some View {
        ZStack {
            goal.hue.deep
            Contours(color: goal.hue.tint, bend: goal.category.bend)
            Circle().fill(goal.hue.tint.opacity(0.12)).padding(size * 0.12)
            Image(systemName: goal.icon).font(.system(size: size * 0.4, weight: .medium))
                .foregroundColor(goal.hue.tint)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
        .accessibilityHidden(true)
    }
}

extension Category {
    var bend: CGFloat { CGFloat(Self.allCases.firstIndex(of: self) ?? 0) * 0.062 - 0.24 }
}
