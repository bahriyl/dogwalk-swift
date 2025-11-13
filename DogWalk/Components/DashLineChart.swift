// Components/DashLineChart.swift
import SwiftUI

struct DashLineChart: View {
    var values: [Double]   // normalized automatically
    var labels: [String]   // x-axis labels
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxV = max(values.max() ?? 1, 1)
            let minV = min(values.min() ?? 0, 0)
            let span = max(maxV - minV, 1e-6)
            let stepX = w / CGFloat(max(values.count - 1, 1))
            let points: [CGPoint] = values.enumerated().map { i, v in
                let x = CGFloat(i) * stepX
                let y = h - CGFloat((v - minV) / span) * h
                return CGPoint(x: x, y: y)
            }

            ZStack {
                // grid
                ForEach(0..<4, id: \.self) { i in
                    let y = h * CGFloat(i) / 3
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: w, y: y))
                    }
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                }

                // gradient fill under line
                if points.count > 1 {
                    Path { p in
                        p.move(to: points.first!)
                        for pt in points.dropFirst() { p.addLine(to: pt) }
                        p.addLine(to: CGPoint(x: points.last!.x, y: h))
                        p.addLine(to: CGPoint(x: 0, y: h))
                        p.closeSubpath()
                    }
                    .fill(
                        LinearGradient(colors: [Color.dashAccent.opacity(0.25), .clear],
                                       startPoint: .top, endPoint: .bottom)
                    )
                }

                // line
                Path { p in
                    if let first = points.first {
                        p.move(to: first)
                        for pt in points.dropFirst() { p.addLine(to: pt) }
                    }
                }
                .stroke(Color.dashAccent, style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            }
        }
    }
}
