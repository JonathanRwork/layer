import SwiftUI

// MARK: - Sketched Vector Icon Elements

struct SketchedSun: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let cx = w / 2
            let cy = h / 2
            let r = min(w, h) * 0.24
            
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            // Outer wobbly circle
            context.stroke(SketchyCircle(wobble: 1.0, frequency: 5).path(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(color), style: strokeStyle)
            
            // Rays
            for i in 0..<8 {
                let angle = CGFloat(i) * (.pi / 4)
                let startX = cx + (r + 2) * cos(angle)
                let startY = cy + (r + 2) * sin(angle)
                let endX = cx + (r + 6) * cos(angle)
                let endY = cy + (r + 6) * sin(angle)
                context.stroke(sketchyLine(from: CGPoint(x: startX, y: startY), to: CGPoint(x: endX, y: endY), wobble: 0.5), with: .color(color), style: strokeStyle)
            }
        }
    }
}

struct SketchedCloud: View {
    var color: Color = .cyan
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let cx = w / 2
            let cy = h * 0.55
            let r1 = min(w, h) * 0.22
            let r2 = min(w, h) * 0.32
            
            var cloud = Path()
            cloud.addPath(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - r2, y: cy - r1, width: r1 * 2, height: r1 * 2)))
            cloud.addPath(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - 5, y: cy - r2, width: r2 * 1.8, height: r2 * 1.8)))
            cloud.addPath(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx + r1 - 10, y: cy - r1, width: r1 * 1.6, height: r1 * 1.6)))
            cloud.addPath(SketchyCircle(wobble: 0.6, frequency: 3).path(in: CGRect(x: cx - r2 - 5, y: cy + 4, width: r2 * 2.1, height: r1 * 1.1)))
            
            context.stroke(cloud, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedSnowflake: View {
    var color: Color = .blue
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let cx = w / 2
            let cy = h / 2
            let r = min(w, h) * 0.38
            
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            for i in 0..<3 {
                let angle = CGFloat(i) * (.pi / 3)
                let dx = r * cos(angle)
                let dy = r * sin(angle)
                context.stroke(sketchyLine(from: CGPoint(x: cx - dx, y: cy - dy), to: CGPoint(x: cx + dx, y: cy + dy), wobble: 0.8), with: .color(color), style: strokeStyle)
                
                let branchLen = r * 0.28
                let bAngle1 = angle + .pi / 4
                let bAngle2 = angle - .pi / 4
                
                let tipX1 = cx + (r * 0.6) * cos(angle)
                let tipY1 = cy + (r * 0.6) * sin(angle)
                context.stroke(sketchyLine(from: CGPoint(x: tipX1, y: tipY1), to: CGPoint(x: tipX1 + branchLen * cos(bAngle1), y: tipY1 + branchLen * sin(bAngle1)), wobble: 0.4), with: .color(color), style: strokeStyle)
                context.stroke(sketchyLine(from: CGPoint(x: tipX1, y: tipY1), to: CGPoint(x: tipX1 + branchLen * cos(bAngle2), y: tipY1 + branchLen * sin(bAngle2)), wobble: 0.4), with: .color(color), style: strokeStyle)
                
                let tipX2 = cx - (r * 0.6) * cos(angle)
                let tipY2 = cy - (r * 0.6) * sin(angle)
                context.stroke(sketchyLine(from: CGPoint(x: tipX2, y: tipY2), to: CGPoint(x: tipX2 + branchLen * cos(bAngle1 + .pi), y: tipY2 + branchLen * sin(bAngle1 + .pi)), wobble: 0.4), with: .color(color), style: strokeStyle)
                context.stroke(sketchyLine(from: CGPoint(x: tipX2, y: tipY2), to: CGPoint(x: tipX2 + branchLen * cos(bAngle2 + .pi), y: tipY2 + branchLen * sin(bAngle2 + .pi)), wobble: 0.4), with: .color(color), style: strokeStyle)
            }
        }
    }
}

struct SketchedScarf: View {
    var color: Color = .red
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let loopRect = CGRect(x: w * 0.2, y: h * 0.22, width: w * 0.6, height: h * 0.28)
            let loop = SketchyCircle(wobble: 1.0, frequency: 5).path(in: loopRect)
            context.stroke(loop, with: .color(color), style: strokeStyle)
            
