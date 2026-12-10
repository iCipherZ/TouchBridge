import AppKit
import Foundation
import PencilKit

/// Persists synced drawings under ~/Documents/TouchBridge/Drawings.
enum DrawingStore {
    static var drawingsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Documents")
        let dir = docs.appendingPathComponent("TouchBridge/Drawings", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @discardableResult
    static func save(drawing: PKDrawing, revision: UInt64) throws -> URL {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let stamp = formatter.string(from: Date())
        let base = "drawing_\(stamp)_r\(revision)"

        let pkURL = drawingsDirectory.appendingPathComponent("\(base).pkdrawing")
        try drawing.dataRepresentation().write(to: pkURL, options: .atomic)

        let bounds = drawing.bounds.isNull || drawing.bounds.isEmpty
            ? CGRect(x: 0, y: 0, width: 1024, height: 768)
            : drawing.bounds.insetBy(dx: -24, dy: -24)
        let image = drawing.image(from: bounds, scale: 2.0)
        if let tiff = image.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            let pngURL = drawingsDirectory.appendingPathComponent("\(base).png")
            try png.write(to: pngURL, options: .atomic)
        }

        return pkURL
    }

    static func revealInFinder() {
        NSWorkspace.shared.open(drawingsDirectory)
    }
}
