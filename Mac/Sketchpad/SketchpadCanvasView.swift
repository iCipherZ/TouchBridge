import AppKit
import PencilKit
import SwiftUI

/// Displays a synced `PKDrawing` as a scaled image (PKCanvasView is not available in native AppKit).
struct SketchpadCanvasView: NSViewRepresentable {
    var drawingData: Data?

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.backgroundColor = .white

        let imageView = NSImageView()
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.imageAlignment = .alignCenter
        imageView.wantsLayer = true
        imageView.layer?.backgroundColor = NSColor.white.cgColor
        scroll.documentView = imageView
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let imageView = scroll.documentView as? NSImageView else { return }

        guard let drawingData,
              let drawing = try? PKDrawing(data: drawingData) else {
            imageView.image = nil
            return
        }

        let bounds = drawing.bounds.isNull || drawing.bounds.isEmpty
            ? CGRect(x: 0, y: 0, width: 1024, height: 768)
            : drawing.bounds.insetBy(dx: -32, dy: -32)
        let image = drawing.image(from: bounds, scale: 2.0)
        imageView.image = image
        imageView.frame = CGRect(origin: .zero, size: image.size)
    }
}
