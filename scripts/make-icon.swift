import AppKit
import Foundation

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let image = NSImage(size: NSSize(width: pixels, height: pixels))
        image.lockFocus()
        let p = CGFloat(pixels)
        NSColor(calibratedRed: 0.10, green: 0.16, blue: 0.32, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: p * 0.06, y: p * 0.06, width: p * 0.88, height: p * 0.88), xRadius: p * 0.20, yRadius: p * 0.20).fill()
        let branch = NSBezierPath()
        branch.lineWidth = p * 0.075
        branch.lineCapStyle = .round
        branch.lineJoinStyle = .round
        branch.move(to: NSPoint(x: p * 0.32, y: p * 0.27))
        branch.line(to: NSPoint(x: p * 0.32, y: p * 0.73))
        branch.move(to: NSPoint(x: p * 0.32, y: p * 0.40))
        branch.curve(to: NSPoint(x: p * 0.69, y: p * 0.68), controlPoint1: NSPoint(x: p * 0.32, y: p * 0.64), controlPoint2: NSPoint(x: p * 0.69, y: p * 0.44))
        NSColor(calibratedRed: 0.45, green: 0.88, blue: 0.81, alpha: 1).setStroke()
        branch.stroke()
        for (x, y) in [(0.32, 0.27), (0.32, 0.73), (0.69, 0.68)] {
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: p * (x - 0.065), y: p * (y - 0.065), width: p * 0.13, height: p * 0.13)).fill()
        }
        image.unlockFocus()
        let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
        let filename = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(filename))
    }
}
