import PencilKit
import SwiftUI
import UIKit

/// Drawing tools exposed in the sketch toolbar.
enum SketchInkKind: String, CaseIterable, Identifiable {
    case pen
    case pencil
    case marker
    case brush

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pen: return "Pen"
        case .pencil: return "Pencil"
        case .marker: return "Marker"
        case .brush: return "Brush"
        }
    }

    var systemImage: String {
        switch self {
        case .pen: return "pencil.tip"
        case .pencil: return "pencil"
        case .marker: return "highlighter"
        case .brush: return "paintbrush.pointed"
        }
    }

    var inkType: PKInkingTool.InkType {
        switch self {
        case .pen: return .pen
        case .pencil: return .pencil
        case .marker, .brush: return .marker
        }
    }
}

enum SketchToolSelection: Equatable {
    case ink(SketchInkKind)
    case eraser
}

struct SketchColorSwatch: Identifiable, Equatable {
    let id: String
    let color: Color
    let uiColor: UIColor

    static let presets: [SketchColorSwatch] = [
        .init(id: "black", color: .black, uiColor: .black),
        .init(id: "gray", color: .gray, uiColor: .darkGray),
        .init(id: "red", color: .red, uiColor: .systemRed),
        .init(id: "orange", color: .orange, uiColor: .systemOrange),
        .init(id: "blue", color: .blue, uiColor: .systemBlue),
        .init(id: "green", color: .green, uiColor: .systemGreen),
        .init(id: "purple", color: .purple, uiColor: .systemPurple)
    ]
}
