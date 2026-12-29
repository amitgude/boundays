import SwiftUI

/// Long pointed swallow wing, pivoting at the top-centre of its frame; the tip sweeps back (to the left).
struct WingShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: r.minX + w * 0.55, y: r.minY))
        p.addCurve(to: CGPoint(x: r.minX + w * 0.12, y: r.maxY),
                   control1: CGPoint(x: r.minX + w * 1.05, y: r.minY + h * 0.25),
                   control2: CGPoint(x: r.minX + w * 0.7, y: r.minY + h * 0.78))
        p.addCurve(to: CGPoint(x: r.minX + w * 0.55, y: r.minY),
                   control1: CGPoint(x: r.minX + w * 0.0, y: r.minY + h * 0.7),
                   control2: CGPoint(x: r.minX + w * 0.0, y: r.minY + h * 0.2))
        p.closeSubpath()
        return p
    }
}

/// Scarf end: a short ribbon with a swallow-tail notch.
struct ScarfTrailShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.1))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.minY - r.height * 0.15))
        p.addLine(to: CGPoint(x: r.maxX - r.width * 0.18, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.9), control: CGPoint(x: r.midX, y: r.maxY + r.height * 0.1))
        p.closeSubpath()
        return p
    }
}

/// Long pointed tail feather running from the top-right corner to the bottom-left.
struct TailFeatherShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.15))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY),
                       control: CGPoint(x: r.midX * 0.9, y: r.minY + r.height * 0.75))
        p.addQuadCurve(to: CGPoint(x: r.maxX - r.width * 0.12, y: r.minY + r.height * 0.55),
                       control: CGPoint(x: r.midX * 1.1, y: r.maxY * 0.98))
        p.closeSubpath()
        return p
    }
}

struct BeakShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.15))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.15),
                       control: CGPoint(x: r.midX, y: r.minY - r.height * 0.1))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY),
                       control: CGPoint(x: r.maxX - r.width * 0.05, y: r.maxY * 0.8))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.15),
                       control: CGPoint(x: r.minX + r.width * 0.05, y: r.maxY * 0.8))
        p.closeSubpath()
        return p
    }
}

/// Upward arc used for closed, smiling eyes.
struct HappyEyeShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY - r.height * 0.6))
        return p
    }
}

/// Gentle arc used for brows.
struct BrowShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.minY + r.height * 0.1))
        return p
    }
}

struct SparkleShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let k: CGFloat = 0.18
        p.move(to: CGPoint(x: c.x, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: c.y), control: CGPoint(x: c.x + r.width * k, y: c.y - r.height * k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: r.maxY), control: CGPoint(x: c.x + r.width * k, y: c.y + r.height * k))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: c.y), control: CGPoint(x: c.x - r.width * k, y: c.y + r.height * k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: r.minY), control: CGPoint(x: c.x - r.width * k, y: c.y - r.height * k))
        p.closeSubpath()
        return p
    }
}
