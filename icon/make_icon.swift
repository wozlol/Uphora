import AppKit

// Builds a 1024 icon from icon/favicon-source.png (the woz.lol favicon) in the standard Mac icon shape,
// with faint lines of two indented paragraphs on the white beam.
// Run: swift icon/make_icon.swift icon/favicon-source.png icon/icon1024.png
let args = CommandLine.arguments
let src = NSImage(contentsOfFile: args[1])!
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let box = NSRect(x: 100, y: 100, width: 824, height: 824)
NSGraphicsContext.current!.cgContext.setShadow(offset: CGSize(width: 0, height: -10), blur: 24,
                                               color: NSColor.black.withAlphaComponent(0.35).cgColor)
NSColor.black.setFill()
NSBezierPath(roundedRect: box, xRadius: 185, yRadius: 185).fill()
NSGraphicsContext.current!.cgContext.setShadow(offset: .zero, blur: 0, color: nil)
NSBezierPath(roundedRect: box, xRadius: 185, yRadius: 185).addClip()
NSGraphicsContext.current!.imageInterpolation = .high
src.draw(in: box)
// Beam edges, measured from the top of the 1024 image: left 340 at y 100 to 375 at y 570, right 680 to 640.
func left(_ y: CGFloat) -> CGFloat { 340 + 35 * (y - 100) / 470 }
func right(_ y: CGFloat) -> CGFloat { 680 - 40 * (y - 100) / 470 }
// Each line: y from the top, indented, length as a share of the line.
let lines: [(CGFloat, Bool, CGFloat)] = [(175, true, 1), (215, false, 1), (255, false, 1), (295, false, 0.55),
                                          (360, true, 1), (400, false, 1), (440, false, 0.7)]
NSColor(white: 0.25, alpha: 1).setStroke()
for (y, indented, share) in lines {
    let x0 = left(y) + 44 + (indented ? 40 : 0)
    let x1 = right(y) - 44
    let p = NSBezierPath()
    p.lineWidth = 22
    p.lineCapStyle = .round
    p.move(to: NSPoint(x: x0, y: 1024 - y))
    p.line(to: NSPoint(x: x0 + (x1 - x0) * share, y: 1024 - y))
    p.stroke()
}
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
