import SwiftUI
import UIKit

/// A real UIKit pointer-interaction test surface.
/// The custom pointer is active only while the pointer is over this view.
struct NativePointerLab: UIViewRepresentable {
    @ObservedObject var model: CursorModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> PointerSurfaceView {
        let view = PointerSurfaceView()
        view.backgroundColor = UIColor.secondarySystemBackground
        view.layer.cornerRadius = 18
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.separator.cgColor
        view.isUserInteractionEnabled = true
        view.accessibilityLabel = "Native pointer test area"
        view.addInteraction(UIPointerInteraction(delegate: context.coordinator))
        return view
    }

    func updateUIView(_ uiView: PointerSurfaceView, context: Context) {
        context.coordinator.model = model
        uiView.setNeedsLayout()
    }

    final class Coordinator: NSObject, UIPointerInteractionDelegate {
        var model: CursorModel
        init(model: CursorModel) { self.model = model }

        func pointerInteraction(_ interaction: UIPointerInteraction,
                                regionFor request: UIPointerRegionRequest,
                                defaultRegion: UIPointerRegion) -> UIPointerRegion? {
            UIPointerRegion(rect: interaction.view?.bounds ?? .zero, identifier: "icursor.native.lab")
        }

        func pointerInteraction(_ interaction: UIPointerInteraction,
                                styleFor region: UIPointerRegion) -> UIPointerStyle? {
            guard let view = interaction.view else { return nil }
            let rect = view.bounds.insetBy(dx: 8, dy: 8)
            guard rect.width > 0, rect.height > 0 else { return nil }
            let path = makePath(in: rect, style: model.selectedStyle)
            return UIPointerStyle(shape: UIPointerShape.path(path))
        }

        private func makePath(in rect: CGRect, style: CursorStyle) -> UIBezierPath {
            let w = rect.width
            let h = rect.height
            let p = UIBezierPath()
            // UIKit path-based pointer shape: a vector shape, not a bitmap.
            switch style {
            case .windows:
                p.move(to: CGPoint(x: rect.minX, y: rect.minY))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.78, y: rect.minY + h * 0.62))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.49, y: rect.minY + h * 0.66))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.64, y: rect.minY + h * 0.96))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.48, y: rect.minY + h))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.34, y: rect.minY + h * 0.70))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.12, y: rect.minY + h * 0.91))
                p.close()
            case .classic:
                p.move(to: CGPoint(x: rect.minX + w * 0.5, y: rect.minY))
                p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.5))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.5, y: rect.maxY))
                p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.5))
                p.close()
            case .custom, .macOS:
                p.move(to: CGPoint(x: rect.minX, y: rect.minY))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.78, y: rect.minY + h * 0.68))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.48, y: rect.minY + h * 0.65))
                p.addLine(to: CGPoint(x: rect.minX + w * 0.34, y: rect.maxY))
                p.close()
            }
            return p
        }
    }
}

private final class PointerSurfaceView: UIView {
    override var canBecomeFocused: Bool { true }
}
