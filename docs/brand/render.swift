// Renders the brand SVGs to PNG with AppKit's built-in SVG support (macOS 14+).
// Usage, from the repo root:  swift docs/brand/render.swift
// The social preview needs docs/brand/preview-background.jpg (see docs/brand/README.md).
import AppKit

let dir = URL(fileURLWithPath: "docs/brand")

func load(_ name: String) -> NSImage {
    guard let img = NSImage(contentsOf: dir.appendingPathComponent(name)) else {
        fatalError("can't load \(name)")
    }
    return img
}

/// Draws into a transparent bitmap of exactly w×h pixels and writes a PNG.
func render(_ name: String, w: Int, h: Int, draw: (NSRect) -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: w, height: h)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    draw(NSRect(x: 0, y: 0, width: w, height: h))
    NSGraphicsContext.restoreGraphicsState()
    let jpeg = name.hasSuffix(".jpg")
    let data = jpeg ? rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85])!
                    : rep.representation(using: .png, properties: [:])!
    try! data.write(to: dir.appendingPathComponent(name))
    print("wrote docs/brand/\(name) \(w)x\(h)")
}

let mark = load("horde-mark.svg")
for size in [512, 128] {
    render("horde-mark-\(size).png", w: size, h: size) { mark.draw(in: $0) }
}
let lockup = load("horde-lockup.svg")
render("horde-lockup.png", w: 1522, h: 400) { lockup.draw(in: $0) }

// Social preview, 1280×640: background art, a dark wash on the left, the lockup and tagline.
let bgURL = dir.appendingPathComponent("preview-background.jpg")
if let bg = NSImage(contentsOf: bgURL) {
    render("social-preview.jpg", w: 1280, h: 640) { r in
        // Fill by cropping the background to 2:1 from its centre.
        let s = bg.size
        let cropH = min(s.height, s.width / 2)
        let src = NSRect(x: 0, y: (s.height - cropH) / 2, width: s.width, height: cropH)
        bg.draw(in: r, from: src, operation: .copy, fraction: 1)
        let wash = NSGradient(colors: [NSColor(white: 0.04, alpha: 0.88), NSColor(white: 0.04, alpha: 0.0)])!
        wash.draw(in: NSRect(x: 0, y: 0, width: 820, height: 640), angle: 0)
        lockup.draw(in: NSRect(x: 72, y: 300, width: 609, height: 160))
        let style = NSMutableParagraphStyle()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Palatino-Bold", size: 46) ?? NSFont.boldSystemFont(ofSize: 46),
            .foregroundColor: NSColor(calibratedRed: 0.95, green: 0.84, blue: 0.58, alpha: 1),
            .paragraphStyle: style,
        ]
        ("Ready for work." as NSString).draw(at: NSPoint(x: 80, y: 222), withAttributes: attrs)
        let sub: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 26, weight: .medium),
            .foregroundColor: NSColor(white: 0.86, alpha: 1),
        ]
        ("Every coding agent in Rex, one hotkey away." as NSString).draw(at: NSPoint(x: 82, y: 170), withAttributes: sub)
    }
}
