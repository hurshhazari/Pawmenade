import AppKit
import ImageIO
import PawmenadeCore

/// Loads walk.png, sit.png or sleep.png from the pet's sprites folder. Each is a
/// horizontal strip of square frames, with the pet facing RIGHT. Missing files
/// fall back to a built-in dog.
func loadFrames(_ pose: Pose, of pet: PetProfile) -> [CGImage] {
    if let url = Bundle.main.resourceURL?.appendingPathComponent("sprites/\(pet.id)/\(pose.rawValue).png"),
       let source = CGImageSourceCreateWithURL(url as CFURL, nil),
       let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil) {
        let side = sheet.height
        let frames = (0..<max(1, sheet.width / side)).compactMap {
            sheet.cropping(to: CGRect(x: $0 * side, y: 0, width: side, height: side))
        }
        if !frames.isEmpty { return frames }
    }
    return placeholderFrames(pose)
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
