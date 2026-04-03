import SwiftUI

struct ChartPoint: Equatable {
    let time: TimeInterval
    let price: Double
}

struct LiveChartView: View {
    let points: [ChartPoint]
    let riskLevel: RiskLevel

    private let lineWidth: CGFloat = 2.5
    private let dotRadius: CGFloat = 7
    private let gridLineCount = 4
    private let rightMarginFraction: CGFloat = 0.10

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            Canvas { context, size in
                guard points.count >= 2 else { return }

                let (xRange, yRange) = computeRanges()
                let transform = makeTransform(size: size, xRange: xRange, yRange: yRange)
                let mapped = points.map { transform($0) }

                drawGridLines(context: context, size: size)
                drawGradientFill(context: context, size: size, mapped: mapped)
                drawLine(context: context, mapped: mapped)
                drawPulsingDot(context: context, mapped: mapped, date: timeline.date)
            }
        }
    }

    private func computeRanges() -> (x: ClosedRange<Double>, y: ClosedRange<Double>) {
        let times = points.map(\.time)
        let prices = points.map(\.price)
        let minT = times.min() ?? 0
        let maxT = max(times.max() ?? 1, minT + 0.001)
        let minP = prices.min() ?? 0
        let maxP = prices.max() ?? 1
        let padding = max((maxP - minP) * 0.15, maxP * 0.001)
        return (minT...maxT, (minP - padding)...(maxP + padding))
    }

    private func makeTransform(
        size: CGSize,
        xRange: ClosedRange<Double>,
        yRange: ClosedRange<Double>
    ) -> (ChartPoint) -> CGPoint {
        let xSpan = xRange.upperBound - xRange.lowerBound
        let ySpan = yRange.upperBound - yRange.lowerBound
        let insetLeft: CGFloat = 4
        let insetRight = size.width * rightMarginFraction
        let insetY: CGFloat = 8
        let drawW = size.width - insetLeft - insetRight
        let drawH = size.height - insetY * 2
        return { pt in
            let nx = (pt.time - xRange.lowerBound) / xSpan
            let ny = (pt.price - yRange.lowerBound) / ySpan
            return CGPoint(
                x: insetLeft + nx * drawW,
                y: insetY + (1.0 - ny) * drawH
            )
        }
    }

    private func drawGridLines(context: GraphicsContext, size: CGSize) {
        let ctx = context
        for i in 1..<gridLineCount {
            let y = size.height * CGFloat(i) / CGFloat(gridLineCount)
            var path = Path()
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: size.width, y: y))
            ctx.stroke(path, with: .color(.gray.opacity(0.08)), lineWidth: 0.5)
        }
    }

    private func drawGradientFill(context: GraphicsContext, size: CGSize, mapped: [CGPoint]) {
        var path = makeCurvePath(from: mapped)
        if let last = mapped.last {
            path.addLine(to: CGPoint(x: last.x, y: size.height))
        }
        path.addLine(to: CGPoint(x: mapped.first?.x ?? 0, y: size.height))
        path.closeSubpath()

        let gradient = Gradient(colors: [
            lineColor.opacity(0.25),
            lineColor.opacity(0.0)
        ])
        context.fill(
            path,
            with: .linearGradient(gradient, startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height))
        )
    }

    private func drawLine(context: GraphicsContext, mapped: [CGPoint]) {
        let path = makeCurvePath(from: mapped)
        context.stroke(
            path,
            with: .color(lineColor),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawPulsingDot(context: GraphicsContext, mapped: [CGPoint], date: Date) {
        guard let last = mapped.last else { return }
        let phase = sin(date.timeIntervalSinceReferenceDate * 3) * 0.5 + 0.5
        let outerR = dotRadius + 8 * phase
        let outerRect = CGRect(x: last.x - outerR, y: last.y - outerR, width: outerR * 2, height: outerR * 2)
        context.fill(Path(ellipseIn: outerRect), with: .color(lineColor.opacity(0.25 * phase)))
        let midR = dotRadius + 3 * phase
        let midRect = CGRect(x: last.x - midR, y: last.y - midR, width: midR * 2, height: midR * 2)
        context.fill(Path(ellipseIn: midRect), with: .color(lineColor.opacity(0.4)))
        let innerRect = CGRect(x: last.x - dotRadius, y: last.y - dotRadius, width: dotRadius * 2, height: dotRadius * 2)
        context.fill(Path(ellipseIn: innerRect), with: .color(lineColor))
    }

    /// Catmull-Rom spline for a much smoother curve
    private func makeCurvePath(from pts: [CGPoint]) -> Path {
        Path { path in
            guard pts.count >= 2 else { return }
            path.move(to: pts[0])

            if pts.count == 2 {
                path.addLine(to: pts[1])
                return
            }

            for i in 0..<(pts.count - 1) {
                let p0 = pts[max(i - 1, 0)]
                let p1 = pts[i]
                let p2 = pts[min(i + 1, pts.count - 1)]
                let p3 = pts[min(i + 2, pts.count - 1)]

                let tension: CGFloat = 6.0
                let cp1 = CGPoint(
                    x: p1.x + (p2.x - p0.x) / tension,
                    y: p1.y + (p2.y - p0.y) / tension
                )
                let cp2 = CGPoint(
                    x: p2.x - (p3.x - p1.x) / tension,
                    y: p2.y - (p3.y - p1.y) / tension
                )
                path.addCurve(to: p2, control1: cp1, control2: cp2)
            }
        }
    }

    private var lineColor: Color {
        BulkieColors.chartLine
    }
}
