import SwiftUI

/// Match Kotlin's UTF-16 string hash so an album keeps the same sleeve on each platform.
struct Sleeve: View {
    let label: String
    let portrait: Bool
    private static let palette: [(Int, Int)] = [
        (0x285b76, 0x90c1bb), (0x693659, 0xef997e), (0x374888, 0xb2b1ed),
        (0x293656, 0x75a7d3), (0xb54f45, 0xf4b890), (0x715665, 0xdfad8b),
        (0x23665e, 0xb7db91), (0x6f4686, 0xdf8db8), (0x795127, 0xf2c962)
    ]

    private func color(_ rgb: Int) -> Color {
        Color(red: Double(rgb >> 16) / 255, green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255)
    }

    var body: some View {
        let seed = label.utf16.reduce(0) { ($0 * 31 + Int($1)) & 0x7fffffff }
        let pair = Self.palette[seed % Self.palette.count]
        let tint = color(pair.0)
        let light = color(pair.1)
        Canvas { context, size in
            let edge = min(size.width, size.height)
            func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: (x - radius) * edge, y: (y - radius) * edge,
                                       width: 2 * radius * edge, height: 2 * radius * edge))
            }
            if portrait {
                context.fill(circle(0.55, 0.32, 0.45), with: .color(.white.opacity(0.16)))
                context.fill(circle(0.5, 0.39, 0.17), with: .color(.white.opacity(0.84)))
                context.fill(circle(0.5, 0.99, 0.38), with: .color(.white.opacity(0.84)))
            } else {
                let x = 0.48 + CGFloat(seed % 17) / 100
                let y = 0.40 + CGFloat(seed % 21) / 100
                context.fill(circle(x, y + 0.02, 0.39), with: .color(tint.opacity(0.24)))
                context.fill(circle(x, y, 0.37), with: .color(Color(red: 0.09, green: 0.13, blue: 0.22).opacity(0.9)))
                let rings = edge > 140 ? 10 : 4
                for index in 0..<rings {
                    let radius = 0.17 + 0.19 * CGFloat(index) / CGFloat(rings)
                    context.stroke(circle(x, y, radius), with: .color(light.opacity(0.32)), lineWidth: max(0.5, edge * 0.0035))
                }
                context.fill(circle(x, y, 0.14), with: .color(light))
                context.fill(circle(x, y, 0.042), with: .color(tint))
                context.fill(circle(x, y, 0.017), with: .color(.white))
            }
        }.background(LinearGradient(colors: [light, tint], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}
