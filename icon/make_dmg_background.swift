import AppKit

// Draws the installer window background: an arrow from the app to Applications and one line of help.
// Usage: swift make_dmg_background.swift out.png out@2x.png
let w: CGFloat = 640, h: CGFloat = 400

func draw(scale: CGFloat, to path: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w * scale), pixelsHigh: Int(h * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: w, height: h)
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(calibratedWhite: 0.97, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: w, height: h).fill()

    // Arrow between the two icons. Icons sit at x 170 and 470, y 190 from the top.
    let y = h - 190
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 262, y: y))
    arrow.line(to: NSPoint(x: 370, y: y))
    arrow.lineWidth = 6
    arrow.lineCapStyle = .round
    let grey = NSColor(calibratedWhite: 0.62, alpha: 1)
    grey.setStroke()
    arrow.stroke()
    let head = NSBezierPath()
    head.move(to: NSPoint(x: 382, y: y))
    head.line(to: NSPoint(x: 360, y: y + 16))
    head.line(to: NSPoint(x: 360, y: y - 16))
    head.close()
    grey.setFill()
    head.fill()

    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let title: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 20, weight: .semibold),
                                                .foregroundColor: NSColor(calibratedWhite: 0.2, alpha: 1),
                                                .paragraphStyle: para]
    let body: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 13),
                                               .foregroundColor: NSColor(calibratedWhite: 0.42, alpha: 1),
                                               .paragraphStyle: para]
    "Drag Uphora to Applications".draw(in: NSRect(x: 0, y: h - 72, width: w, height: 30), withAttributes: title)
    "Then open it from your Applications folder.".draw(in: NSRect(x: 0, y: 62, width: w, height: 20), withAttributes: body)
    "Free and open source from woz.lol.".draw(in: NSRect(x: 0, y: 40, width: w, height: 20), withAttributes: body)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let args = CommandLine.arguments
draw(scale: 1, to: args[1])
draw(scale: 2, to: args[2])
