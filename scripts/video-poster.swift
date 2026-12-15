// Make a clickable README thumbnail for the demo video: a frame with a play button on top.
// Usage: swift scripts/video-poster.swift <video.mp4 seconds | image.png 0> <output.png>
//   e.g. swift scripts/video-poster.swift Portfolio/02-aujourdhui.png 0 Portfolio/atchoum-demo-poster.png
import AppKit
import AVFoundation

let arguments = CommandLine.arguments
let source = URL(fileURLWithPath: arguments[1])

/// The background: a still image as is, or a video frame at the given second.
func backgroundImage() async throws -> CGImage {
    if ["png", "jpg", "jpeg"].contains(source.pathExtension.lowercased()) {
        return NSImage(contentsOf: source)!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
    }
    let generator = AVAssetImageGenerator(asset: AVURLAsset(url: source))
    generator.appliesPreferredTrackTransform = true
    generator.maximumSize = CGSize(width: 600, height: 900)
    return try await generator.image(at: CMTime(seconds: Double(arguments[2]) ?? 4, preferredTimescale: 600)).image
}
let frame = try await backgroundImage()

let size = NSSize(width: frame.width, height: frame.height)
let poster = NSImage(size: size)
poster.lockFocus()
NSImage(cgImage: frame, size: size).draw(in: NSRect(origin: .zero, size: size))

// Dark veil, then a frosted circle with a play triangle.
NSColor(white: 0, alpha: 0.25).setFill()
NSRect(origin: .zero, size: size).fill()
let diameter = min(size.width, size.height) * 0.28
let circle = NSRect(x: (size.width - diameter) / 2, y: (size.height - diameter) / 2, width: diameter, height: diameter)
NSColor(white: 1, alpha: 0.85).setFill()
NSBezierPath(ovalIn: circle).fill()
let triangle = NSBezierPath()
let side = diameter * 0.38
triangle.move(to: NSPoint(x: circle.midX - side * 0.35, y: circle.midY - side / 2))
triangle.line(to: NSPoint(x: circle.midX - side * 0.35, y: circle.midY + side / 2))
triangle.line(to: NSPoint(x: circle.midX + side * 0.55, y: circle.midY))
triangle.close()
NSColor(srgbRed: 0.88, green: 0.40, blue: 0.17, alpha: 1).setFill()
triangle.fill()
poster.unlockFocus()

let bitmap = NSBitmapImageRep(cgImage: poster.cgImage(forProposedRect: nil, context: nil, hints: nil)!)
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: arguments[3]))
print("✓ \(arguments[3])")
