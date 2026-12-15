import SwiftUI

struct CursorPreview: View {
    @ObservedObject var model: CursorModel
    var styleOverride: CursorStyle? = nil

    private var style: CursorStyle { styleOverride ?? model.selectedStyle }

    var body: some View {
        Group {
            if style == .custom, let image = model.importedImage {
                AnimatedCursorImage(image: image)
                    .frame(width: model.size, height: model.size)
            } else {
                cursorShape
                    .frame(width: model.size, height: model.size)
            }
        }
        .foregroundStyle(model.color)
        .shadow(color: model.shadowEnabled ? .black.opacity(0.28) : .clear,
                radius: 3, x: 1, y: 2)
        .accessibilityLabel("\(style.rawValue) cursor preview")
    }

    @ViewBuilder
    private var cursorShape: some View {
        switch style {
        case .macOS:
            Image(systemName: "arrow.up.left")
                .font(.system(size: model.size * 0.88, weight: .regular))
                .rotationEffect(.degrees(0))
        case .windows:
            Image(systemName: "arrow.up.left")
                .font(.system(size: model.size * 0.92, weight: .black))
                .overlay {
                    Image(systemName: "arrow.up.left")
                        .font(.system(size: model.size * 0.92, weight: .black))
                        .foregroundStyle(.white.opacity(0.85))
                        .offset(x: 1, y: 1)
                }
        case .classic:
            Image(systemName: "cursorarrow")
                .font(.system(size: model.size * 0.88, weight: .medium))
        case .custom:
            Image(systemName: "photo")
                .font(.system(size: model.size * 0.72))
        }
    }
}


private struct AnimatedCursorImage: UIViewRepresentable {
    let image: UIImage

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFit
        view.clipsToBounds = false
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        if let frames = image.images, frames.count > 1 {
            view.stopAnimating()
            view.animationImages = frames
            view.animationDuration = image.duration
            view.animationRepeatCount = 0
            view.image = nil
            view.startAnimating()
        } else {
            view.stopAnimating()
            view.animationImages = nil
            view.image = image
        }
    }
}
