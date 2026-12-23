import AppKit
// Tło okna instalatora 640x400: jasne, bo Finder pisze nazwy plików ciemnym tekstem w jasnym trybie.
let k = Int(CommandLine.arguments[2])!
let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 640 * k, pixelsHigh: 400 * k, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
r.size = NSSize(width: 640, height: 400)
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
NSColor(white: 0.93, alpha: 1).setFill(); NSRect(x: 0, y: 0, width: 640, height: 400).fill()
func text(_ s: String, _ y: CGFloat, _ size: CGFloat, _ w: NSFont.Weight, _ c: CGFloat) {
    let p = NSMutableParagraphStyle(); p.alignment = .center
    (s as NSString).draw(in: NSRect(x: 0, y: y, width: 640, height: size * 1.5), withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: w), .foregroundColor: NSColor(white: c, alpha: 1), .paragraphStyle: p])
}
text("Przeciągnij aplikację do folderu Applications", 336, 18, .semibold, 0.1)
text("Drag the app into Applications", 312, 13, .regular, 0.4)
text("Pierwsze uruchomienie: Ustawienia systemowe > Prywatność i ochrona > Otwórz mimo to", 62, 12, .regular, 0.35)
let a = NSBezierPath(); a.lineWidth = 5; a.lineCapStyle = .round; a.lineJoinStyle = .round
a.move(to: NSPoint(x: 280, y: 215)); a.line(to: NSPoint(x: 360, y: 215))
a.move(to: NSPoint(x: 342, y: 233)); a.line(to: NSPoint(x: 360, y: 215)); a.line(to: NSPoint(x: 342, y: 197))
NSColor(white: 0.35, alpha: 1).setStroke(); a.stroke()
try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
