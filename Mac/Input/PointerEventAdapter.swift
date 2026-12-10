import AppKit
import CoreGraphics
import Foundation

/// Posts standard macOS pointer events. Requires Accessibility trust.
protocol PointerEventPosting: AnyObject {
    func moveBy(dx: Double, dy: Double)
    func click(button: PointerClickPayload.Button)
    func setButton(_ button: PointerClickPayload.Button, isDown: Bool)
}

final class CGPointerEventAdapter: PointerEventPosting {
    var sensitivity: Double = 1.6
    /// When true, skip the AX pre-check and always attempt to post (useful when TCC UI is stale).
    var bypassTrustCheck: Bool = true

    private let source: CGEventSource? = CGEventSource(stateID: .combinedSessionState)

    func moveBy(dx: Double, dy: Double) {
        guard bypassTrustCheck || AccessibilityPermission.isTrusted else { return }

        let scaledDX = dx * sensitivity
        let scaledDY = dy * sensitivity

        let current = CGEvent(source: nil)?.location ?? cgLocationFromAppKit()
        let target = CGPoint(x: current.x + scaledDX, y: current.y + scaledDY)
        let clamped = clampToDisplays(target)

        postMouse(type: .mouseMoved, at: clamped, button: .left)
        CGWarpMouseCursorPosition(clamped)
        CGAssociateMouseAndMouseCursorPosition(boolean_t(1))
    }

    func click(button: PointerClickPayload.Button) {
        setButton(button, isDown: true)
        setButton(button, isDown: false)
    }

    func setButton(_ button: PointerClickPayload.Button, isDown: Bool) {
        guard bypassTrustCheck || AccessibilityPermission.isTrusted else { return }

        let location = CGEvent(source: nil)?.location ?? cgLocationFromAppKit()
        let cgButton: CGMouseButton
        let downType: CGEventType
        let upType: CGEventType

        switch button {
        case .left:
            cgButton = .left
            downType = .leftMouseDown
            upType = .leftMouseUp
        case .right:
            cgButton = .right
            downType = .rightMouseDown
            upType = .rightMouseUp
        }

        postMouse(type: isDown ? downType : upType, at: location, button: cgButton)
    }

    private func cgLocationFromAppKit() -> CGPoint {
        let current = NSEvent.mouseLocation
        let screenHeight = NSScreen.screens.map(\.frame.maxY).max() ?? NSScreen.main?.frame.height ?? 0
        return CGPoint(x: current.x, y: screenHeight - current.y)
    }

    private func clampToDisplays(_ point: CGPoint) -> CGPoint {
        let rects = NSScreen.screens.map(\.frame)
        guard !rects.isEmpty else { return point }

        let maxY = rects.map(\.maxY).max() ?? 0
        var union = CGRect.null
        for frame in rects {
            let cg = CGRect(
                x: frame.minX,
                y: maxY - frame.maxY,
                width: frame.width,
                height: frame.height
            )
            union = union.union(cg)
        }

        let x = min(max(point.x, union.minX), union.maxX - 1)
        let y = min(max(point.y, union.minY), union.maxY - 1)
        return CGPoint(x: x, y: y)
    }

    private func postMouse(type: CGEventType, at point: CGPoint, button: CGMouseButton) {
        guard let event = CGEvent(
            mouseEventSource: source,
            mouseType: type,
            mouseCursorPosition: point,
            mouseButton: button
        ) else {
            return
        }
        event.post(tap: .cghidEventTap)
    }
}
