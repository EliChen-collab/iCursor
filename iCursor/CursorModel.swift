import SwiftUI
import Combine
import UIKit
import ImageIO

@MainActor
final class CursorModel: ObservableObject {
    @Published var size: Double = 34
    @Published var color: Color = .primary
    @Published var shadowEnabled = true
    @Published var selectedStyle = CursorStyle.macOS
    @Published var importedImage: UIImage?
    @Published var importedName: String?
    @Published var hotspotX: Double = 2
    @Published var hotspotY: Double = 2
    @Published var status = "Preview only"

    var isAnimatedImport: Bool { (importedImage?.images?.count ?? 0) > 1 }

    func importImage(data: Data, name: String) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            status = "Unsupported image"
            return
        }
        let count = CGImageSourceGetCount(source)
        if count > 1 {
            var frames: [UIImage] = []
            var totalDuration: TimeInterval = 0
            for index in 0..<count {
                guard let cgImage = CGImageSourceCreateImageAtIndex(source, index, nil) else { continue }
                let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
                let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
                let unclamped = gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double
                let delay = gif?[kCGImagePropertyGIFDelayTime] as? Double
                totalDuration += max(unclamped ?? delay ?? 0.1, 0.02)
                frames.append(UIImage(cgImage: cgImage))
            }
            importedImage = frames.count > 1
                ? UIImage.animatedImage(with: frames, duration: max(totalDuration, 0.1))
                : frames.first
        } else if let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            importedImage = UIImage(cgImage: cgImage)
        } else {
            importedImage = nil
        }
        guard importedImage != nil else {
            status = "Could not decode image"
            return
        }
        importedName = name
        selectedStyle = .custom
        status = isAnimatedImport ? "Animated GIF loaded" : "Image loaded"
    }

    func reset() {
        size = 34
        color = .primary
        shadowEnabled = true
        selectedStyle = .macOS
        importedImage = nil
        importedName = nil
        hotspotX = 2
        hotspotY = 2
        status = "Preview only"
    }
}

enum CursorStyle: String, CaseIterable, Identifiable {
    case macOS = "macOS"
    case windows = "Windows"
    case classic = "Classic"
    case custom = "Custom image"

    var id: String { rawValue }
}
