import AppKit

@MainActor
enum BrandArtwork {
    static let accent = NSColor(
        calibratedRed: 0.40, green: 0.35, blue: 0.85, alpha: 1
    )

    static func appIcon(size: CGFloat) -> NSImage {
        NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            NSGraphicsContext.saveGraphicsState()
            let scale = rect.width / 1024
            let transform = NSAffineTransform()
            transform.scale(by: scale)
            transform.concat()

            let tile = NSBezierPath(
                roundedRect: NSRect(x: 82, y: 82, width: 860, height: 860),
                xRadius: 194,
                yRadius: 194
            )
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.18)
            shadow.shadowBlurRadius = 34
            shadow.shadowOffset = NSSize(width: 0, height: -12)
            shadow.set()
            accent.setFill()
            tile.fill()
            NSGraphicsContext.restoreGraphicsState()

            NSGraphicsContext.saveGraphicsState()
            transform.concat()
            NSGradient(
                starting: NSColor(calibratedRed: 0.55, green: 0.49, blue: 0.95, alpha: 1),
                ending: accent
            )?.draw(in: tile, angle: -65)

            let outline = NSBezierPath(
                roundedRect: NSRect(x: 224, y: 372, width: 576, height: 280),
                xRadius: 84,
                yRadius: 84
            )
            NSColor.white.withAlphaComponent(0.85).setStroke()
            outline.lineWidth = 25
            outline.stroke()

            NSColor.white.setFill()
            for x: CGFloat in [360, 512, 664] {
                NSBezierPath(
                    ovalIn: NSRect(x: x - 29, y: 483, width: 58, height: 58)
                ).fill()
            }
            NSGraphicsContext.restoreGraphicsState()
            return true
        }
    }

    static func controlIcon(isCollapsed: Bool) -> NSImage? {
        let description = isCollapsed ? "Afficher les icônes" : "Masquer les icônes"
        let image = NSImage(
            systemSymbolName: isCollapsed ? "ellipsis" : "chevron.right",
            accessibilityDescription: description
        )?.withSymbolConfiguration(
            NSImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        )
        image?.isTemplate = true
        return image
    }

    static func dividerIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 6, height: 18), flipped: false) { _ in
            let line = NSBezierPath()
            line.move(to: NSPoint(x: 3, y: 3))
            line.line(to: NSPoint(x: 3, y: 15))
            line.lineWidth = 1.5
            line.lineCapStyle = .round
            NSColor.black.withAlphaComponent(0.55).setStroke()
            line.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }
}
