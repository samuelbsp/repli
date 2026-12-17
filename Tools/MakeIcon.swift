import AppKit

@main
struct MakeIcon {
    @MainActor
    static func main() throws {
        let destination = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(
            at: destination,
            withIntermediateDirectories: true
        )
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let pixels = points * scale
                guard
                    let bitmap = NSBitmapImageRep(
                        bitmapDataPlanes: nil,
                        pixelsWide: pixels,
                        pixelsHigh: pixels,
                        bitsPerSample: 8,
                        samplesPerPixel: 4,
                        hasAlpha: true,
                        isPlanar: false,
                        colorSpaceName: .deviceRGB,
                        bytesPerRow: 0,
                        bitsPerPixel: 0
                    ),
                    let context = NSGraphicsContext(bitmapImageRep: bitmap)
                else {
                    throw CocoaError(.fileWriteUnknown)
                }
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = context
                BrandArtwork.appIcon(size: CGFloat(pixels)).draw(
                    in: NSRect(x: 0, y: 0, width: pixels, height: pixels)
                )
                context.flushGraphics()
                NSGraphicsContext.restoreGraphicsState()
                guard let data = bitmap.representation(using: .png, properties: [:]) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                let suffix = scale == 2 ? "@2x" : ""
                try data.write(
                    to: destination.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
                )
            }
        }
    }
}
