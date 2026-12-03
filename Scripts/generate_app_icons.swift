#!/usr/bin/env swift
/// Regenerates `AppIcon.appiconset` from the suite master icon, then rebuilds `AppIcon-Debug`.
///
/// Run from the copyDeck repo root:
///   swift Scripts/generate_app_icons.swift
import AppKit
import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let masterCandidates = [
    root.appendingPathComponent("../icons/copydeck-icon.png"),
    root.appendingPathComponent("CopyDeck/Assets.xcassets/AppIcon.appiconset/icon_1024.png"),
]

guard let masterURL = masterCandidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
    fputs("Missing master icon (expected ../icons/copydeck-icon.png)\n", stderr)
    exit(1)
}

let catalog = root.appendingPathComponent("CopyDeck/Assets.xcassets/AppIcon.appiconset")
let sizes: [Int] = [16, 32, 64, 128, 256, 512, 1024]

/// macOS applies its own squircle mask — fill the full 1024 canvas so the dock doesn’t show a light “mat” in the corners.
func flattenedMaster(from image: NSImage) -> NSImage {
    let size = NSSize(width: 1024, height: 1024)
    let result = NSImage(size: size)
    result.lockFocus()
  NSColor(red: 20 / 255, green: 21 / 255, blue: 25 / 255, alpha: 1).setFill()
    NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
    image.draw(
        in: NSRect(origin: .zero, size: size),
        from: NSRect(origin: .zero, size: image.size),
        operation: .sourceOver,
        fraction: 1,
        respectFlipped: false,
        hints: nil
    )
    result.unlockFocus()
    return result
}

func pngData(from image: NSImage, pixelSize: Int) -> Data? {
    let size = NSSize(width: pixelSize, height: pixelSize)
    let scaled = NSImage(size: size)
    scaled.lockFocus()
    NSGraphicsContext.current?.imageInterpolation = .high
    image.draw(
        in: NSRect(origin: .zero, size: size),
        from: NSRect(origin: .zero, size: image.size),
        operation: .sourceOver,
        fraction: 1,
        respectFlipped: false,
        hints: nil
    )
    scaled.unlockFocus()
    guard let tiff = scaled.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff) else { return nil }
    return rep.representation(using: .png, properties: [:])
}

guard let raw = NSImage(contentsOf: masterURL) else {
    fputs("Could not load \(masterURL.path)\n", stderr)
    exit(1)
}
let master = flattenedMaster(from: raw)

for side in sizes {
    let dest = catalog.appendingPathComponent("icon_\(side).png")
    guard let data = pngData(from: master, pixelSize: side) else {
        fputs("Failed to encode \(side)px icon\n", stderr)
        exit(1)
    }
    try data.write(to: dest)
    print("Wrote \(dest.lastPathComponent)")
}

let debugScript = root.appendingPathComponent("Scripts/generate_debug_app_icons.swift")
let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/swift")
task.arguments = [debugScript.path]
task.currentDirectoryURL = root
try task.run()
task.waitUntilExit()
if task.terminationStatus != 0 {
    fputs("generate_debug_app_icons.swift failed\n", stderr)
    exit(task.terminationStatus)
}

print("Done — AppIcon + AppIcon-Debug")