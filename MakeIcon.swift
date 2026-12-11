import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 255) / 255,
            green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func icon(size: Int) -> CGImage {
    let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)

    func fill(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, radius: CGFloat, tone: UInt32) {
        context.setFillColor(color(tone))
        context.addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h),
                               cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.fillPath()
    }

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -18), blur: 35, color: CGColor(gray: 0, alpha: 0.34))
    fill(93, 101, 838, 838, radius: 181, tone: 0x142F31)
    context.restoreGState()
    fill(101, 113, 822, 818, radius: 175, tone: 0x264C4D)
    fill(102, 113, 820, 810, radius: 174, tone: 0x183638)

    fill(273, 277, 478, 494, radius: 75, tone: 0x0E2628)
    fill(273, 299, 478, 472, radius: 75, tone: 0xB5E2D2)
    fill(293, 321, 438, 428, radius: 60, tone: 0xD7F3E8)
    fill(319, 408, 386, 314, radius: 46, tone: 0x163738)

    let center = CGPoint(x: 512, y: 535)
    let count = size < 64 ? 7 : 13
    context.setLineCap(.round)
    for index in 0..<count {
        let angle = (200 - Double(index) * 220 / Double(count - 1)) * Double.pi / 180
        let major = index == 0 || index == (count - 1) / 2 || index == count - 1
        let inner = major ? 92.0 : 101.0
        let cosine = cos(angle)
        let sine = sin(angle)
        context.setStrokeColor(color(index == count - 1 ? 0x557974 : 0x81E4BC))
        context.setLineWidth(major ? 11 : 8)
        context.move(to: CGPoint(x: center.x + cosine * inner, y: center.y + sine * inner))
        context.addLine(to: CGPoint(x: center.x + cosine * 121, y: center.y + sine * 121))
        context.strokePath()
    }
    context.setStrokeColor(color(0xBDEFD9))
    context.setLineWidth(12)
    context.move(to: center)
    context.addLine(to: CGPoint(x: 565, y: 579))
    context.strokePath()
    context.setFillColor(color(0xBDEFD9))
    context.fillEllipse(in: CGRect(x: 499, y: 522, width: 26, height: 26))
    fill(350, 358, 85, 16, radius: 8, tone: 0x15675C)
    fill(647, 356, 28, 20, radius: 10, tone: 0x287E66)
    return context.makeImage()!
}

func lengthField(_ value: Int) -> Data {
    var length = UInt32(value).bigEndian
    return withUnsafeBytes(of: &length) { Data($0) }
}

// ICNS stores Retina and standard-size PNG representations in tagged records.
let representations = [
    ("icp4", 16), ("icp5", 32), ("icp6", 64), ("ic07", 128), ("ic08", 256),
    ("ic09", 512), ("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic14", 512), ("ic10", 1024)
]
var records = Data()
for (tag, pixels) in representations {
    let encoded = NSMutableData()
    let output = CGImageDestinationCreateWithData(encoded, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(output, icon(size: pixels), nil)
    precondition(CGImageDestinationFinalize(output), "Could not encode \(tag)")
    records.append(contentsOf: tag.utf8)
    records.append(lengthField(encoded.length + 8))
    records.append(encoded as Data)
}
var file = Data("icns".utf8)
file.append(lengthField(records.count + 8))
file.append(records)
try file.write(to: URL(fileURLWithPath: CommandLine.arguments[1]), options: .atomic)
