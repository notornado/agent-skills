import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let mint = NSColor(srgbRed: 0.87, green: 1, blue: 0.87, alpha: 1)
for pt in [16,32,128,256,512] {
    for scale in 1...2 {
        let w = pt * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: w, bitsPerSample: 8,
                                  samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                  bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
        let transform = NSAffineTransform()
        transform.scale(by: CGFloat(w)/54)
        transform.translateX(by: 5, yBy: 5)
        transform.concat()
        let face = NSBezierPath(roundedRect: NSRect(x:0,y:0,width:44,height:44),xRadius:10,yRadius:10)
        let top = NSColor(srgbRed:0.10,green:0.53,blue:0.42,alpha:1)
        let base = NSColor(srgbRed:0.035,green:0.29,blue:0.25,alpha:1)
        NSGradient(starting:base,ending:top)!.draw(in:face,angle:90)
        for i in 0...2 {
            let y = 16.5 + 5.5 * CGFloat(i)
            let layer = NSBezierPath()
            layer.lineWidth = 2.25
            layer.lineCapStyle = .round
            layer.lineJoinStyle = .round
            layer.move(to: NSPoint(x:9,y:y))
            layer.line(to: NSPoint(x:22,y:y-7.3))
            layer.line(to: NSPoint(x:35,y:y))
            mint.withAlphaComponent(0.56+CGFloat(i)*0.22).set()
            if i == 2 {
                layer.line(to:NSPoint(x:22,y:y+7.3))
                layer.close()
                layer.fill()
            }
            layer.stroke()
        }
        NSGraphicsContext.restoreGraphicsState()
        let filename = "icon_\(pt)x\(pt)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(filename))
    }
}