            let tail1 = sketchyLine(from: CGPoint(x: w * 0.35, y: h * 0.45), to: CGPoint(x: w * 0.3, y: h * 0.8), wobble: 1.0)
            let tail2 = sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.45), to: CGPoint(x: w * 0.55, y: h * 0.85), wobble: 1.0)
            context.stroke(tail1, with: .color(color), style: strokeStyle)
            context.stroke(tail2, with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.28, y: h * 0.8), to: CGPoint(x: w * 0.26, y: h * 0.85), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.3, y: h * 0.8), to: CGPoint(x: w * 0.3, y: h * 0.86), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.8), to: CGPoint(x: w * 0.34, y: h * 0.85), wobble: 0.3), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedUmbrella: View {
    var color: Color = .purple
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            var canopy = Path()
            canopy.move(to: CGPoint(x: w * 0.15, y: h * 0.55))
            canopy.addPath(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.55), to: CGPoint(x: w * 0.85, y: h * 0.55), wobble: 1.0))
            
            let steps = 12
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let angle = .pi + t * .pi
                let px = w * 0.5 + (w * 0.35) * cos(angle)
                let py = h * 0.55 + (h * 0.35) * sin(angle)
                if i == 0 {
                    canopy.move(to: CGPoint(x: px, y: py))
                } else {
                    canopy.addLine(to: CGPoint(x: px, y: py))
                }
            }
            context.stroke(canopy, with: .color(color), style: strokeStyle)
            
            let shaft = sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.2), to: CGPoint(x: w * 0.5, y: h * 0.78), wobble: 0.8)
            context.stroke(shaft, with: .color(color), style: strokeStyle)
            
            let hook = SketchyCircle(wobble: 0.5, frequency: 3, overlap: 0.4).path(in: CGRect(x: w * 0.42, y: h * 0.74, width: w * 0.08, height: h * 0.12))
            context.stroke(hook, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedHangerIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let left = w * 0.15
            let right = w * 0.85
            let bottom = h * 0.72
            let topY = h * 0.46
            
            context.stroke(sketchyLine(from: CGPoint(x: left, y: bottom), to: CGPoint(x: right, y: bottom), wobble: 0.8), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: left, y: bottom), to: CGPoint(x: w * 0.5, y: topY), wobble: 0.8), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: right, y: bottom), to: CGPoint(x: w * 0.5, y: topY), wobble: 0.8), with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: topY), to: CGPoint(x: w * 0.5, y: h * 0.28), wobble: 0.5), with: .color(color), style: strokeStyle)
            let hook = SketchyCircle(wobble: 0.5, frequency: 4, overlap: 0.4).path(in: CGRect(x: w * 0.44, y: h * 0.14, width: w * 0.12, height: h * 0.16))
            context.stroke(hook, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedTShirtIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            var p = Path()
            p.move(to: CGPoint(x: w * 0.35, y: h * 0.15))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.35, y: h * 0.15), to: CGPoint(x: w * 0.65, y: h * 0.15), wobble: 0.8))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.65, y: h * 0.15), to: CGPoint(x: w * 0.85, y: h * 0.26), wobble: 0.8))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.85, y: h * 0.26), to: CGPoint(x: w * 0.78, y: h * 0.41), wobble: 0.8))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.78, y: h * 0.41), to: CGPoint(x: w * 0.72, y: h * 0.39), wobble: 0.4))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.72, y: h * 0.39), to: CGPoint(x: w * 0.72, y: h * 0.85), wobble: 1.0))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.72, y: h * 0.85), to: CGPoint(x: w * 0.28, y: h * 0.85), wobble: 1.0))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.28, y: h * 0.85), to: CGPoint(x: w * 0.28, y: h * 0.39), wobble: 1.0))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.28, y: h * 0.39), to: CGPoint(x: w * 0.22, y: h * 0.41), wobble: 0.4))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.41), to: CGPoint(x: w * 0.15, y: h * 0.26), wobble: 0.8))
            p.addPath(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.26), to: CGPoint(x: w * 0.35, y: h * 0.15), wobble: 0.8))
            
            context.stroke(p, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedLeafIcon: View {
    var color: Color = .green
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let start = CGPoint(x: w * 0.2, y: h * 0.8)
            let end = CGPoint(x: w * 0.8, y: h * 0.2)
            
            context.stroke(sketchyLine(from: start, to: end, wobble: 0.5), with: .color(color), style: strokeStyle)
            
            var leafShape = Path()
            leafShape.move(to: start)
            let control1 = CGPoint(x: w * 0.3, y: h * 0.3)
            leafShape.addPath(sketchyLine(from: start, to: control1, wobble: 1.0))
            leafShape.addPath(sketchyLine(from: control1, to: end, wobble: 1.0))
            
            let control2 = CGPoint(x: w * 0.7, y: h * 0.7)
            leafShape.addPath(sketchyLine(from: start, to: control2, wobble: 1.0))
            leafShape.addPath(sketchyLine(from: control2, to: end, wobble: 1.0))
            
            context.stroke(leafShape, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedClockIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let r = min(w, h) * 0.38
            let cx = w / 2
            let cy = h / 2
            
            context.stroke(SketchyCircle(wobble: 1.0, frequency: 5).path(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: cx, y: cy), to: CGPoint(x: cx, y: cy - r * 0.58), wobble: 0.5), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: cx, y: cy), to: CGPoint(x: cx + r * 0.42, y: cy), wobble: 0.5), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedCalendarIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let rect = CGRect(x: w * 0.15, y: h * 0.22, width: w * 0.7, height: h * 0.63)
            context.stroke(SketchyRectangle(wobble: 1.0, overshoot: 3).path(in: rect), with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.3, y: h * 0.12), to: CGPoint(x: w * 0.3, y: h * 0.3), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.7, y: h * 0.12), to: CGPoint(x: w * 0.7, y: h * 0.3), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.42), to: CGPoint(x: w * 0.85, y: h * 0.42), wobble: 0.8), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedCpuIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let rect = CGRect(x: w * 0.26, y: h * 0.26, width: w * 0.48, height: h * 0.48)
            context.stroke(SketchyRectangle(wobble: 0.8, overshoot: 2).path(in: rect), with: .color(color), style: strokeStyle)
            
            let pins = [0.36, 0.5, 0.64]
            for p in pins {
                context.stroke(sketchyLine(from: CGPoint(x: w * p, y: h * 0.26), to: CGPoint(x: w * p, y: h * 0.14), wobble: 0.3), with: .color(color), style: strokeStyle)
                context.stroke(sketchyLine(from: CGPoint(x: w * p, y: h * 0.74), to: CGPoint(x: w * p, y: h * 0.86), wobble: 0.3), with: .color(color), style: strokeStyle)
                context.stroke(sketchyLine(from: CGPoint(x: w * 0.26, y: h * p), to: CGPoint(x: w * 0.14, y: h * p), wobble: 0.3), with: .color(color), style: strokeStyle)
                context.stroke(sketchyLine(from: CGPoint(x: w * 0.74, y: h * p), to: CGPoint(x: w * 0.86, y: h * p), wobble: 0.3), with: .color(color), style: strokeStyle)
            }
        }
    }
}

struct SketchedChartIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.82), to: CGPoint(x: w * 0.85, y: h * 0.82), wobble: 0.8), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.18, y: h * 0.18), to: CGPoint(x: w * 0.18, y: h * 0.82), wobble: 0.8), with: .color(color), style: strokeStyle)
            
            let bar1 = CGRect(x: w * 0.26, y: h * 0.52, width: w * 0.12, height: h * 0.3)
            let bar2 = CGRect(x: w * 0.44, y: h * 0.32, width: w * 0.12, height: h * 0.5)
            let bar3 = CGRect(x: w * 0.62, y: h * 0.42, width: w * 0.12, height: h * 0.4)
            
            context.stroke(SketchyRectangle(wobble: 0.8, overshoot: 1).path(in: bar1), with: .color(color), style: strokeStyle)
            context.stroke(SketchyRectangle(wobble: 0.8, overshoot: 1).path(in: bar2), with: .color(color), style: strokeStyle)
            context.stroke(SketchyRectangle(wobble: 0.8, overshoot: 1).path(in: bar3), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedCheckmarkIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.8, lineCap: .round)
            
            let start = CGPoint(x: w * 0.22, y: h * 0.52)
            let mid = CGPoint(x: w * 0.45, y: h * 0.76)
            let end = CGPoint(x: w * 0.82, y: h * 0.26)
            
            context.stroke(sketchyLine(from: start, to: mid, wobble: 0.5), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: mid, to: end, wobble: 0.5), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedPencilIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let p1 = CGPoint(x: w * 0.22, y: h * 0.78)
            let p2 = CGPoint(x: w * 0.72, y: h * 0.28)
            context.stroke(sketchyLine(from: p1, to: p2, wobble: 0.6), with: .color(color), style: strokeStyle)
            
            let offset1 = CGPoint(x: w * 0.16, y: h * 0.72)
            let offset2 = CGPoint(x: w * 0.66, y: h * 0.22)
            context.stroke(sketchyLine(from: offset1, to: offset2, wobble: 0.6), with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: p1, to: offset1, wobble: 0.2), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: p2, to: offset2, wobble: 0.2), with: .color(color), style: strokeStyle)
            
            let tip = CGPoint(x: w * 0.85, y: h * 0.15)
            context.stroke(sketchyLine(from: p2, to: tip, wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: offset2, to: tip, wobble: 0.3), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedTrashIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.25), to: CGPoint(x: w * 0.85, y: h * 0.25), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.35, y: h * 0.18), to: CGPoint(x: w * 0.65, y: h * 0.18), wobble: 0.4), with: .color(color), style: strokeStyle)
            
            let bLeft = CGPoint(x: w * 0.25, y: h * 0.82)
            let bRight = CGPoint(x: w * 0.75, y: h * 0.82)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.25), to: bLeft, wobble: 0.8), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.78, y: h * 0.25), to: bRight, wobble: 0.8), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: bLeft, to: bRight, wobble: 0.8), with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.38, y: h * 0.28), to: CGPoint(x: w * 0.4, y: h * 0.8), wobble: 0.5), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.28), to: CGPoint(x: w * 0.5, y: h * 0.8), wobble: 0.5), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.62, y: h * 0.28), to: CGPoint(x: w * 0.6, y: h * 0.8), wobble: 0.5), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedFogIcon: View {
    var color: Color = .gray
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let cx = w / 2
            let cy = h * 0.45
            let r = min(w, h) * 0.2
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - r * 1.5, y: cy - r, width: r * 2, height: r * 2)), with: .color(color), style: strokeStyle)
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - 2, y: cy - r * 1.3, width: r * 2.2, height: r * 2.2)), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.2, y: h * 0.72), to: CGPoint(x: w * 0.8, y: h * 0.72), wobble: 0.8), with: .color(color.opacity(0.8)), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.28, y: h * 0.82), to: CGPoint(x: w * 0.72, y: h * 0.82), wobble: 0.6), with: .color(color.opacity(0.8)), style: strokeStyle)
        }
    }
}

