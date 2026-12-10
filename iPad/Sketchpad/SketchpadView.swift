import PencilKit
import SwiftUI
import UIKit

/// Holds undo/clear/export/tool actions for the active PencilKit canvas.
@MainActor
final class SketchpadActions: ObservableObject {
    var undoHandler: (() -> Void)?
    var redoHandler: (() -> Void)?
    var clearHandler: (() -> Void)?
    var exportHandler: (() -> (Data, Int)?)?
    var applyToolHandler: ((SketchToolSelection, UIColor, CGFloat) -> Void)?

    func undo() { undoHandler?() }
    func redo() { redoHandler?() }
    func clear() { clearHandler?() }
    func exportDrawing() -> (Data, Int)? { exportHandler?() }
    func applyTool(_ selection: SketchToolSelection, color: UIColor, width: CGFloat) {
        applyToolHandler?(selection, color, width)
    }
}

/// PencilKit sketchpad that reports drawing changes for Mac sync.
struct SketchpadView: UIViewControllerRepresentable {
    @ObservedObject var actions: SketchpadActions
    @Binding var drawingData: Data
    var tool: SketchToolSelection
    var inkColor: UIColor
    var inkWidth: CGFloat
    var onDrawingChanged: (Data, Int) -> Void

    func makeUIViewController(context: Context) -> SketchpadViewController {
        let controller = SketchpadViewController()
        controller.onDrawingChanged = { drawing in
            let data = drawing.dataRepresentation()
            Task { @MainActor in
                drawingData = data
                onDrawingChanged(data, drawing.strokes.count)
            }
        }
        context.coordinator.bind(actions: actions, controller: controller)
        controller.applyTool(tool, color: inkColor, width: inkWidth)
        return controller
    }

    func updateUIViewController(_ controller: SketchpadViewController, context: Context) {
        controller.onDrawingChanged = { drawing in
            let data = drawing.dataRepresentation()
            Task { @MainActor in
                drawingData = data
                onDrawingChanged(data, drawing.strokes.count)
            }
        }
        context.coordinator.bind(actions: actions, controller: controller)
        controller.applyTool(tool, color: inkColor, width: inkWidth)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    @MainActor
    final class Coordinator {
        func bind(actions: SketchpadActions, controller: SketchpadViewController) {
            actions.undoHandler = { [weak controller] in controller?.undo() }
            actions.redoHandler = { [weak controller] in controller?.redo() }
            actions.clearHandler = { [weak controller] in controller?.clearDrawing() }
            actions.exportHandler = { [weak controller] in controller?.exportDrawing() }
            actions.applyToolHandler = { [weak controller] selection, color, width in
                controller?.applyTool(selection, color: color, width: width)
            }
        }
    }
}

final class SketchpadViewController: UIViewController, PKCanvasViewDelegate {
    var onDrawingChanged: ((PKDrawing) -> Void)?
    private let canvas = PKCanvasView()
    private var suppressChangeEvents = false
    private var lastAppliedToolKey: String = ""

    override func loadView() {
        view = UIView()
        view.backgroundColor = .white
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        canvas.translatesAutoresizingMaskIntoConstraints = false
        canvas.backgroundColor = .white
        canvas.isOpaque = true
        canvas.drawingPolicy = .anyInput
        canvas.delegate = self
        canvas.isScrollEnabled = false
        // Custom toolbar owns tools — keep the system PKToolPicker off so it
        // does not steal a large strip of the canvas.
        canvas.becomeFirstResponder()
        view.addSubview(canvas)

        NSLayoutConstraint.activate([
            canvas.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            canvas.topAnchor.constraint(equalTo: view.topAnchor),
            canvas.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        applyTool(.ink(.pen), color: .black, width: 8)
    }

    override var canBecomeFirstResponder: Bool { true }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        canvas.becomeFirstResponder()
    }

    func applyTool(_ selection: SketchToolSelection, color: UIColor, width: CGFloat) {
        let key = "\(selection)-\(color.hash)-\(width)"
        guard key != lastAppliedToolKey else { return }
        lastAppliedToolKey = key

        switch selection {
        case .ink(let kind):
            let clamped = max(1, min(width, kind == .brush ? 40 : 28))
            let effectiveWidth = kind == .brush ? clamped * 1.35 : clamped
            canvas.tool = PKInkingTool(kind.inkType, color: color, width: effectiveWidth)
        case .eraser:
            if #available(iOS 16.4, *) {
                canvas.tool = PKEraserTool(.bitmap, width: max(8, width * 1.5))
            } else {
                canvas.tool = PKEraserTool(.bitmap)
            }
        }
    }

    func clearDrawing() {
        suppressChangeEvents = true
        canvas.drawing = PKDrawing()
        suppressChangeEvents = false
        onDrawingChanged?(canvas.drawing)
    }

    func undo() { canvas.undoManager?.undo() }
    func redo() { canvas.undoManager?.redo() }

    func exportDrawing() -> (Data, Int) {
        (canvas.drawing.dataRepresentation(), canvas.drawing.strokes.count)
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        guard !suppressChangeEvents else { return }
        onDrawingChanged?(canvasView.drawing)
    }

    func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView) {
        onDrawingChanged?(canvasView.drawing)
    }
}
