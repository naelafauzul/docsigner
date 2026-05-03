import SwiftUI
import PencilKit
import UIKit

// MARK: - SignatureCanvas

struct SignatureCanvas: UIViewRepresentable {

    @Binding var canvasView: PKCanvasView
    var onDrawingChanged: ((Bool) -> Void)?

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput
        canvasView.tool = PKInkingTool(.pen, color: .label, width: 3)
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.delegate = context.coordinator
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onDrawingChanged: onDrawingChanged)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var onDrawingChanged: ((Bool) -> Void)?

        init(onDrawingChanged: ((Bool) -> Void)?) {
            self.onDrawingChanged = onDrawingChanged
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            onDrawingChanged?(!canvasView.drawing.strokes.isEmpty)
        }
    }
}

// MARK: - Snapshot helper

extension PKCanvasView {
    func snapshotPNG() -> Data? {
        let renderer = UIGraphicsImageRenderer(bounds: bounds)
        let image = renderer.image { _ in
            drawHierarchy(in: bounds, afterScreenUpdates: true)
        }
        return image.pngData()
    }
}

// MARK: - CanvasToolbar

struct CanvasToolbar: View {

    let canvasView: PKCanvasView
    let onClear: () -> Void
    let onSave: () -> Void
    var saveDisabled: Bool = false

    var body: some View {
        HStack(spacing: .spacing4) {
            Button {
                canvasView.undoManager?.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Undo")

            Button {
                canvasView.undoManager?.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Redo")

            Button(role: .destructive, action: onClear) {
                Image(systemName: "arrow.counterclockwise")
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Clear canvas")

            Spacer()

            Button(action: onSave) {
                Label("Save", systemImage: "checkmark")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, .spacing4)
                    .padding(.vertical, 10)
                    .background(saveDisabled ? Color.gray : Color.accentBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(saveDisabled)
            .accessibilityLabel("Save signature")
           
        }
        .padding(.horizontal, .spacing4)
        .padding(.vertical, .spacing3)
    }
}

