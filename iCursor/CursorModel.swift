import SwiftUI
import Combine
import UIKit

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
