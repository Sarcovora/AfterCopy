import AppKit
import SwiftUI

// Legacy ICNS files carry their own silhouette. Keep the edge of the tile
// opaque and let macOS supply its shadow. Scale from the 1024-point grid.
let artwork = NSImage(contentsOfFile: "Assets/AppIcon.png")!
let output = URL(fileURLWithPath: ".build/AfterCopy.iconset", isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let size = points * scale
        let tile = CGFloat(size) * 824 / 1024
        let inset = (CGFloat(size) - tile) / 2
        let bounds = CGRect(x: inset, y: inset, width: tile, height: tile)
        let mask = RoundedRectangle(cornerRadius: tile * 0.225, style: .continuous)
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        context.cgContext.addPath(mask.path(in: bounds).cgPath)
        context.cgContext.clip()
        artwork.draw(in: bounds)
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        let file = output.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        try bitmap.representation(using: .png, properties: [:])!.write(to: file)
    }
}
