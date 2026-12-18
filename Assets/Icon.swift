// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = context
        let unit = CGFloat(pixels)/1024
        context.cgContext.scaleBy(x: unit, y: unit)
        let tile = NSBezierPath(roundedRect: NSRect(x:100,y:100,width:824,height:824), xRadius:190,yRadius:190)
        let blue = NSColor(srgbRed:0.035,green:0.24,blue:0.84,alpha:1)
        let sky = NSColor(srgbRed:0.12,green:0.76,blue:1,alpha:1)
        NSGradient(starting:blue, ending:sky)!.draw(in:tile,angle:70)
        NSColor.white.setFill()
        for (i,h) in [124,336,524,248,408,204,108].enumerated() {
            let rect = NSRect(x: 479+(i-3)*91,y:512-h/2,width:66,height:h)
            NSBezierPath(roundedRect:rect,xRadius:33,yRadius:33).fill()
        }
        NSGraphicsContext.current = nil
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using:.png,properties:[:])!.write(to:folder.appendingPathComponent(name))
    }
}
