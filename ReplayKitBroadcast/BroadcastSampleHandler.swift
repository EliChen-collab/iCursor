import ReplayKit
import Network
import CoreImage
import UIKit

/// Sends small JPEG previews of ReplayKit video frames to the containing app
/// over the device's loopback interface. No App Group container is required.
final class BroadcastSampleHandler: RPBroadcastSampleHandler {
    private let queue = DispatchQueue(label: "com.icursor.broadcast.sender")
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var connection: NWConnection?
    private var frameCounter: UInt64 = 0

    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        let connection = NWConnection(
            host: NWEndpoint.Host("127.0.0.1"),
            port: NWEndpoint.Port(rawValue: 45991)!,
            using: .udp
        )
        self.connection = connection
        connection.stateUpdateHandler = { [weak self] state in
            if case .failed(let error) = state {
                self?.finishBroadcastWithError(error)
            }
        }
        connection.start(queue: queue)
    }

    override func broadcastPaused() {}

    override func broadcastResumed() {}

    override func broadcastFinished() {
        connection?.cancel()
        connection = nil
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let connection else { return }

        frameCounter &+= 1
        // Limit the diagnostic stream to about 5 frames per second.
        guard frameCounter % 6 == 0 else { return }

        let image = CIImage(cvPixelBuffer: pixelBuffer)
        let sourceSize = image.extent.size
        guard sourceSize.width > 0, sourceSize.height > 0 else { return }

        let scale = min(1.0, min(320.0 / sourceSize.width, 320.0 / sourceSize.height))
        let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cgImage = ciContext.createCGImage(scaled, from: scaled.extent),
              let data = UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.35),
              data.count < 60_000 else { return }

        connection.send(content: data, completion: .contentProcessed { _ in })
    }
}