struct SketchedRainIcon: View {
    var color: Color = .blue
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let cx = w / 2
            let cy = h * 0.42
            let r = min(w, h) * 0.2
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - r * 1.5, y: cy - r, width: r * 2, height: r * 2)), with: .color(.cyan), style: strokeStyle)
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - 2, y: cy - r * 1.3, width: r * 2.2, height: r * 2.2)), with: .color(.cyan), style: strokeStyle)
            let rainY1 = h * 0.68
            let rainY2 = h * 0.88
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.35, y: rainY1), to: CGPoint(x: w * 0.3, y: rainY2), wobble: 0.5), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: rainY1 - 2), to: CGPoint(x: w * 0.45, y: rainY2 + 2), wobble: 0.5), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.65, y: rainY1), to: CGPoint(x: w * 0.6, y: rainY2), wobble: 0.5), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedSnowIcon: View {
    var color: Color = .blue
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let cx = w / 2
            let cy = h * 0.42
            let r = min(w, h) * 0.2
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - r * 1.5, y: cy - r, width: r * 2, height: r * 2)), with: .color(.cyan), style: strokeStyle)
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - 2, y: cy - r * 1.3, width: r * 2.2, height: r * 2.2)), with: .color(.cyan), style: strokeStyle)
            let snowPoints = [CGPoint(x: w * 0.35, y: h * 0.72), CGPoint(x: w * 0.52, y: h * 0.8), CGPoint(x: w * 0.68, y: h * 0.72)]
            for pt in snowPoints {
                let size: CGFloat = 4
                context.stroke(sketchyLine(from: CGPoint(x: pt.x - size, y: pt.y), to: CGPoint(x: pt.x + size, y: pt.y), wobble: 0.2), with: .color(color), style: strokeStyle)
                context.stroke(sketchyLine(from: CGPoint(x: pt.x, y: pt.y - size), to: CGPoint(x: pt.x, y: pt.y + size), wobble: 0.2), with: .color(color), style: strokeStyle)
            }
        }
    }
}

struct SketchedBoltIcon: View {
    var color: Color = .yellow
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let cx = w / 2
            let cy = h * 0.38
            let r = min(w, h) * 0.18
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - r * 1.5, y: cy - r, width: r * 2, height: r * 2)), with: .color(.cyan), style: strokeStyle)
            context.stroke(SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: cx - 2, y: cy - r * 1.3, width: r * 2.2, height: r * 2.2)), with: .color(.cyan), style: strokeStyle)
            var bolt = Path()
            bolt.move(to: CGPoint(x: w * 0.55, y: h * 0.52))
            bolt.addLine(to: CGPoint(x: w * 0.42, y: h * 0.7))
            bolt.addLine(to: CGPoint(x: w * 0.52, y: h * 0.7))
            bolt.addLine(to: CGPoint(x: w * 0.38, y: h * 0.92))
            context.stroke(bolt, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedWindIcon: View {
    var color: Color = .cyan
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.32), to: CGPoint(x: w * 0.78, y: h * 0.32), wobble: 1.2), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.78, y: h * 0.32), to: CGPoint(x: w * 0.74, y: h * 0.42), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.24, y: h * 0.52), to: CGPoint(x: w * 0.85, y: h * 0.52), wobble: 1.2), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.85, y: h * 0.52), to: CGPoint(x: w * 0.81, y: h * 0.62), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.18, y: h * 0.72), to: CGPoint(x: w * 0.68, y: h * 0.72), wobble: 1.0), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedDropIcon: View {
    var color: Color = .blue
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var drop = Path()
            drop.move(to: CGPoint(x: w * 0.5, y: h * 0.15))
            drop.addCurve(to: CGPoint(x: w * 0.22, y: h * 0.68), control1: CGPoint(x: w * 0.32, y: h * 0.42), control2: CGPoint(x: w * 0.22, y: h * 0.55))
            drop.addCurve(to: CGPoint(x: w * 0.78, y: h * 0.68), control1: CGPoint(x: w * 0.22, y: h * 0.88), control2: CGPoint(x: w * 0.78, y: h * 0.88))
            drop.addCurve(to: CGPoint(x: w * 0.5, y: h * 0.15), control1: CGPoint(x: w * 0.78, y: h * 0.55), control2: CGPoint(x: w * 0.68, y: h * 0.42))
            context.stroke(drop, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedSunriseIcon: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.12, y: h * 0.75), to: CGPoint(x: w * 0.88, y: h * 0.75), wobble: 0.8), with: .color(.blue), style: strokeStyle)
            let r = w * 0.22
            let cx = w * 0.5
            let cy = h * 0.75
            var path = Path()
            let steps = 20
            for i in 0...steps {
                let angle = .pi + (CGFloat(i) / CGFloat(steps)) * .pi
                let px = cx + r * cos(angle)
                let py = cy + r * sin(angle)
                if i == 0 {
                    path.move(to: CGPoint(x: px, y: py))
                } else {
                    path.addLine(to: CGPoint(x: px, y: py))
                }
            }
            context.stroke(path, with: .color(color), style: strokeStyle)
            let rays = 5
            for i in 0..<rays {
                let angle = .pi + CGFloat(i + 1) * (.pi / CGFloat(rays + 1))
                let sx = cx + (r + 2) * cos(angle)
                let sy = cy + (r + 2) * sin(angle)
                let ex = cx + (r + 8) * cos(angle)
                let ey = cy + (r + 8) * sin(angle)
                context.stroke(sketchyLine(from: CGPoint(x: sx, y: sy), to: CGPoint(x: ex, y: ey), wobble: 0.3), with: .color(color), style: strokeStyle)
            }
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.42), to: CGPoint(x: w * 0.5, y: h * 0.22), wobble: 0.3), with: .color(.green), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.42, y: h * 0.32), to: CGPoint(x: w * 0.5, y: h * 0.22), wobble: 0.2), with: .color(.green), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.58, y: h * 0.32), to: CGPoint(x: w * 0.5, y: h * 0.22), wobble: 0.2), with: .color(.green), style: strokeStyle)
        }
    }
}

struct SketchedSunsetIcon: View {
    var color: Color = .red
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.12, y: h * 0.75), to: CGPoint(x: w * 0.88, y: h * 0.75), wobble: 0.8), with: .color(.blue), style: strokeStyle)
            let r = w * 0.22
            let cx = w * 0.5
            let cy = h * 0.75
            var path = Path()
            let steps = 20
            for i in 0...steps {
                let angle = .pi + (CGFloat(i) / CGFloat(steps)) * .pi
                let px = cx + r * cos(angle)
                let py = cy + r * sin(angle)
                if i == 0 {
                    path.move(to: CGPoint(x: px, y: py))
                } else {
                    path.addLine(to: CGPoint(x: px, y: py))
                }
            }
            context.stroke(path, with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.22), to: CGPoint(x: w * 0.5, y: h * 0.42), wobble: 0.3), with: .color(.orange), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.42, y: h * 0.32), to: CGPoint(x: w * 0.5, y: h * 0.42), wobble: 0.2), with: .color(.orange), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.58, y: h * 0.32), to: CGPoint(x: w * 0.5, y: h * 0.42), wobble: 0.2), with: .color(.orange), style: strokeStyle)
        }
    }
}

