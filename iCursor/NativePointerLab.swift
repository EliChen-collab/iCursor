import SwiftUI
import UIKit

/// An in-app pointer test surface. The native iPadOS pointer is hidden only
/// inside this view so the colored simulation is the single visible cursor.
struct NativePointerLab: UIViewRepresentable {
    @ObservedObject var model: CursorModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> PointerSurfaceView {
        let view = PointerSurfaceView()
        view.backgroundColor = UIColor.secondarySystemBackground
        view.layer.cornerRadius = 18
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.separator.cgColor
        view.clipsToBounds = true
        view.isUserInteractionEnabled = true
        view.accessibilityLabel = "Colored pointer simulation test area"

        let interaction = UIPointerInteraction(delegate: context.coordinator)
        view.pointerInteraction = interaction
        view.addInteraction(interaction)

        return view
    }

    func updateUIView(_ uiView: PointerSurfaceView, context: Context) {
        context.coordinator.model = model
        uiView.updateOverlayAppearance(model: model)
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
            guard let view = interaction.view as? PointerSurfaceView else {
                return nil
            }

            // UIKit asks for the region as the pointing device moves, including
            // while its button is held. Use this event stream instead of
            // UIHoverGestureRecognizer, which is intended for hover-only input.
            view.showColoredCursor(at: request.location, model: model)

            return UIPointerRegion(rect: view.bounds,
                                   identifier: "icursor.native.lab")
        }

        func pointerInteraction(_ interaction: UIPointerInteraction,
                                willExit region: UIPointerRegion,
                                animator: UIPointerInteractionAnimating) {
            (interaction.view as? PointerSurfaceView)?.hideColoredCursor()
        }

        func pointerInteraction(_ interaction: UIPointerInteraction,
                                styleFor region: UIPointerRegion) -> UIPointerStyle? {
            // Hide the system-rendered cursor within the test pad. The app's
            // colored overlay is the only visible pointer in this region.
            UIPointerStyle.hidden()
        }
    }
}

final class PointerSurfaceView: UIView {
    var pointerInteraction: UIPointerInteraction?

    private let coloredCursorLayer = CAShapeLayer()
    private var lastPointerLocation: CGPoint?
    private var overlayVisible = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureCursorLayer()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureCursorLayer()
    }

    private func configureCursorLayer() {
        coloredCursorLayer.fillRule = .nonZero
        coloredCursorLayer.lineJoin = .round
        coloredCursorLayer.lineCap = .round
        coloredCursorLayer.lineWidth = 2.5
        coloredCursorLayer.opacity = 1
        coloredCursorLayer.isHidden = true
        layer.addSublayer(coloredCursorLayer)
    }

    override var canBecomeFocused: Bool { true }

    func showColoredCursor(at point: CGPoint, model: CursorModel) {
        lastPointerLocation = point
        overlayVisible = true
        applyOverlayAppearance(model: model)
        coloredCursorLayer.isHidden = false
    }

    func hideColoredCursor() {
        overlayVisible = false
        lastPointerLocation = nil
        coloredCursorLayer.isHidden = true
    }

    func updateOverlayAppearance(model: CursorModel) {
        guard overlayVisible else { return }
        applyOverlayAppearance(model: model)
    }

    private func applyOverlayAppearance(model: CursorModel) {
        guard let point = lastPointerLocation else { return }
        let size = max(CGFloat(model.size), 16)
        let style: CursorStyle = model.selectedStyle == .custom
            ? .macOS : model.selectedStyle
        let path = CursorGeometry.uiBezierPath(style: style, size: size)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        coloredCursorLayer.frame = CGRect(
            x: point.x - size * (1 / 32),
            y: point.y - size * (1 / 32),
            width: size,
            height: size
        )
        coloredCursorLayer.path = path.cgPath
        let tint = UIColor(model.color)
        coloredCursorLayer.fillColor = tint.withAlphaComponent(0.22).cgColor
        coloredCursorLayer.strokeColor = tint.cgColor
        coloredCursorLayer.isHidden = false
        CATransaction.commit()
    }
}
