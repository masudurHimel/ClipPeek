// Redraws AppIcon.icns from AppIcon.svg. Run after changing the SVG:
//   swift Assets/make-icon.swift && iconutil -c icns Assets/AppIcon.iconset -o Assets/AppIcon.icns
import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
let svg = NSImage(contentsOf: folder.appendingPathComponent("AppIcon.svg"))!
let iconset = folder.appendingPathComponent("AppIcon.iconset", isDirectory: true)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                                      samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        svg.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
    }
}