struct SketchedMoonIcon: View {
    var color: Color = .yellow
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var moon = Path()
            let cx = w * 0.46
            let cy = h * 0.5
            let r = min(w, h) * 0.35
            moon.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .radians(-.pi * 0.6), endAngle: .radians(.pi * 0.6), clockwise: false)
            moon.addArc(center: CGPoint(x: cx + r * 0.48, y: cy), radius: r * 0.88, startAngle: .radians(.pi * 0.6), endAngle: .radians(-.pi * 0.6), clockwise: true)
            context.stroke(moon, with: .color(color), style: strokeStyle)
            let starCenter = CGPoint(x: w * 0.76, y: h * 0.32)
            context.stroke(sketchyLine(from: CGPoint(x: starCenter.x - 3, y: starCenter.y), to: CGPoint(x: starCenter.x + 3, y: starCenter.y), wobble: 0.2), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: starCenter.x, y: starCenter.y - 3), to: CGPoint(x: starCenter.x, y: starCenter.y + 3), wobble: 0.2), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedEyeIcon: View {
    var color: Color = .purple
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let start = CGPoint(x: w * 0.15, y: h * 0.5)
            let end = CGPoint(x: w * 0.85, y: h * 0.5)
            let controlTop = CGPoint(x: w * 0.5, y: h * 0.18)
            let controlBottom = CGPoint(x: w * 0.5, y: h * 0.82)
            var topLid = Path()
            topLid.move(to: start)
            topLid.addQuadCurve(to: end, control: controlTop)
            context.stroke(topLid, with: .color(color), style: strokeStyle)
            var bottomLid = Path()
            bottomLid.move(to: start)
            bottomLid.addQuadCurve(to: end, control: controlBottom)
            context.stroke(bottomLid, with: .color(color), style: strokeStyle)
            let pupil = SketchyCircle(wobble: 0.5, frequency: 3).path(in: CGRect(x: w * 0.38, y: h * 0.38, width: w * 0.24, height: h * 0.24))
            context.stroke(pupil, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedGaugeIcon: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let cx = w / 2
            let cy = h * 0.65
            let r = min(w, h) * 0.35
            var arc = Path()
            let steps = 20
            for i in 0...steps {
                let angle = .pi + (CGFloat(i) / CGFloat(steps)) * .pi
                let px = cx + r * cos(angle)
                let py = cy + r * sin(angle)
                if i == 0 {
                    arc.move(to: CGPoint(x: px, y: py))
                } else {
                    arc.addLine(to: CGPoint(x: px, y: py))
                }
            }
            context.stroke(arc, with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: cx - r, y: cy), to: CGPoint(x: cx + r, y: cy), wobble: 0.5), with: .color(color), style: strokeStyle)
            let needleAngle = -.pi * 0.35
            let nx = cx + r * 0.8 * cos(needleAngle)
            let ny = cy + r * 0.8 * sin(needleAngle)
            context.stroke(sketchyLine(from: CGPoint(x: cx, y: cy), to: CGPoint(x: nx, y: ny), wobble: 0.3), with: .color(.red), style: strokeStyle)
        }
    }
}

struct SketchedSearchIcon: View {
    var color: Color = .teal
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.8, lineCap: .round)
            let r = min(w, h) * 0.26
            let cx = w * 0.42
            let cy = h * 0.42
            let circlePath = SketchyCircle(wobble: 0.8, frequency: 5).path(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            context.stroke(circlePath, with: .color(color), style: strokeStyle)
            let start = CGPoint(x: cx + r * 0.7, y: cy + r * 0.7)
            let end = CGPoint(x: w * 0.84, y: h * 0.84)
            context.stroke(sketchyLine(from: start, to: end, wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedSlidersIcon: View {
    var color: Color = .mint
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.35), to: CGPoint(x: w * 0.85, y: h * 0.35), wobble: 0.6), with: .color(color.opacity(0.6)), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.65), to: CGPoint(x: w * 0.85, y: h * 0.65), wobble: 0.6), with: .color(color.opacity(0.6)), style: strokeStyle)
            let knob1 = SketchyRectangle(wobble: 0.4, overshoot: 1.0).path(in: CGRect(x: w * 0.35, y: h * 0.23, width: w * 0.14, height: h * 0.24))
            context.stroke(knob1, with: .color(color), style: strokeStyle)
            let knob2 = SketchyRectangle(wobble: 0.4, overshoot: 1.0).path(in: CGRect(x: w * 0.58, y: h * 0.53, width: w * 0.14, height: h * 0.24))
            context.stroke(knob2, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedArrowResetIcon: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.8, lineCap: .round)
            let cx = w / 2
            let cy = h / 2
            let r = min(w, h) * 0.35
            var arc = Path()
            let steps = 30
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let angle = -.pi * 0.4 + t * .pi * 1.65
                let px = cx + r * cos(angle)
                let py = cy + r * sin(angle)
                if i == 0 {
                    arc.move(to: CGPoint(x: px, y: py))
                } else {
                    arc.addLine(to: CGPoint(x: px, y: py))
                }
            }
            context.stroke(arc, with: .color(color), style: strokeStyle)
            let ax = cx + r * cos(-.pi * 0.4)
            let ay = cy + r * sin(-.pi * 0.4)
            context.stroke(sketchyLine(from: CGPoint(x: ax, y: ay), to: CGPoint(x: ax - 5, y: ay + 5), wobble: 0.2), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: ax, y: ay), to: CGPoint(x: ax + 4, y: ay + 5), wobble: 0.2), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedPlusIcon: View {
    var color: Color = .green
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 2.0, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.5), to: CGPoint(x: w * 0.85, y: h * 0.5), wobble: 0.6), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.15), to: CGPoint(x: w * 0.5, y: h * 0.85), wobble: 0.6), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedMinusIcon: View {
    var color: Color = .red
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 2.0, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.5), to: CGPoint(x: w * 0.85, y: h * 0.5), wobble: 0.6), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedXmarkIcon: View {
    var color: Color = .red
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 2.0, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.2, y: h * 0.2), to: CGPoint(x: w * 0.8, y: h * 0.8), wobble: 0.6), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.8, y: h * 0.2), to: CGPoint(x: w * 0.2, y: h * 0.8), wobble: 0.6), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedMenuIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.8, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.3), to: CGPoint(x: w * 0.85, y: h * 0.3), wobble: 0.6), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.5), to: CGPoint(x: w * 0.85, y: h * 0.5), wobble: 0.6), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.7), to: CGPoint(x: w * 0.85, y: h * 0.7), wobble: 0.6), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedPersonIcon: View {
    var color: Color = .pink
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let head = SketchyCircle(wobble: 0.8, frequency: 4).path(in: CGRect(x: w * 0.35, y: h * 0.12, width: w * 0.3, height: h * 0.3))
            context.stroke(head, with: .color(color), style: strokeStyle)
            var bodyPath = Path()
            bodyPath.move(to: CGPoint(x: w * 0.15, y: h * 0.88))
            bodyPath.addQuadCurve(to: CGPoint(x: w * 0.85, y: h * 0.88), control: CGPoint(x: w * 0.5, y: h * 0.44))
            context.stroke(bodyPath, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedChevronRight: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 2.0, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.22), to: CGPoint(x: w * 0.68, y: h * 0.5), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.68, y: h * 0.5), to: CGPoint(x: w * 0.32, y: h * 0.78), wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedChevronLeft: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 2.0, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.68, y: h * 0.22), to: CGPoint(x: w * 0.32, y: h * 0.5), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.5), to: CGPoint(x: w * 0.68, y: h * 0.78), wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedChevronUp: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 2.0, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.68), to: CGPoint(x: w * 0.5, y: h * 0.32), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.32), to: CGPoint(x: w * 0.78, y: h * 0.68), wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedChevronDown: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 2.0, lineCap: .round)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.32), to: CGPoint(x: w * 0.5, y: h * 0.68), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.68), to: CGPoint(x: w * 0.78, y: h * 0.32), wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedPhotoIcon: View {
    var color: Color = .yellow
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let rect = CGRect(x: w * 0.15, y: h * 0.2, width: w * 0.7, height: h * 0.6)
            context.stroke(SketchyRectangle(wobble: 1.0, overshoot: 2).path(in: rect), with: .color(color), style: strokeStyle)
            var mt = Path()
            mt.move(to: CGPoint(x: w * 0.2, y: h * 0.75))
            mt.addLine(to: CGPoint(x: w * 0.45, y: h * 0.42))
            mt.addLine(to: CGPoint(x: w * 0.6, y: h * 0.65))
            mt.addLine(to: CGPoint(x: w * 0.7, y: h * 0.52))
            mt.addLine(to: CGPoint(x: w * 0.8, y: h * 0.75))
            context.stroke(mt, with: .color(color.opacity(0.8)), style: strokeStyle)
            let sun = SketchyCircle(wobble: 0.4, frequency: 3).path(in: CGRect(x: w * 0.58, y: h * 0.28, width: w * 0.16, height: h * 0.16))
            context.stroke(sun, with: .color(.orange), style: strokeStyle)
        }
    }
}

