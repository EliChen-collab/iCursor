import SwiftUI
import UIKit

/// Shared vector geometry for the SwiftUI preview and UIKit Pointer Lab.
enum CursorGeometry {
    static let canvasSize: CGFloat = 32

    private static func basePath(for style: CursorStyle) -> CGPath {
        let path = CGMutablePath()
        switch style {
        case .windows:
            path.move(to: CGPoint(x: 1, y: 1))
            path.addLine(to: CGPoint(x: 1, y: 30))
            path.addLine(to: CGPoint(x: 8, y: 23))
            path.addLine(to: CGPoint(x: 13, y: 31))
            path.addLine(to: CGPoint(x: 17, y: 29))
            path.addLine(to: CGPoint(x: 12, y: 20))
            path.addLine(to: CGPoint(x: 25, y: 20))
            path.closeSubpath()
        case .classic:
            path.move(to: CGPoint(x: 1, y: 1))
            path.addLine(to: CGPoint(x: 1, y: 30))
            path.addLine(to: CGPoint(x: 9, y: 22))
            path.addLine(to: CGPoint(x: 14, y: 31))
            path.addLine(to: CGPoint(x: 18, y: 29))
            path.addLine(to: CGPoint(x: 13, y: 20))
            path.addLine(to: CGPoint(x: 26, y: 20))
            path.closeSubpath()
        case .macOS, .custom:
            path.move(to: CGPoint(x: 1, y: 1))
            path.addLine(to: CGPoint(x: 1, y: 29))
            path.addLine(to: CGPoint(x: 8, y: 22))
            path.addLine(to: CGPoint(x: 13, y: 31))
            path.addLine(to: CGPoint(x: 16, y: 29))
            path.addLine(to: CGPoint(x: 11, y: 20))
            path.addLine(to: CGPoint(x: 24, y: 20))
            path.closeSubpath()
        }
        return path
    }

    static func swiftUIPath(style: CursorStyle, in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / canvasSize
        var transform = CGAffineTransform(
            translationX: rect.midX - canvasSize * scale / 2,
            y: rect.midY - canvasSize * scale / 2
        )
        transform = transform.scaledBy(x: scale, y: scale)
        let base = basePath(for: style)
        return Path(base.copy(using: &transform) ?? base)
    }

    static func uiBezierPath(style: CursorStyle, size: CGFloat) -> UIBezierPath {
        let scale = max(size, 1) / canvasSize
        var transform = CGAffineTransform(scaleX: scale, y: scale)
        let base = basePath(for: style)
        return UIBezierPath(cgPath: base.copy(using: &transform) ?? base)
    }
}

struct CursorVectorShape: Shape {
    let style: CursorStyle

    func path(in rect: CGRect) -> Path {
        CursorGeometry.swiftUIPath(style: style, in: rect)
    }
}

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
                CursorVectorShape(style: style)
                    .fill(model.color)
                    .frame(width: model.size, height: model.size)
            }
        }
        .shadow(color: model.shadowEnabled ? .black.opacity(0.28) : .clear,
                radius: 3, x: 1, y: 2)
        .accessibilityLabel("\(style.rawValue) cursor preview")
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
