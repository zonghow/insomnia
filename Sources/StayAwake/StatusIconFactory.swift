import AppKit

enum StatusIconFactory {
    static func makeStatusImage(isEnabled: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            drawDisplayBase()

            if isEnabled {
                drawWakeIndicator()
            } else {
                drawDisabledSlash()
            }

            return true
        }

        image.isTemplate = true
        return image
    }

    private static func drawDisplayBase() {
        NSColor.black.setStroke()

        let screenPath = NSBezierPath(roundedRect: NSRect(x: 2.75, y: 6.1, width: 12.5, height: 7.6), xRadius: 1.8, yRadius: 1.8)
        screenPath.lineWidth = 1.55
        screenPath.lineJoinStyle = .round
        screenPath.stroke()

        let standPath = NSBezierPath()
        standPath.lineWidth = 1.55
        standPath.lineCapStyle = .round
        standPath.move(to: NSPoint(x: 9, y: 6.05))
        standPath.line(to: NSPoint(x: 9, y: 4.35))
        standPath.move(to: NSPoint(x: 6.55, y: 3.35))
        standPath.line(to: NSPoint(x: 11.45, y: 3.35))
        standPath.stroke()
    }

    private static func drawWakeIndicator() {
        NSColor.black.setFill()

        let indicator = NSBezierPath(ovalIn: NSRect(x: 10.65, y: 8.55, width: 2.7, height: 2.7))
        indicator.fill()
    }

    private static func drawDisabledSlash() {
        NSColor.black.setStroke()

        let slash = NSBezierPath()
        slash.lineWidth = 1.8
        slash.lineCapStyle = .round
        slash.move(to: NSPoint(x: 4.2, y: 14.2))
        slash.line(to: NSPoint(x: 13.8, y: 4.6))
        slash.stroke()
    }
}