struct SketchedPaletteIcon: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var kidney = Path()
            kidney.move(to: CGPoint(x: w * 0.3, y: h * 0.2))
            kidney.addCurve(to: CGPoint(x: w * 0.85, y: h * 0.4), control1: CGPoint(x: w * 0.6, y: h * 0.1), control2: CGPoint(x: w * 0.9, y: h * 0.25))
            kidney.addCurve(to: CGPoint(x: w * 0.4, y: h * 0.85), control1: CGPoint(x: w * 0.8, y: h * 0.6), control2: CGPoint(x: w * 0.7, y: h * 0.9))
            kidney.addCurve(to: CGPoint(x: w * 0.3, y: h * 0.2), control1: CGPoint(x: w * 0.15, y: h * 0.8), control2: CGPoint(x: w * 0.15, y: h * 0.4))
            context.stroke(kidney, with: .color(color), style: strokeStyle)
            let spots = [
                (CGPoint(x: w * 0.36, y: h * 0.38), Color.red),
                (CGPoint(x: w * 0.52, y: h * 0.32), Color.green),
                (CGPoint(x: w * 0.68, y: h * 0.48), Color.blue)
            ]
            for spot in spots {
                let spotPath = SketchyCircle(wobble: 0.3, frequency: 3).path(in: CGRect(x: spot.0.x - 3, y: spot.0.y - 3, width: 6, height: 6))
                context.stroke(spotPath, with: .color(spot.1), style: strokeStyle)
            }
        }
    }
}

struct SketchedTagIcon: View {
    var color: Color = .pink
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var tag = Path()
            tag.move(to: CGPoint(x: w * 0.25, y: h * 0.45))
            tag.addLine(to: CGPoint(x: w * 0.45, y: h * 0.25))
            tag.addLine(to: CGPoint(x: w * 0.8, y: h * 0.6))
            tag.addLine(to: CGPoint(x: w * 0.6, y: h * 0.8))
            tag.addLine(to: CGPoint(x: w * 0.25, y: h * 0.45))
            context.stroke(tag, with: .color(color), style: strokeStyle)
            let hole = SketchyCircle(wobble: 0.2, frequency: 3).path(in: CGRect(x: w * 0.38, y: h * 0.38, width: w * 0.08, height: h * 0.08))
            context.stroke(hole, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedRulerIcon: View {
    var color: Color = .green
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var ruler = Path()
            ruler.move(to: CGPoint(x: w * 0.2, y: h * 0.35))
            ruler.addLine(to: CGPoint(x: w * 0.8, y: h * 0.35))
            ruler.addLine(to: CGPoint(x: w * 0.8, y: h * 0.65))
            ruler.addLine(to: CGPoint(x: w * 0.2, y: h * 0.65))
            ruler.addLine(to: CGPoint(x: w * 0.2, y: h * 0.35))
            context.stroke(ruler, with: .color(color), style: strokeStyle)
            let ticks = 6
            for i in 1...ticks {
                let x = w * 0.2 + (w * 0.6) * (CGFloat(i) / CGFloat(ticks + 1))
                let hMark = (i % 2 == 0) ? h * 0.15 : h * 0.1
                context.stroke(sketchyLine(from: CGPoint(x: x, y: h * 0.65), to: CGPoint(x: x, y: h * 0.65 - hMark), wobble: 0.2), with: .color(color), style: strokeStyle)
            }
        }
    }
}

struct SketchedPantsIcon: View {
    var color: Color = .blue
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var pants = Path()
            pants.move(to: CGPoint(x: w * 0.3, y: h * 0.15))
            pants.addPath(sketchyLine(from: CGPoint(x: w * 0.3, y: h * 0.15), to: CGPoint(x: w * 0.7, y: h * 0.15), wobble: 0.5))
            pants.addPath(sketchyLine(from: CGPoint(x: w * 0.7, y: h * 0.15), to: CGPoint(x: w * 0.65, y: h * 0.85), wobble: 0.8))
            pants.addPath(sketchyLine(from: CGPoint(x: w * 0.65, y: h * 0.85), to: CGPoint(x: w * 0.52, y: h * 0.85), wobble: 0.4))
            pants.addPath(sketchyLine(from: CGPoint(x: w * 0.52, y: h * 0.85), to: CGPoint(x: w * 0.5, y: h * 0.45), wobble: 0.6))
            pants.addPath(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.45), to: CGPoint(x: w * 0.48, y: h * 0.85), wobble: 0.6))
            pants.addPath(sketchyLine(from: CGPoint(x: w * 0.48, y: h * 0.85), to: CGPoint(x: w * 0.35, y: h * 0.85), wobble: 0.4))
            pants.addPath(sketchyLine(from: CGPoint(x: w * 0.35, y: h * 0.85), to: CGPoint(x: w * 0.3, y: h * 0.15), wobble: 0.8))
            context.stroke(pants, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedShoesIcon: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var shoe = Path()
            shoe.move(to: CGPoint(x: w * 0.15, y: h * 0.65))
            shoe.addPath(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.65), to: CGPoint(x: w * 0.45, y: h * 0.35), wobble: 0.6))
            shoe.addPath(sketchyLine(from: CGPoint(x: w * 0.45, y: h * 0.35), to: CGPoint(x: w * 0.6, y: h * 0.35), wobble: 0.4))
            shoe.addPath(sketchyLine(from: CGPoint(x: w * 0.6, y: h * 0.35), to: CGPoint(x: w * 0.85, y: h * 0.65), wobble: 0.8))
            shoe.addPath(sketchyLine(from: CGPoint(x: w * 0.85, y: h * 0.65), to: CGPoint(x: w * 0.85, y: h * 0.75), wobble: 0.3))
            shoe.addPath(sketchyLine(from: CGPoint(x: w * 0.85, y: h * 0.75), to: CGPoint(x: w * 0.15, y: h * 0.75), wobble: 0.8))
            shoe.addPath(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.75), to: CGPoint(x: w * 0.15, y: h * 0.65), wobble: 0.3))
            context.stroke(shoe, with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.4, y: h * 0.45), to: CGPoint(x: w * 0.5, y: h * 0.45), wobble: 0.2), with: .color(color.opacity(0.8)), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.43, y: h * 0.52), to: CGPoint(x: w * 0.53, y: h * 0.52), wobble: 0.2), with: .color(color.opacity(0.8)), style: strokeStyle)
        }
    }
}

