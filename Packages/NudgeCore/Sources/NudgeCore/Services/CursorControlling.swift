import CoreGraphics

public enum CursorMoveResult: Equatable, Sendable {
    case completed
    /// The user moved the pointer mid-movement; Nudge stopped without returning it.
    case interrupted
    /// macOS didn't apply the posted events, usually because Accessibility access is missing.
    case notDelivered
    /// The pointer position couldn't be read or events couldn't be created.
    case unavailable
}

/// Reads and moves the pointer. Coordinates are global display points.
@MainActor
public protocol CursorControlling: AnyObject {
    func currentLocation() -> CGPoint?
    func displayBounds() -> [CGRect]
    var isMouseButtonPressed: Bool { get }
    /// Moves through every point in order, stopping early if the user takes over.
    func move(along path: [CGPoint]) async -> CursorMoveResult
}

/// Reports how long ago the last hardware input happened (pointer, trackpad, keyboard, scroll).
@MainActor
public protocol UserActivityMonitoring: AnyObject {
    func timeSinceLastInput() -> Duration
}

/// Accessibility access, which macOS requires for posting pointer events.
@MainActor
public protocol AccessibilityPermissionProviding: AnyObject {
    var isTrusted: Bool { get }
    /// Shows the system prompt (first time only) and adds Nudge to the Accessibility list.
    func requestAccess()
    func openSystemSettings()
}
