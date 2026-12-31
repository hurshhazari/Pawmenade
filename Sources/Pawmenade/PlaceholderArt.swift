import AppKit
import PawmenadeCore

/// The built-in dog, used when a sprite sheet is missing.
func placeholderFrames(_ pose: Pose) -> [CGImage] {
    placeholderArt(pose).map(imageFromPixels)
}

private func placeholderArt(_ pose: Pose) -> [[String]] {
    let body = [
        "...........DBB..",
        "...........DBKB.",
        ".B.........DBBBK",
        ".BB.......BBBWW.",
        "..BBBBBBBBBBB...",
        "..BBBBBBBBBBB...",
        "..BBBBBBBBBBB...",
        "..BBBWWWWBBB....",
    ]
    switch pose {
    case .walk:
        return [
            body + ["..BB.....BB.....", ".BB.......BB....", ".W.........W...."],
            body + ["..BBB...BBB.....", "..B.B...B.B.....", "..W.W...W.W....."],
            body + ["...BB....BB.....", "...BB....BB.....", "...WW....WW....."],
            body + ["..BBB...BBB.....", "..B.B...B.B.....", "..W.W...W.W....."],
        ]
    case .sit, .happy:
        let top = [
            "........DBB.....",
            "........DBKB....",
            "........DBBBK...",
            ".......BBBWW....",
            "......BBBBB.....",
            ".....BBBBWW.....",
            "....BBBBBWW.....",
            "...BBBBBBBB.....",
        ]
        return [
            top + ["...BBBBBB.B.....", "BB.BBBBBB.B.....", ".BBBBBBWW.WW...."],
            top + ["B..BBBBBB.B.....", "BB.BBBBBB.B.....", ".BBBBBBWW.WW...."],
        ]
    case .sleep:
        return [
            ["....BBBBBB......", "..BBBBBBBBBDBB..", ".BBBBBBBBBBDBKB.", ".BBBBBBBBBBDBBBK", ".BBBBWWWWBWWWWW."],
            ["..BBBBBBBBBDBB..", ".BBBBBBBBBBDBKB.", ".BBBBBBBBBBDBBBK", ".BBBBWWWWBWWWWW."],
        ]
    }
}

private func imageFromPixels(_ rows: [String]) -> CGImage {
    let side = 16
    let palette: [Character: NSColor] = [
        "B": NSColor(srgbRed: 0.80, green: 0.54, blue: 0.29, alpha: 1),
        "D": NSColor(srgbRed: 0.45, green: 0.27, blue: 0.15, alpha: 1),
        "W": NSColor(srgbRed: 0.98, green: 0.91, blue: 0.79, alpha: 1),
        "K": NSColor(srgbRed: 0.12, green: 0.09, blue: 0.09, alpha: 1),
    ]
    let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    for (rowIndex, row) in rows.enumerated() {
        for (x, pixel) in row.enumerated() {
            guard let color = palette[pixel] else { continue }
            context.setFillColor(color.cgColor)
            context.fill(CGRect(x: x, y: rows.count - 1 - rowIndex, width: 1, height: 1))
        }
    }
    return context.makeImage()!
}