struct SketchedHatIcon: View {
    var color: Color = .green
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var cap = Path()
            let steps = 20
            let cx = w * 0.45
            let cy = h * 0.65
            let r = min(w, h) * 0.3
            for i in 0...steps {
                let angle = .pi + (CGFloat(i) / CGFloat(steps)) * .pi
                let px = cx + r * cos(angle)
                let py = cy + r * sin(angle)
                if i == 0 {
                    cap.move(to: CGPoint(x: px, y: py))
                } else {
                    cap.addLine(to: CGPoint(x: px, y: py))
                }
            }
            context.stroke(cap, with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: cx - r, y: cy), to: CGPoint(x: cx + r + w * 0.18, y: cy), wobble: 0.6), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: cx + r, y: cy - 4), to: CGPoint(x: cx + r + w * 0.16, y: cy), wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedSunglassesIcon: View {
    var color: Color = .gray
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.8, lineCap: .round)
            let r = w * 0.16
            let y = h * 0.5
            let leftGlass = SketchyCircle(wobble: 0.4, frequency: 4).path(in: CGRect(x: w * 0.18, y: y - r, width: r * 2, height: r * 2))
            context.stroke(leftGlass, with: .color(color), style: strokeStyle)
            let rightGlass = SketchyCircle(wobble: 0.4, frequency: 4).path(in: CGRect(x: w * 0.5, y: y - r, width: r * 2, height: r * 2))
            context.stroke(rightGlass, with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.18 + r * 2, y: y), to: CGPoint(x: w * 0.5, y: y), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.18, y: y - r * 0.5), to: CGPoint(x: w * 0.08, y: y - r * 0.8), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5 + r * 2, y: y - r * 0.5), to: CGPoint(x: w * 0.92, y: y - r * 0.8), wobble: 0.3), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedBackpackIcon: View {
    var color: Color = .pink
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let rect = CGRect(x: w * 0.22, y: h * 0.26, width: w * 0.56, height: h * 0.58)
            context.stroke(SketchyRectangle(wobble: 1.0, overshoot: 2).path(in: rect), with: .color(color), style: strokeStyle)
            let handle = SketchyCircle(wobble: 0.5, frequency: 3, overlap: 0.4).path(in: CGRect(x: w * 0.4, y: h * 0.14, width: w * 0.2, height: h * 0.14))
            context.stroke(handle, with: .color(color), style: strokeStyle)
            let pocket = CGRect(x: w * 0.32, y: h * 0.54, width: w * 0.36, height: h * 0.24)
            context.stroke(SketchyRectangle(wobble: 0.6, overshoot: 1).path(in: pocket), with: .color(color.opacity(0.8)), style: strokeStyle)
        }
    }
}

struct SketchedJacketIcon: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            var jacket = Path()
            jacket.move(to: CGPoint(x: w * 0.3, y: h * 0.15))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.3, y: h * 0.15), to: CGPoint(x: w * 0.7, y: h * 0.15), wobble: 0.8))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.7, y: h * 0.15), to: CGPoint(x: w * 0.85, y: h * 0.28), wobble: 0.8))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.85, y: h * 0.28), to: CGPoint(x: w * 0.75, y: h * 0.78), wobble: 0.8))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.75, y: h * 0.78), to: CGPoint(x: w * 0.68, y: h * 0.78), wobble: 0.4))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.68, y: h * 0.78), to: CGPoint(x: w * 0.68, y: h * 0.85), wobble: 0.8))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.68, y: h * 0.85), to: CGPoint(x: w * 0.32, y: h * 0.85), wobble: 1.0))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.85), to: CGPoint(x: w * 0.32, y: h * 0.78), wobble: 0.8))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.78), to: CGPoint(x: w * 0.25, y: h * 0.78), wobble: 0.4))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.25, y: h * 0.78), to: CGPoint(x: w * 0.15, y: h * 0.28), wobble: 0.8))
            jacket.addPath(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.28), to: CGPoint(x: w * 0.3, y: h * 0.15), wobble: 0.8))
            context.stroke(jacket, with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.22), to: CGPoint(x: w * 0.5, y: h * 0.85), wobble: 0.5), with: .color(.yellow), style: strokeStyle)
        }
    }
}
struct SketchedPinIcon: View {
    var color: Color = .red
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let pinHead = SketchyCircle(wobble: 0.5, frequency: 3).path(in: CGRect(x: w * 0.35, y: h * 0.15, width: w * 0.3, height: h * 0.3))
            context.stroke(pinHead, with: .color(color), style: strokeStyle)
            var pinPoint = Path()
            pinPoint.move(to: CGPoint(x: w * 0.35, y: h * 0.3))
            pinPoint.addLine(to: CGPoint(x: w * 0.5, y: h * 0.72))
            pinPoint.addLine(to: CGPoint(x: w * 0.65, y: h * 0.3))
            context.stroke(pinPoint, with: .color(color), style: strokeStyle)
            let inner = SketchyCircle(wobble: 0.2, frequency: 3).path(in: CGRect(x: w * 0.44, y: h * 0.23, width: w * 0.12, height: h * 0.12))
            context.stroke(inner, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedBuildingIcon: View {
    var color: Color = .cyan
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            let rect = CGRect(x: w * 0.25, y: h * 0.22, width: w * 0.5, height: h * 0.63)
            context.stroke(SketchyRectangle(wobble: 0.8, overshoot: 2).path(in: rect), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.25, y: h * 0.43), to: CGPoint(x: w * 0.75, y: h * 0.43), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.25, y: h * 0.64), to: CGPoint(x: w * 0.75, y: h * 0.64), wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedBrainIcon: View {
    var color: Color = .pink
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
            let leftLobe = SketchyCircle(wobble: 0.6, frequency: 3).path(in: CGRect(x: w * 0.2, y: h * 0.22, width: w * 0.32, height: h * 0.45))
            let rightLobe = SketchyCircle(wobble: 0.6, frequency: 3).path(in: CGRect(x: w * 0.48, y: h * 0.22, width: w * 0.32, height: h * 0.45))
            context.stroke(leftLobe, with: .color(color), style: strokeStyle)
            context.stroke(rightLobe, with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.4), to: CGPoint(x: w * 0.5, y: h * 0.8), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.35, y: h * 0.45), to: CGPoint(x: w * 0.45, y: h * 0.45), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.65, y: h * 0.45), to: CGPoint(x: w * 0.55, y: h * 0.45), wobble: 0.3), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedShieldIcon: View {
    var color: Color = .green
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
            var shield = Path()
            shield.move(to: CGPoint(x: w * 0.22, y: h * 0.22))
            shield.addPath(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.22), to: CGPoint(x: w * 0.78, y: h * 0.22), wobble: 0.6))
            shield.addPath(sketchyLine(from: CGPoint(x: w * 0.78, y: h * 0.22), to: CGPoint(x: w * 0.78, y: h * 0.52), wobble: 0.6))
            shield.addPath(sketchyLine(from: CGPoint(x: w * 0.78, y: h * 0.52), to: CGPoint(x: w * 0.5, y: h * 0.84), wobble: 0.8))
            shield.addPath(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.84), to: CGPoint(x: w * 0.22, y: h * 0.52), wobble: 0.8))
            shield.addPath(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.52), to: CGPoint(x: w * 0.22, y: h * 0.22), wobble: 0.6))
            context.stroke(shield, with: .color(color), style: strokeStyle)
            
            var check = Path()
            check.move(to: CGPoint(x: w * 0.38, y: h * 0.48))
            check.addLine(to: CGPoint(x: w * 0.48, y: h * 0.58))
            check.addLine(to: CGPoint(x: w * 0.62, y: h * 0.38))
            context.stroke(check, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedHouseIcon: View {
    var color: Color = .orange
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
            
            var roof = Path()
            roof.addPath(sketchyLine(from: CGPoint(x: w * 0.15, y: h * 0.48), to: CGPoint(x: w * 0.5, y: h * 0.18), wobble: 0.7))
            roof.addPath(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.18), to: CGPoint(x: w * 0.85, y: h * 0.48), wobble: 0.7))
            roof.addPath(sketchyLine(from: CGPoint(x: w * 0.85, y: h * 0.48), to: CGPoint(x: w * 0.15, y: h * 0.48), wobble: 0.5))
            context.stroke(roof, with: .color(color), style: strokeStyle)
            
            var walls = Path()
            walls.addPath(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.48), to: CGPoint(x: w * 0.22, y: h * 0.82), wobble: 0.6))
            walls.addPath(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.82), to: CGPoint(x: w * 0.78, y: h * 0.82), wobble: 0.8))
            walls.addPath(sketchyLine(from: CGPoint(x: w * 0.78, y: h * 0.82), to: CGPoint(x: w * 0.78, y: h * 0.48), wobble: 0.6))
            context.stroke(walls, with: .color(color), style: strokeStyle)
            
            let doorRect = CGRect(x: w * 0.42, y: h * 0.58, width: w * 0.16, height: h * 0.24)
            context.stroke(SketchyRectangle(wobble: 0.5, overshoot: 1).path(in: doorRect), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedSparklesIcon: View {
    var color: Color = .yellow
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let cx1 = w * 0.62
            let cy1 = h * 0.38
            let r1 = w * 0.22
            context.stroke(sketchyLine(from: CGPoint(x: cx1 - r1, y: cy1), to: CGPoint(x: cx1 + r1, y: cy1), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: cx1, y: cy1 - r1), to: CGPoint(x: cx1, y: cy1 + r1), wobble: 0.4), with: .color(color), style: strokeStyle)
            
            let cx2 = w * 0.3
            let cy2 = h * 0.68
            let r2 = w * 0.12
            context.stroke(sketchyLine(from: CGPoint(x: cx2 - r2, y: cy2), to: CGPoint(x: cx2 + r2, y: cy2), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: cx2, y: cy2 - r2), to: CGPoint(x: cx2, y: cy2 + r2), wobble: 0.3), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedDocumentIcon: View {
    var color: Color = .white
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
            
            var doc = Path()
            doc.move(to: CGPoint(x: w * 0.24, y: h * 0.2))
            doc.addPath(sketchyLine(from: CGPoint(x: w * 0.24, y: h * 0.2), to: CGPoint(x: w * 0.58, y: h * 0.2), wobble: 0.6))
            doc.addPath(sketchyLine(from: CGPoint(x: w * 0.58, y: h * 0.2), to: CGPoint(x: w * 0.76, y: h * 0.36), wobble: 0.4))
            doc.addPath(sketchyLine(from: CGPoint(x: w * 0.76, y: h * 0.36), to: CGPoint(x: w * 0.76, y: h * 0.82), wobble: 0.6))
            doc.addPath(sketchyLine(from: CGPoint(x: w * 0.76, y: h * 0.82), to: CGPoint(x: w * 0.24, y: h * 0.82), wobble: 0.7))
            doc.addPath(sketchyLine(from: CGPoint(x: w * 0.24, y: h * 0.82), to: CGPoint(x: w * 0.24, y: h * 0.2), wobble: 0.6))
            context.stroke(doc, with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.58, y: h * 0.2), to: CGPoint(x: w * 0.58, y: h * 0.36), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.58, y: h * 0.36), to: CGPoint(x: w * 0.76, y: h * 0.36), wobble: 0.3), with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.48), to: CGPoint(x: w * 0.68, y: h * 0.48), wobble: 0.2), with: .color(color.opacity(0.8)), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.6), to: CGPoint(x: w * 0.68, y: h * 0.6), wobble: 0.2), with: .color(color.opacity(0.8)), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.32, y: h * 0.7), to: CGPoint(x: w * 0.56, y: h * 0.7), wobble: 0.2), with: .color(color.opacity(0.8)), style: strokeStyle)
        }
    }
}

