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
            guard let view = recognizer.view as? PointerSurfaceView,
                  !view.isPointerPressed else { return }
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
    private(set) var isPointerPressed = false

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

    // With UIApplicationSupportsIndirectInputEvents enabled, iPadOS delivers
    // mouse-button presses as indirect-pointer touches. Freeze the last hover
    // position from mouse-down until mouse-up.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        guard let pointerTouch = touches.first(where: { $0.type == .indirectPointer }) else {
            return
        }
        isPointerPressed = true
        if lastPointerLocation == nil {
            showColoredCursor(at: pointerTouch.location(in: self), model: currentModelFallback)
        }
    }

    // The hover recognizer may continue emitting movement while the button is
    // held; Coordinator ignores those updates while isPointerPressed is true.
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesMoved(touches, with: event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        finishPointerPress(using: touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        finishPointerPress(using: touches)
    }

    // A lightweight fallback is used only if a press arrives before the first
    // hover callback. Normal rendering always uses the latest observed model.
    private var currentModelFallback: CursorModel {
        CursorModel()
    }

    private func finishPointerPress(using touches: Set<UITouch>) {
        guard let pointerTouch = touches.first(where: { $0.type == .indirectPointer }) else {
            return
        }
        isPointerPressed = false
        let point = pointerTouch.location(in: self)
        if bounds.contains(point) {
            lastPointerLocation = point
            overlayVisible = true
            // The next hover update will refresh appearance with the live model.
            coloredCursorLayer.isHidden = false
            positionCursorLayer(at: point)
        } else {
            hideColoredCursor()
        }
    }

    private func applyOverlayAppearance(model: CursorModel) {
        guard let point = lastPointerLocation else { return }
        let size = max(CGFloat(model.size), 16)
        let style: CursorStyle = model.selectedStyle == .custom
            ? .macOS : model.selectedStyle
        let path = CursorGeometry.uiBezierPath(style: style, size: size)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        positionCursorLayer(at: point, size: size)
        coloredCursorLayer.path = path.cgPath
        let tint = UIColor(model.color)
        coloredCursorLayer.fillColor = tint.withAlphaComponent(0.22).cgColor
        coloredCursorLayer.strokeColor = tint.cgColor
        coloredCursorLayer.isHidden = false
        CATransaction.commit()
    }

    private func positionCursorLayer(at point: CGPoint, size: CGFloat? = nil) {
        let cursorSize = size ?? max(coloredCursorLayer.bounds.width, 16)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        coloredCursorLayer.frame = CGRect(
            x: point.x - cursorSize * (1 / 32),
            y: point.y - cursorSize * (1 / 32),
            width: cursorSize,
            height: cursorSize
        )
        CATransaction.commit()
    }
}
