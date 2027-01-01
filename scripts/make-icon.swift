import AppKit

// Original ThermoBar brand: rounded teal tile with a mint thermometer.
// All geometry is vector, rendered directly at each native icon resolution.
let out = CommandLine.arguments[1]
let size = 1024
let color: (CGFloat, CGFloat, CGFloat) -> NSColor = { NSColor(srgbRed: $0, green: $1, blue: $2, alpha: 1) }
let ink = color(0.08, 0.23, 0.24)
let mint = color(0.51, 0.94, 0.91)
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
let ctx = NSGraphicsContext.current!.cgContext
ctx.clear(CGRect(x: 0,y: 0,width: size,height: size))
let tile = NSBezierPath(roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840), xRadius: 192, yRadius: 192)
NSGraphicsContext.saveGraphicsState()
tile.addClip()
let gradient = NSGradient(starting: color(0.13, 0.32, 0.33), ending: ink)!
gradient.draw(in: NSRect(x: 92,y:92,width:840,height:840), angle: -65)
NSGraphicsContext.restoreGraphicsState()
color(0.20,0.42,0.43).setStroke(); tile.lineWidth = 2; tile.stroke()
// The circle and capsule overlap, creating the brand’s distinctive silhouette.
mint.setFill()
NSBezierPath(roundedRect: NSRect(x: 446, y: 412, width: 132, height: 362), xRadius: 66, yRadius: 66).fill()
NSBezierPath(ovalIn: NSRect(x: 380, y: 218, width: 264, height: 264)).fill()
ink.setStroke()
let bulb = NSBezierPath(); bulb.appendArc(withCenter: NSPoint(x:512,y:350), radius: 68, startAngle: 225, endAngle: 315, clockwise: true)
bulb.lineWidth = 6; bulb.lineCapStyle = .round; bulb.stroke()
let slot = NSBezierPath(); slot.move(to: NSPoint(x:512,y:709)); slot.line(to: NSPoint(x:512,y:607)); slot.lineWidth = 8; slot.lineCapStyle = .round; slot.stroke()
NSGraphicsContext.restoreGraphicsState()
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