struct SketchedCheckeredSquareIcon: View {
    var color: Color = .blue
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            
            let rect = CGRect(x: w * 0.22, y: h * 0.22, width: w * 0.56, height: h * 0.56)
            context.stroke(SketchyRectangle(wobble: 0.8, overshoot: 2).path(in: rect), with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.22), to: CGPoint(x: w * 0.5, y: h * 0.78), wobble: 0.4), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.22, y: h * 0.5), to: CGPoint(x: w * 0.78, y: h * 0.5), wobble: 0.4), with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedDottedCircleIcon: View {
    var color: Color = .green
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [4, 4])
            let circle = SketchyCircle(wobble: 0.6, frequency: 3).path(in: CGRect(x: w * 0.22, y: h * 0.22, width: w * 0.56, height: h * 0.56))
            context.stroke(circle, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedSolidSquareIcon: View {
    var color: Color = .gray
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.6, lineCap: .round)
            let rect = CGRect(x: w * 0.22, y: h * 0.22, width: w * 0.56, height: h * 0.56)
            let path = SketchyRectangle(wobble: 0.7, overshoot: 1).path(in: rect)
            context.fill(path, with: .color(color.opacity(0.3)))
            context.stroke(path, with: .color(color), style: strokeStyle)
        }
    }
}

struct SketchedWalkIcon: View {
    var color: Color = .blue
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
            
            let head = SketchyCircle(wobble: 0.3, frequency: 3).path(in: CGRect(x: w * 0.42, y: h * 0.16, width: w * 0.16, height: h * 0.16))
            context.stroke(head, with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.5, y: h * 0.32), to: CGPoint(x: w * 0.46, y: h * 0.56), wobble: 0.2), with: .color(color), style: strokeStyle)
            
            var leg1 = Path()
            leg1.move(to: CGPoint(x: w * 0.46, y: h * 0.56))
            leg1.addLine(to: CGPoint(x: w * 0.6, y: h * 0.7))
            leg1.addLine(to: CGPoint(x: w * 0.68, y: h * 0.82))
            context.stroke(leg1, with: .color(color), style: strokeStyle)
            
            var leg2 = Path()
            leg2.move(to: CGPoint(x: w * 0.46, y: h * 0.56))
            leg2.addLine(to: CGPoint(x: w * 0.34, y: h * 0.72))
            leg2.addLine(to: CGPoint(x: w * 0.26, y: h * 0.82))
            context.stroke(leg2, with: .color(color), style: strokeStyle)
            
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.49, y: h * 0.36), to: CGPoint(x: w * 0.32, y: h * 0.48), wobble: 0.3), with: .color(color), style: strokeStyle)
            context.stroke(sketchyLine(from: CGPoint(x: w * 0.49, y: h * 0.36), to: CGPoint(x: w * 0.66, y: h * 0.44), wobble: 0.3), with: .color(color), style: strokeStyle)
        }
    }
}

// MARK: - SketchedIcon Wrapper

struct SketchedIcon: View {
    var name: String
    var color: Color = .white
    var size: CGFloat = 24
    
    var body: some View {
        Text(emojiForName(name))
            .font(.system(size: size))
            .foregroundColor(color)
            .minimumScaleFactor(0.8)
            .lineLimit(1)
            .frame(width: size * 1.3, height: size * 1.3, alignment: .center)
    }
    
