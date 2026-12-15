import SwiftUI
import AVKit
import UIKit

/// Experimental PiP overlay. This can display a cursor outside iCursor,
/// but public APIs do not provide another app's live Bluetooth pointer position.
@MainActor
final class PiPCursorManager: NSObject, ObservableObject, AVPictureInPictureControllerDelegate {
    @Published private(set) var status = "Preparing PiP…"
    @Published private(set) var isSupported = AVPictureInPictureController.isPictureInPictureSupported()

    private weak var sourceView: UIView?
    private var contentController: PiPCursorContentController?
    private var pictureInPictureController: AVPictureInPictureController?

    func configure(sourceView: UIView) {
        guard pictureInPictureController == nil else { return }
        self.sourceView = sourceView

        guard isSupported else {
            status = "Picture in Picture is not supported on this device"
            return
        }

        let content = PiPCursorContentController()
        content.preferredContentSize = CGSize(width: 96, height: 96)
        content.view.backgroundColor = .clear
        content.view.isOpaque = false
        contentController = content

        let source = AVPictureInPictureController.ContentSource(
            activeVideoCallSourceView: sourceView,
            contentViewController: content
        )
        let controller = AVPictureInPictureController(contentSource: source)
        controller.delegate = self
        controller.canStartPictureInPictureAutomaticallyFromInline = false
        pictureInPictureController = controller
        status = "Ready · start PiP to test the floating cursor"
    }

    func start(model: CursorModel) {
        guard let controller = pictureInPictureController else {
            status = "PiP is still preparing. Try again in a moment."
            return
        }
        contentController?.update(model: model)
        guard controller.isPictureInPicturePossible else {
            status = "PiP is not currently available"
            return
        }
        controller.startPictureInPicture()
    }

    func stop() {
        pictureInPictureController?.stopPictureInPicture()
    }

    func update(model: CursorModel) {
        contentController?.update(model: model)
    }

    func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        status = "PiP active · visible above other apps"
    }

    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController,
                                    failedToStartPictureInPictureWithError error: Error) {
        status = "PiP failed: \(error.localizedDescription)"
    }

    func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        status = "PiP stopped"
    }
}

final class PiPCursorContentController: AVPictureInPictureVideoCallViewController {
    private let cursorLayer = CAShapeLayer()
    private var cursorSize: CGFloat = 34
    private var cursorColor: UIColor = .systemBlue
    private var cursorStyle: CursorStyle = .macOS
    private var cursorShadow = true

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.clipsToBounds = false
        cursorLayer.fillRule = .nonZero
        cursorLayer.lineJoin = .round
        cursorLayer.lineCap = .round
        view.layer.addSublayer(cursorLayer)
        renderCursor()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        renderCursor()
    }

    func update(model: CursorModel) {
        cursorSize = CGFloat(model.size)
        cursorColor = UIColor(model.color)
        cursorStyle = model.selectedStyle == .custom ? .macOS : model.selectedStyle
        cursorShadow = model.shadowEnabled
        renderCursor()
    }

    private func renderCursor() {
        let side = min(view.bounds.width, view.bounds.height)
        guard side > 0 else { return }
        let drawnSize = min(max(cursorSize, 16), side - 8)
        let path = CursorGeometry.uiBezierPath(style: cursorStyle, size: drawnSize)
        cursorLayer.frame = CGRect(
            x: (view.bounds.width - drawnSize) / 2,
            y: (view.bounds.height - drawnSize) / 2,
            width: drawnSize,
            height: drawnSize
        )
        cursorLayer.path = path.cgPath
        cursorLayer.fillColor = cursorColor.withAlphaComponent(0.20).cgColor
        cursorLayer.strokeColor = cursorColor.cgColor
        cursorLayer.lineWidth = 2.5
        cursorLayer.shadowColor = UIColor.black.cgColor
        cursorLayer.shadowOpacity = cursorShadow ? 0.3 : 0
        cursorLayer.shadowRadius = 4
        cursorLayer.shadowOffset = CGSize(width: 1, height: 2)
    }
}

private struct PiPSourceAnchor: UIViewRepresentable {
    let manager: PiPCursorManager

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        DispatchQueue.main.async {
            manager.configure(sourceView: view)
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            manager.configure(sourceView: uiView)
        }
    }
}

struct PiPCursorPanel: View {
    @ObservedObject var model: CursorModel
    @StateObject private var manager = PiPCursorManager()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Experimental floating cursor", systemImage: "pip")
                        .font(.headline)
                    Text("Start the native iOS Picture in Picture window, then switch to another app. This tests whether the custom cursor artwork can remain visible outside iCursor.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    CursorPreview(model: model)
                        .frame(width: 72, height: 72)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Current cursor theme").font(.subheadline.weight(.semibold))
                        Text("The PiP window renders this selected vector style and color.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))

                Button {
                    manager.start(model: model)
                } label: {
                    Label("Start floating cursor (PiP)", systemImage: "pip.enter")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!manager.isSupported)

                Button(role: .destructive) {
                    manager.stop()
                } label: {
                    Label("Stop PiP", systemImage: "pip.exit")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Label(manager.status, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Divider()

                Text("Important limitations")
                    .font(.headline)
                Text("• PiP may display a small floating cursor layer above other apps, subject to iPadOS behavior and system controls.")
                Text("• This does not replace or hide the real system pointer.")
                Text("• Public APIs do not expose another app's live Bluetooth mouse coordinates, so this first experiment shows a stationary cursor. Live global tracking is not implemented.")
                Text("• Transparency and the final PiP size are controlled partly by iPadOS and must be verified on the device.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .overlay(alignment: .topLeading) {
            PiPSourceAnchor(manager: manager)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
        }
        .onChange(of: model.size) { _ in manager.update(model: model) }
        .onChange(of: model.color) { _ in manager.update(model: model) }
        .onChange(of: model.selectedStyle) { _ in manager.update(model: model) }
        .onChange(of: model.shadowEnabled) { _ in manager.update(model: model) }
        .navigationTitle("Floating PiP")
    }
}
