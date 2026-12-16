import SwiftUI

struct CategoryArt: View {
    let category: Category

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 140, y: size.height / 100)
            var path = Path()
            func line(_ points: [(CGFloat, CGFloat)]) {
                guard let first = points.first else { return }
                path.move(to: CGPoint(x: first.0, y: first.1))
                for point in points.dropFirst() { path.addLine(to: CGPoint(x: point.0, y: point.1)) }
            }
            func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
                path.addEllipse(in: CGRect(x: x, y: y, width: w, height: h))
            }
            switch category {
            case .travel:
                oval(30, 10, 80, 80)
                oval(49, 10, 42, 80)
                line([(70, 10), (70, 90)])
                line([(30, 50), (110, 50)])
                for y: CGFloat in [27, 73] {
                    line([(37, y), (103, y)])
                }
                path.move(to: CGPoint(x: 24, y: 58))
                path.addCurve(to: CGPoint(x: 119, y: 32), control1: CGPoint(x: -9, y: 113), control2: CGPoint(x: 136, y: 48))
                line([(111, 35), (119, 31), (124, 40)])
            case .home:
                oval(81, 8, 24, 24)
                line([(8, 87), (132, 87)])
                line([(17, 54), (54, 18), (91, 54), (91, 87), (26, 87), (26, 46)])
                line([(54, 18), (54, 87)])
                line([(67, 87), (67, 58), (121, 37), (121, 87)])
                for x in stride(from: 76, through: 112, by: 9) {
                    let x = CGFloat(x)
                    line([(x, 62 - (x - 76) * 0.38), (x, 87)])
                }
                line([(33, 87), (33, 58), (46, 58), (46, 87)])
            case .emergency:
                for d: CGFloat in [0, 7] {
                    line([(70, 7 + d), (108 - d, 23 + d)])
                    path.addQuadCurve(to: CGPoint(x: 70, y: 94 - d), control: CGPoint(x: 108 - d, y: 73 - d))
                    path.addQuadCurve(to: CGPoint(x: 32 + d, y: 23 + d), control: CGPoint(x: 32 + d, y: 73 - d))
                    path.closeSubpath()
                }
                line([(54, 46), (66, 58), (87, 36)])
            case .education:
                for i in 0..<4 {
                    let d = CGFloat(i) * 5
                    path.move(to: CGPoint(x: 18 - d * 0.45, y: 16 + d))
                    path.addQuadCurve(to: CGPoint(x: 70, y: 34 + d), control: CGPoint(x: 50, y: 14 + d))
                    path.addQuadCurve(to: CGPoint(x: 122 + d * 0.45, y: 16 + d), control: CGPoint(x: 90, y: 14 + d))
                    path.addLine(to: CGPoint(x: 122 + d * 0.45, y: 60 + d))
                    path.addQuadCurve(to: CGPoint(x: 70, y: 78 + d), control: CGPoint(x: 90, y: 58 + d))
                    path.addQuadCurve(to: CGPoint(x: 18 - d * 0.45, y: 60 + d), control: CGPoint(x: 50, y: 58 + d))
                    path.closeSubpath()
                }
                line([(70, 34), (70, 93)])
            case .vehicle:
                for x: CGFloat in [36, 104] {
                    oval(x - 12, 57, 24, 24)
                    oval(x - 6, 63, 12, 12)
                }
                line([(24, 68), (10, 66), (15, 47), (32, 43), (56, 23), (85, 23), (106, 44), (125, 50),
                      (131, 65), (116, 68)])
                line([(48, 69), (92, 69)])
                line([(42, 44), (59, 29), (82, 29), (98, 44), (42, 44)])
                line([(69, 29), (69, 44)])
                line([(52, 58), (88, 52)])
                line([(17, 88), (124, 88)])
            case .technology:
                path.addRoundedRect(in: CGRect(x: 15, y: 14, width: 90, height: 58), cornerSize: CGSize(width: 6, height: 6))
                line([(95, 78), (7, 78), (15, 85), (90, 85)])
                path.addRoundedRect(in: CGRect(x: 96, y: 32, width: 32, height: 58), cornerSize: CGSize(width: 6, height: 6))
                line([(107, 38), (117, 38)])
                line([(105, 84), (119, 84)])
                line([(28, 59), (46, 40), (56, 51), (78, 28)])
                oval(75, 25, 6, 6)
            case .family:
                for x: CGFloat in [50, 90] {
                    oval(x - 13, 13, 26, 26)
                    oval(x - 29, 46, 58, 46)
                }
                oval(61, 43, 18, 18)
                oval(51, 65, 38, 27)
            case .lifestyle:
                for i in 0..<7 {
                    let d = CGFloat(i * 12)
                    path.move(to: CGPoint(x: 24, y: 87))
                    path.addQuadCurve(to: CGPoint(x: 117, y: 9), control: CGPoint(x: 25 + d, y: 7 + d))
                    path.addQuadCurve(to: CGPoint(x: 24, y: 87), control: CGPoint(x: 126 - d, y: 98 - d))
                }
            case .business:
                for i in 0..<5 {
                    let x = CGFloat(i * 22)
                    path.addRect(CGRect(x: 18 + x, y: 69 - x * 0.52, width: 15, height: 18 + x * 0.52))
                }
                line([(14, 53), (43, 37), (59, 39), (101, 9)])
                line([(88, 9), (101, 9), (99, 22)])
            case .other:
                oval(30, 10, 80, 80)
                oval(38, 18, 64, 64)
                line([(70, 4), (79, 41), (116, 50), (79, 59), (70, 96), (61, 59), (24, 50), (61, 41), (70, 4)])
            }
            context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round))
        }.aspectRatio(1.4, contentMode: .fit).accessibilityHidden(true).allowsHitTesting(false)
    }
}