    private func emojiForName(_ name: String) -> String {
        switch name.lowercased() {
        case "location.fill", "location":
            return "📍"
        case "building.2.fill", "building":
            return "🏢"
        case "sun.max.fill", "sun.max", "hot", "☀️":
            return "☀️"
        case "cloud.sun.fill", "cloud.sun", "mild", "cloud.sun.rain.fill", "cloud.sun.bolt.fill", "🌤️":
            return "🌤️"
        case "cloud.fill", "cloud", "☁️":
            return "☁️"
        case "cloud.rain.fill", "cloud.rain", "rain", "rainy", "umbrella", "umbrella.fill", "🌧️":
            return "🌧️"
        case "cloud.snow.fill", "cloud.snow", "snowflake", "freezing", "snow", "❄️":
            return "❄️"
        case "cloud.bolt.fill", "cloud.bolt", "thunderstorm", "thunder", "🌩️":
            return "🌩️"
        case "cloud.fog.fill", "cloud.fog", "fog", "mist", "🌫️":
            return "🌫️"
        case "wind", "wind.snow", "💨":
            return "💨"
        case "drop.fill", "drop", "humidity", "humidity.fill", "💧":
            return "💧"
        case "sunrise.fill", "sunrise", "🌅":
            return "🌅"
        case "sunset.fill", "sunset", "🌇":
            return "🌇"
        case "moon.stars.fill", "moon.fill", "moon", "night", "🌙":
            return "🌙"
        case "eye.fill", "eye", "visibility", "👁️":
            return "👁️"
        case "gauge", "barometer", "pressure", "uv", "gauge.with.dots.needle.bottom.100percent", "🌡️":
            return "🌡️"
        case "jacket", "outerwear", "winter", "🧥":
            return "🧥"
        case "pants", "trousers", "👖":
            return "👖"
        case "shoes", "footwear", "sneakers", "👟":
            return "👟"
        case "hat", "cap", "🧢":
            return "🧢"
        case "bag", "backpack", "🎒":
            return "🎒"
        case "glasses", "sunglasses", "🕶️":
            return "🕶️"
        case "scarf", "cold", "🧣":
            return "🧣"
        case "rainy.fill", "☔":
            return "☔"
        case "house.fill", "house", "home":
            return "🏠"
        case "sparkles", "sparkle":
            return "✨"
        case "brain":
            return "🧠"
        case "doc.plaintext.fill", "doc.plaintext", "document":
            return "📄"
        case "square.fill", "square":
            return "⬛"
        case "circle.dotted":
            return "⚪"
        case "squareshape.split.2x2":
            return "🏁"
        case "figure.walk", "figure.walk.circle":
            return "🚶"
        case "shoeprints.fill", "shoeprints":
            return "👣"
        case "hanger":
            return "👚"
        case "tshirt.fill", "tshirt":
            return "👕"
        case "leaf.fill", "leaf":
            return "🍃"
        case "clock":
            return "⏰"
        case "calendar":
            return "📅"
        case "cpu":
            return "💻"
        case "chart.bar.xaxis", "chart.bar":
            return "📊"
        case "checkmark.seal.fill", "checkmark", "checkmark.shield.fill", "checkmark.shield", "shield":
            return "🛡️"
        case "pencil":
            return "✏️"
        case "trash", "trash.fill":
            return "🗑️"
        case "magnifyingglass", "magnifyingglass.circle":
            return "🔍"
        case "slider.horizontal.3":
            return "🎛️"
        case "arrow.counterclockwise":
            return "🔄"
        case "plus", "plus.circle.fill", "plus.circle":
            return "➕"
        case "minus", "minus.circle.fill", "minus.circle":
            return "➖"
        case "xmark", "xmark.circle.fill":
            return "❌"
        case "line.3.horizontal":
            return "☰"
        case "person.crop.circle.fill", "person.circle", "person":
            return "👤"
        case "chevron.right":
            return "➡️"
        case "chevron.left":
            return "⬅️"
        case "chevron.up":
            return "⬆️"
        case "chevron.down":
            return "⬇️"
        case "photo.badge.plus", "photo":
            return "🖼️"
        case "paintpalette", "paintpalette.fill":
            return "🎨"
        case "tag", "tag.fill":
            return "🏷️"
        case "ruler", "ruler.fill":
            return "📏"
        default:
            if name.count == 1 {
                return name
            }
            return "❓"
        }
    }
}

// MARK: - SketchedLabel View Helper

struct SketchedLabel: View {
    let title: String
    let iconName: String
    var color: Color = .white
    var size: CGFloat = 16
    var font: Font = .system(size: 10, weight: .bold)
    
    var body: some View {
        HStack(spacing: 8) {
            SketchedIcon(name: iconName, color: color, size: size)
            Text(title)
                .font(font)
                .foregroundColor(.white.opacity(0.8))
        }
    }
}

// MARK: - SF Pro Rounded Fonts
extension Font {
    public static func system(size: CGFloat, weight: Font.Weight? = nil, design: Font.Design? = nil) -> Font {
        let uiFontWeight: UIFont.Weight
        if let w = weight {
            switch w {
            case .ultraLight: uiFontWeight = .ultraLight
            case .thin: uiFontWeight = .thin
            case .light: uiFontWeight = .light
            case .regular: uiFontWeight = .regular
            case .medium: uiFontWeight = .medium
            case .semibold: uiFontWeight = .semibold
            case .bold: uiFontWeight = .bold
            case .heavy: uiFontWeight = .heavy
            case .black: uiFontWeight = .black
            default: uiFontWeight = .regular
            }
        } else {
            uiFontWeight = .regular
        }
        
        let systemFont = UIFont.systemFont(ofSize: size, weight: uiFontWeight)
        if let roundedDescriptor = systemFont.fontDescriptor.withDesign(.rounded) {
            return Font(UIFont(descriptor: roundedDescriptor, size: size))
        }
        return Font(systemFont)
    }
    
    public static func system(_ style: Font.TextStyle, design: Font.Design? = nil) -> Font {
        let size: CGFloat
        let weight: Font.Weight
        switch style {
        case .largeTitle: size = 34; weight = .bold
        case .title: size = 28; weight = .bold
        case .title2: size = 22; weight = .bold
        case .title3: size = 20; weight = .bold
        case .headline: size = 17; weight = .bold
        case .subheadline: size = 15; weight = .regular
        case .body: size = 17; weight = .regular
        case .callout: size = 16; weight = .regular
        case .footnote: size = 13; weight = .regular
        case .caption: size = 12; weight = .regular
        case .caption2: size = 11; weight = .regular
        @unknown default: size = 17; weight = .regular
        }
        return system(size: size, weight: weight)
    }
    
    public static var largeTitle: Font { system(size: 34, weight: .bold) }
    public static var title: Font { system(size: 28, weight: .bold) }
    public static var title2: Font { system(size: 22, weight: .bold) }
    public static var title3: Font { system(size: 20, weight: .bold) }
    public static var headline: Font { system(size: 17, weight: .bold) }
    public static var subheadline: Font { system(size: 15, weight: .regular) }
    public static var body: Font { system(size: 17, weight: .regular) }
    public static var callout: Font { system(size: 16, weight: .regular) }
    public static var footnote: Font { system(size: 13, weight: .regular) }
    public static var caption: Font { system(size: 12, weight: .regular) }
    public static var caption2: Font { system(size: 11, weight: .regular) }
}

// MARK: - Aggressive UIKit Traversal to Clear Container Backgrounds
struct ClearBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(ClearBackgroundView())
    }
}

struct ClearBackgroundView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        DispatchQueue.main.async {
            // Traverse up all superviews to clear backgrounds of hosting controllers, page containers, and navigation stacks
            var parent = view.superview
            while parent != nil {
                if let p = parent {
                    let className = String(describing: type(of: p))
                    // Do not clear the main window layer to prevent glitches, clear all other container views
                    if className.contains("Window") {
                        break
                    }
                    p.backgroundColor = .clear
                }
                parent = parent?.superview
            }
        }
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {}
}

extension View {
    func clearHostingBackground() -> some View {
        self.modifier(ClearBackgroundModifier())
    }
}

