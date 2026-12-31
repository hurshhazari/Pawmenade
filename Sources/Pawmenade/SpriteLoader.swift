import AppKit
import ImageIO
import PawmenadeCore

/// Loads the pet's art for every pose, facing RIGHT, with its accessories drawn on.
/// A missing pose falls back to a built-in dog, and a missing accessory is left out.
func loadFrames(of pet: PetProfile, wearing accessories: [String]) -> [Pose: [CGImage]] {
    let layers = accessories.map { loadStrip("\(pet.id)/wear/\($0)") }
    var frames: [Pose: [CGImage]] = [:]
    var start = 0
    for pose in Pose.allCases {
        let art = loadStrip("\(pet.id)/\(pose.rawValue)")
        frames[pose] = art.isEmpty ? placeholderFrames(pose) : art.enumerated().map { number, frame in
            guard number < pose.frameCount else { return frame }
            return stack([frame] + layers.compactMap { $0.indices.contains(start + number) ? $0[start + number] : nil })
        }
        start += pose.frameCount
    }
    return frames
}

/// Draws images on top of each other, at the size of the first.
private func stack(_ images: [CGImage]) -> CGImage {
    let base = images[0]
    guard images.count > 1,
          let context = CGContext(data: nil, width: base.width, height: base.height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return base }
    context.interpolationQuality = .none
    for image in images { context.draw(image, in: CGRect(x: 0, y: 0, width: base.width, height: base.height)) }
    return context.makeImage() ?? base
}

/// Loads a horizontal strip of square frames from the sprites folder. Empty if the file is missing.
func loadStrip(_ name: String) -> [CGImage] {
    guard let url = Bundle.main.resourceURL?.appendingPathComponent("sprites/\(name).png"),
          let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return [] }
    let side = sheet.height
    return (0..<max(1, sheet.width / side)).compactMap {
        sheet.cropping(to: CGRect(x: $0 * side, y: 0, width: side, height: side))
    }
}

/// Combines icon.png and icon@2x.png, so that macOS picks the sharp one for each display.
func loadMenuBarIcon(of pet: PetProfile) -> NSImage? {
    let size = NSSize(width: 18, height: 18)
    let icon = NSImage(size: size)
    for name in ["icon", "icon@2x"] {
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("sprites/\(pet.id)/\(name).png"),
              let image = NSImageRep(contentsOf: url) else { return nil }
        image.size = size
        icon.addRepresentation(image)
    }
    icon.isTemplate = false   // keep the colours
    return icon
}
