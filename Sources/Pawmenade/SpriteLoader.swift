import AppKit
import ImageIO
import PawmenadeCore

/// Loads the pet's art for a pose, facing RIGHT. A missing file falls back to a built-in dog.
func loadFrames(_ pose: Pose, of pet: PetProfile) -> [CGImage] {
    let frames = loadStrip("\(pet.id)/\(pose.rawValue)")
    return frames.isEmpty ? placeholderFrames(pose) : frames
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
