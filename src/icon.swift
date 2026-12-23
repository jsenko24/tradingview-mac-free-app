import AppKit
// Ikona: biały znak (logo.png, przezroczyste tło) na czarnym kwadracie.
let out = CommandLine.arguments[1]
let logo = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2])))!
// Przytnij puste brzegi
var x0 = logo.pixelsWide, x1 = 0, y0 = logo.pixelsHigh, y1 = 0
for y in 0..<logo.pixelsHigh { for x in 0..<logo.pixelsWide where (logo.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.1 {
    x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y)
} }
let cut = logo.cgImage!.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1))!
print("logo \(cut.width)x\(cut.height)")
for (n, px) in [("16x16",16),("16x16@2x",32),("32x32",32),("32x32@2x",64),("128x128",128),("128x128@2x",256),("256x256",256),("256x256@2x",512),("512x512",512),("512x512@2x",1024)] {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let c = NSGraphicsContext.current!.cgContext
    c.interpolationQuality = .high
    c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    NSColor.black.setFill()
    NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186).fill()
    let k = min(540 / CGFloat(cut.width), 540 / CGFloat(cut.height)), w = CGFloat(cut.width) * k, h = CGFloat(cut.height) * k
    c.draw(cut, in: CGRect(x: 512 - w / 2, y: 512 - h / 2, width: w, height: h))
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/icon_\(n).png"))
}
