// 앱 아이콘 PNG를 다시 만든다: swift tools/make-icon.swift
import AppKit

let folder = URL(fileURLWithPath: "App/Assets.xcassets/AppIcon.appiconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

/// 1024 기준 좌표로 그린다.
func draw() {
    let card = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: color(0x5AB0F2), ending: color(0x2B6FD6))!.draw(in: card, angle: -90)

    let page = NSRect(x: 272, y: 220, width: 480, height: 560)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.shadowBlurRadius = 28
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.set()
    color(0xFFFFFF).setFill()
    NSBezierPath(roundedRect: page, xRadius: 40, yRadius: 40).fill()
    NSGraphicsContext.restoreGraphicsState()

    // 위쪽 스프링
    for index in 0..<5 {
        let ring = NSRect(x: 332 + CGFloat(index) * 82, y: 735, width: 32, height: 100)
        color(0x17386B).setFill()
        NSBezierPath(roundedRect: ring, xRadius: 16, yRadius: 16).fill()
    }
    // 글 줄
    for (index, width) in [360, 360, 220].enumerated() {
        let line = NSRect(x: 332, y: 600 - CGFloat(index) * 110, width: CGFloat(width), height: 36)
        color(index == 2 ? 0xF29111 : 0xB9C6D8).setFill()
        NSBezierPath(roundedRect: line, xRadius: 18, yRadius: 18).fill()
    }
}

var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let transform = NSAffineTransform()
        transform.scale(by: CGFloat(pixels) / 1024)
        transform.concat()
        draw()
        let name = "icon-\(points)@\(scale)x.png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appending(path: name))
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
    }
}
let info: [String: Any] = ["author": "xcode", "version": 1]
let options: JSONSerialization.WritingOptions = [.prettyPrinted, .sortedKeys]
try JSONSerialization.data(withJSONObject: ["images": images, "info": info], options: options)
    .write(to: folder.appending(path: "Contents.json"))
try JSONSerialization.data(withJSONObject: ["info": info], options: options)
    .write(to: folder.deletingLastPathComponent().appending(path: "Contents.json"))
