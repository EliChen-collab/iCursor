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
    private var clickIsDown = false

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
        coloredCursorLayer.shadowColor = UIColor.black.cgColor
        coloredCursorLayer.shadowOpacity = 0.28
        coloredCursorLayer.shadowRadius = 5
        coloredCursorLayer.shadowOffset = CGSize(width: 0, height: 3)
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
        clickIsDown = false
        coloredCursorLayer.removeAnimation(forKey: "icursor.click")
        coloredCursorLayer.transform = CATransform3DIdentity
        coloredCursorLayer.isHidden = true
    }

    // Track indirect-pointer clicks separately from pointer movement so the
    // cursor keeps following UIPointerInteraction while the button is held.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        handlePointerTouches(touches, pressed: true)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        handlePointerTouches(touches, pressed: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        handlePointerTouches(touches, pressed: false)
    }

    private func handlePointerTouches(_ touches: Set<UITouch>, pressed: Bool) {
        guard let touch = touches.first(where: { $0.type == .indirectPointer }) else {
            return
        }
        lastPointerLocation = touch.location(in: self)
        overlayVisible = true
        coloredCursorLayer.isHidden = false
        setClickPressed(pressed)
    }

    private func setClickPressed(_ pressed: Bool) {
        guard clickIsDown != pressed else { return }
        clickIsDown = pressed

        let targetScale: CGFloat = pressed ? 0.82 : 1.0
        let animation = CABasicAnimation(keyPath: "transform.scale")
        animation.fromValue = (coloredCursorLayer.presentation()?.value(forKeyPath: "transform.scale") as? CGFloat)
            ?? (pressed ? 1.0 : 0.82)
        animation.toValue = targetScale
        animation.duration = pressed ? 0.09 : 0.18
        animation.timingFunction = CAMediaTimingFunction(name: pressed ? .easeOut : .easeInEaseOut)
        coloredCursorLayer.transform = CATransform3DMakeScale(targetScale, targetScale, 1)
        coloredCursorLayer.add(animation, forKey: "icursor.click")
        coloredCursorLayer.shadowOpacity = pressed ? 0.42 : 0.28
        coloredCursorLayer.shadowRadius = pressed ? 7 : 5
        coloredCursorLayer.shadowOffset = CGSize(width: 0, height: pressed ? 4 : 3)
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
        coloredCursorLayer.shadowPath = path.cgPath
        let tint = UIColor(model.color)
        coloredCursorLayer.fillColor = tint.withAlphaComponent(0.22).cgColor
        coloredCursorLayer.strokeColor = tint.cgColor
        coloredCursorLayer.isHidden = false
        CATransaction.commit()
    }
}
