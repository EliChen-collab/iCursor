import SwiftUI
import UIKit

/// A real UIKit pointer-interaction test surface.
/// UIKit applies the shared vector silhouette only while the pointer is over this view.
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

        let interaction = UIPointerInteraction(delegate: context.coordinator)
        view.pointerInteraction = interaction
        view.addInteraction(interaction)
        return view
    }

    func updateUIView(_ uiView: PointerSurfaceView, context: Context) {
        context.coordinator.model = model
        // UIKit caches the active pointer style; refresh it when SwiftUI state changes.
        uiView.pointerInteraction?.invalidate()
        uiView.setNeedsLayout()
    }

    final class Coordinator: NSObject, UIPointerInteractionDelegate {
        var model: CursorModel

        init(model: CursorModel) {
            self.model = model
        }

        func pointerInteraction(_ interaction: UIPointerInteraction,
                                regionFor request: UIPointerRegionRequest,
                                defaultRegion: UIPointerRegion) -> UIPointerRegion? {
            UIPointerRegion(rect: interaction.view?.bounds ?? .zero,
                            identifier: "icursor.native.lab")
        }

        func pointerInteraction(_ interaction: UIPointerInteraction,
                                styleFor region: UIPointerRegion) -> UIPointerStyle? {
            // UIKit accepts vector geometry here, not bitmap, tint, shadow, or hotspot data.
            let nativeStyle: CursorStyle = model.selectedStyle == .custom
                ? .macOS : model.selectedStyle
            let path = CursorGeometry.uiBezierPath(
                style: nativeStyle,
                size: CGFloat(model.size)
            )
            return UIPointerStyle(shape: UIPointerShape.path(path))
        }
    }
}

final class PointerSurfaceView: UIView {
    var pointerInteraction: UIPointerInteraction?
    override var canBecomeFocused: Bool { true }
}
