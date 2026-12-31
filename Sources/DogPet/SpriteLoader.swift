import AppKit
import DogPetCore
import ImageIO

/// Loads walk.png, sit.png or sleep.png from the app's sprites folder. Each is a
/// horizontal strip of square frames, with the dog facing RIGHT. Missing files
/// fall back to a built-in dog.
func loadFrames(_ pose: Pose) -> [CGImage] {
    if let url = Bundle.main.resourceURL?.appendingPathComponent("sprites/\(pose.rawValue).png"),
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
