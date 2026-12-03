import AppKit

enum MenuBarIconFactory {
    private static let brandAssetName = "MenuBarMark"
    private static let statusBarSlot: CGFloat = 18

    static func make(recording: Bool, debugStripe: Bool) -> NSImage? {
        guard let base = NSImage(named: brandAssetName) else {
            return nil
        }
        let glyphRect = NSRect(x: 0, y: 0, width: statusBarSlot, height: statusBarSlot)
        let fraction: CGFloat = recording ? 1 : 0.55

        func drawBrand(in rect: NSRect) {
            base.draw(in: rect, from: .zero, operation: .sourceOver, fraction: fraction)
        }

        let image = NSImage(size: NSSize(width: statusBarSlot, height: statusBarSlot))
        image.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        drawBrand(in: glyphRect)
        image.unlockFocus()
        image.size = NSSize(width: statusBarSlot, height: statusBarSlot)

        guard debugStripe else {
            image.isTemplate = true
            return image
        }

        return composeDebugIcon(
            drawing: { drawBrand(in: $0) },
            canvas: NSSize(width: statusBarSlot + 2, height: statusBarSlot + 4),
            symbolRect: NSRect(x: 1, y: 3, width: statusBarSlot, height: statusBarSlot),
            template: false
        )
    }

    private static func composeDebugIcon(
        drawing: (NSRect) -> Void,
        canvas: NSSize,
        symbolRect: NSRect,
        template: Bool = false
    ) -> NSImage {
        let image = NSImage(size: canvas)
        image.lockFocus()
        drawing(symbolRect)
        NSColor(red: 1, green: 0.78, blue: 0.05, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: canvas.width, height: 3)).fill()
        image.unlockFocus()
        image.isTemplate = template
        return image
    }
}