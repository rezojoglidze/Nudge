import CoreGraphics
import Foundation

/// Plans pointer paths in the global display coordinate space (points, origin at the top-left of the
/// main display, y growing downward). Every point stays on the display that contains the origin, and
/// every path ends exactly where it started.
public enum MovementPathPlanner {
    static let subtleOffset: CGFloat = 1
    static let circleSteps = 16
    static let maximumLinearSteps = 6

    public static func path(
        style: MovementStyle,
        distance: MovementDistance,
        from origin: CGPoint,
        displays: [CGRect]
    ) -> [CGPoint] {
        let bounds = movableBounds(containing: origin, displays: displays)
        let candidates = candidatePaths(style: style, distance: CGFloat(distance.points), origin: origin)
        let path = candidates.first { $0.allSatisfy(bounds.containsInclusive) }
            ?? candidates.first.map { $0.map(bounds.clamp) }
            ?? []
        return path.isEmpty ? [] : Array(path.dropLast()) + [origin]
    }

    /// The area the pointer can occupy on the display under `origin` (the last row and column of a
    /// display are its outer edge, so the usable area is one point smaller than its bounds).
    static func movableBounds(containing origin: CGPoint, displays: [CGRect]) -> CGRect {
        let display = displays.first { $0.contains(origin) }
            ?? displays.min { $0.distanceSquared(to: origin) < $1.distanceSquared(to: origin) }
        guard let display else { return .infinite }
        return CGRect(x: display.minX, y: display.minY, width: max(0, display.width - 1), height: max(0, display.height - 1))
    }

    private static func candidatePaths(style: MovementStyle, distance: CGFloat, origin: CGPoint) -> [[CGPoint]] {
        switch style {
        case .subtle:
            [CGVector(dx: 1, dy: 1), CGVector(dx: -1, dy: 1), CGVector(dx: 1, dy: -1), CGVector(dx: -1, dy: -1)]
                .map { [origin.offset(by: $0.scaled(by: subtleOffset)), origin] }
        case .horizontal:
            [CGVector(dx: 1, dy: 0), CGVector(dx: -1, dy: 0)]
                .map { outAndBack(from: origin, direction: $0, distance: distance) }
        case .vertical:
            [CGVector(dx: 0, dy: 1), CGVector(dx: 0, dy: -1)]
                .map { outAndBack(from: origin, direction: $0, distance: distance) }
        case .circular:
            [CGVector(dx: 1, dy: 0), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: 1), CGVector(dx: 0, dy: -1)]
                .map { loop(from: origin, towardCenter: $0, diameter: distance) }
        }
    }

    private static func outAndBack(from origin: CGPoint, direction: CGVector, distance: CGFloat) -> [CGPoint] {
        let steps = max(1, min(maximumLinearSteps, Int(distance.rounded(.up)) / 2))
        let outward = (1...steps).map { step in
            origin.offset(by: direction.scaled(by: distance * CGFloat(step) / CGFloat(steps)))
        }
        return outward + outward.dropLast().reversed() + [origin]
    }

    /// A full circle that starts and ends at `origin`, with its center offset in `direction`.
    private static func loop(from origin: CGPoint, towardCenter direction: CGVector, diameter: CGFloat) -> [CGPoint] {
        let radius = diameter / 2
        let center = origin.offset(by: direction.scaled(by: radius))
        let startAngle = atan2(origin.y - center.y, origin.x - center.x)
        return (1...circleSteps).map { step in
            let angle = startAngle + 2 * .pi * CGFloat(step) / CGFloat(circleSteps)
            return CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
        }
    }
}

private extension CGPoint {
    func offset(by vector: CGVector) -> CGPoint {
        CGPoint(x: x + vector.dx, y: y + vector.dy)
    }
}

private extension CGVector {
    func scaled(by factor: CGFloat) -> CGVector {
        CGVector(dx: dx * factor, dy: dy * factor)
    }
}

extension CGRect {
    func containsInclusive(_ point: CGPoint) -> Bool {
        point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }

    func clamp(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(max(point.x, minX), maxX), y: min(max(point.y, minY), maxY))
    }

    func distanceSquared(to point: CGPoint) -> CGFloat {
        let nearest = clamp(point)
        return (nearest.x - point.x) * (nearest.x - point.x) + (nearest.y - point.y) * (nearest.y - point.y)
    }
}
