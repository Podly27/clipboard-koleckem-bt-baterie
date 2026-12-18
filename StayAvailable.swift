import Cocoa
import ApplicationServices

final class StayAvailable {
    private(set) var enabled = false
    private var timer: Timer?
    private var direction: CGFloat = 1

    func toggle() {
        enabled.toggle()
        timer?.invalidate()
        timer = nil
        guard enabled else { return }
        if !AXIsProcessTrusted() {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
        }
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.moveIfIdle() }
    }

    private func moveIfIdle() {
        guard enabled, AXIsProcessTrusted(), NSApp.currentEvent?.type != .leftMouseDragged,
              CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .mouseMoved) >= 15,
              CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) >= 15 else { return }
        for button in [CGMouseButton.left, .right, .center] {
            if CGEventSource.buttonState(.combinedSessionState, button: button) { return }
        }
        guard let current = CGEvent(source: nil)?.location else { return }
        var target = CGPoint(x: current.x + direction, y: current.y)
        var count: UInt32 = 0
        var display: CGDirectDisplayID = 0
        guard CGGetDisplaysWithPoint(current, 1, &display, &count) == .success, count > 0 else { return }
        let bounds = CGDisplayBounds(display)
        if !bounds.contains(target) { target.x = current.x - direction }
        guard bounds.contains(target) else { return }
        guard let source = CGEventSource(stateID: .privateState),
              let event = CGEvent(mouseEventSource: source, mouseType: .mouseMoved, mouseCursorPosition: target, mouseButton: .left) else { return }
        event.flags = []
        event.setIntegerValueField(.eventSourceUserData, value: 0x42544254)
        event.post(tap: .cghidEventTap)
        direction = -direction
    }
}
