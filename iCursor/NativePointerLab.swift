import SwiftUI
import UIKit

/// An in-app pointer test surface. UIKit still owns the real system pointer;
/// the colored vector layer is a visual companion drawn inside this view.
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

        // On iPadOS, UIHoverGestureRecognizer reports mouse/trackpad movement
        // while the pointer is over this app-owned view.
        let hover = UIHoverGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleHover(_:))
        )
        hover.cancelsTouchesInView = false
        view.addGestureRecognizer(hover)
        context.coordinator.surfaceView = view
        return view
    }

    func updateUIView(_ uiView: PointerSurfaceView, context: Context) {
        context.coordinator.model = model
        uiView.updateOverlayAppearance(model: model)
        // UIKit caches the active pointer style; refresh it when SwiftUI state changes.
        uiView.pointerInteraction?.invalidate()
        uiView.setNeedsLayout()
    }

    final class Coordinator: NSObject, UIPointerInteractionDelegate {
        var model: CursorModel
        weak var surfaceView: PointerSurfaceView?

        init(model: CursorModel) {
            self.model = model
        }

        @objc func handleHover(_ recognizer: UIHoverGestureRecognizer) {
            guard let view = recognizer.view as? PointerSurfaceView else { return }
            switch recognizer.state {
            case .began, .changed:
                view.showColoredCursor(
                    at: recognizer.location(in: view),
                    model: model
                )
            case .ended, .cancelled, .failed:
                view.hideColoredCursor()
            default:
                break
            }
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

    private let coloredCursorLayer = CAShapeLayer()
    private var lastPointerLocation: CGPoint?
    private var overlayVisible = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        coloredCursorLayer.fillRule = .nonZero
        coloredCursorLayer.lineJoin = .round
        coloredCursorLayer.lineCap = .round
        coloredCursorLayer.lineWidth = 2.5
        coloredCursorLayer.opacity = 1
        coloredCursorLayer.isHidden = true
        layer.addSublayer(coloredCursorLayer)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        coloredCursorLayer.fillRule = .nonZero
        coloredCursorLayer.lineJoin = .round
        coloredCursorLayer.lineCap = .round
        coloredCursorLayer.lineWidth = 2.5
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
        // The pointer tip is positioned at the hardware pointer location.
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
