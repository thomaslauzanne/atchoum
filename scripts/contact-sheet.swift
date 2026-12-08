// Assemble the portfolio screenshots into a single presentation image.
// Usage: swift scripts/contact-sheet.swift Portfolio Portfolio/atchoum-planche.png
import AppKit

let arguments = CommandLine.arguments
let folder = URL(fileURLWithPath: arguments[1])
let output = URL(fileURLWithPath: arguments[2])

let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
    .filter { $0.pathExtension == "png" && $0.lastPathComponent.first?.isNumber == true }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
let images = files.compactMap(NSImage.init(contentsOf:))
guard let first = images.first else { fatalError("No screenshots in \(folder.path)") }

let shotHeight = 900.0
let shotWidth = shotHeight * first.size.width / first.size.height
let gap = 48.0, margin = 96.0, titleHeight = 160.0
let width = margin * 2 + Double(images.count) * shotWidth + Double(images.count - 1) * gap
let height = margin * 2 + titleHeight + shotHeight

let canvas = NSImage(size: NSSize(width: width, height: height))
canvas.lockFocus()
NSGradient(colors: [NSColor(srgbRed: 0.11, green: 0.07, blue: 0.10, alpha: 1),
                    NSColor(srgbRed: 0.24, green: 0.10, blue: 0.12, alpha: 1)])!
    .draw(in: NSRect(x: 0, y: 0, width: width, height: height), angle: -90)

let title = NSAttributedString(string: "Atchoum", attributes: [
    .font: NSFont.systemFont(ofSize: 72, weight: .bold), .foregroundColor: NSColor.white,
])
title.draw(at: NSPoint(x: margin, y: height - margin - 80))
let subtitle = NSAttributedString(string: "Le pollen, prévu comme la météo · SwiftUI · iOS 26 Liquid Glass", attributes: [
    .font: NSFont.systemFont(ofSize: 30, weight: .regular), .foregroundColor: NSColor(white: 1, alpha: 0.6),
])
subtitle.draw(at: NSPoint(x: margin, y: height - margin - 130))

for (index, image) in images.enumerated() {
    let rect = NSRect(x: margin + Double(index) * (shotWidth + gap), y: margin, width: shotWidth, height: shotHeight)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(white: 0, alpha: 0.5)
    shadow.shadowBlurRadius = 30
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.set()
    NSBezierPath(roundedRect: rect, xRadius: 44, yRadius: 44).addClip()
    image.draw(in: rect)
    NSGraphicsContext.restoreGraphicsState()
}
canvas.unlockFocus()

let bitmap = NSBitmapImageRep(cgImage: canvas.cgImage(forProposedRect: nil, context: nil, hints: nil)!)
try bitmap.representation(using: .png, properties: [:])!.write(to: output)
print("✓ \(output.path)")
