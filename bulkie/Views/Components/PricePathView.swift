import SwiftUI

/// Draws a smooth price line from normalized (0..1) points.
struct PricePathView: View {
    let points: [CGPoint]
    let riskLevel: RiskLevel

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            if points.count >= 2 {
                Path { path in
                    let scaled = points.map { pt in
                        CGPoint(x: pt.x * size.width, y: pt.y * size.height)
                    }
                    path.move(to: scaled[0])
                    for i in 1..<scaled.count {
                        let prev = scaled[i - 1]
                        let curr = scaled[i]
                        let midX = (prev.x + curr.x) / 2
                        path.addCurve(
                            to: curr,
                            control1: CGPoint(x: midX, y: prev.y),
                            control2: CGPoint(x: midX, y: curr.y)
                        )
                    }
                }
                .stroke(
                    lineColor,
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )

                gradientFill(points: points, size: size)
            }
        }
    }

    private var lineColor: Color {
        BulkieColors.riskColor(for: riskLevel)
    }

    @ViewBuilder
    private func gradientFill(points: [CGPoint], size: CGSize) -> some View {
        Path { path in
            let scaled = points.map { pt in
                CGPoint(x: pt.x * size.width, y: pt.y * size.height)
            }
            path.move(to: CGPoint(x: scaled[0].x, y: size.height))
            path.addLine(to: scaled[0])
            for i in 1..<scaled.count {
                let prev = scaled[i - 1]
                let curr = scaled[i]
                let midX = (prev.x + curr.x) / 2
                path.addCurve(
                    to: curr,
                    control1: CGPoint(x: midX, y: prev.y),
                    control2: CGPoint(x: midX, y: curr.y)
                )
            }
            if let last = scaled.last {
                path.addLine(to: CGPoint(x: last.x, y: size.height))
            }
            path.closeSubpath()
        }
        .fill(
            LinearGradient(
                colors: [lineColor.opacity(0.2), lineColor.opacity(0.0)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

#Preview {
    PricePathView(
        points: stride(from: 0.0, through: 1.0, by: 0.05).map { x in
            CGPoint(x: x, y: 0.5 + 0.3 * sin(x * .pi * 3))
        },
        riskLevel: .safe
    )
    .frame(height: 200)
    .padding()
}
