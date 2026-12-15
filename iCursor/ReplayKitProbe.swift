import SwiftUI
import ReplayKit
import Network
import UIKit

@MainActor
final class ReplayKitProbeModel: ObservableObject {
    @Published var latestFrame: UIImage?
    @Published var frameCount = 0
    @Published var status = "Waiting for screen broadcast…"

    private var listener: NWListener?

    func startListening() {
        guard listener == nil else { return }
        do {
            let listener = try NWListener(using: .udp, on: NWEndpoint.Port(rawValue: 45991)!)
            listener.newConnectionHandler = { [weak self] connection in
                connection.start(queue: .main)
                Task { @MainActor in self?.receive(on: connection) }
            }
            listener.stateUpdateHandler = { [weak self] state in
                Task { @MainActor in
                    switch state {
                    case .ready: self?.status = "Receiver ready · start the broadcast below"
                    case .failed(let error): self?.status = "Receiver error: \(error.localizedDescription)"
                    default: break
                    }
                }
            }
            self.listener = listener
            listener.start(queue: .main)
        } catch {
            status = "Could not start receiver: \(error.localizedDescription)"
        }
    }

    private func receive(on connection: NWConnection) {
        connection.receiveMessage { [weak self] data, _, _, error in
            if let data, let image = UIImage(data: data) {
                Task { @MainActor in
                    self?.latestFrame = image
                    self?.frameCount += 1
                    self?.status = "Receiving screen frames · \(self?.frameCount ?? 0)"
                }
            } else if let error {
                Task { @MainActor in self?.status = "Stream error: \(error.localizedDescription)" }
            }
            if error == nil { Task { @MainActor in self?.receive(on: connection) } }
        }
    }
}

struct ReplayKitBroadcastPicker: UIViewRepresentable {
    let preferredExtension: String

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: .zero)
        picker.preferredExtension = preferredExtension
        picker.showsMicrophoneButton = false
        return picker
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {
        uiView.preferredExtension = preferredExtension
    }
}

struct ReplayKitProbePanel: View {
    @StateObject private var model = ReplayKitProbeModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("ReplayKit pointer-capture test")
                    .font(.title2.bold())
                Text("Start the system screen broadcast. This diagnostic page shows the frames received by iCursor. Move your Bluetooth mouse over another app and check whether its system pointer appears in the captured image.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    ReplayKitBroadcastPicker(preferredExtension: "com.icursor.app.broadcast")
                        .frame(width: 58, height: 58)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("System broadcast control").font(.headline)
                        Text("Tap the broadcast icon, select iCursor Capture, then start broadcasting.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))

                Label(model.status, systemImage: "dot.radiowaves.left.and.right")
                    .font(.footnote)

                if let frame = model.latestFrame {
                    Image(uiImage: frame)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(alignment: .bottomTrailing) {
                            Text("LIVE")
                                .font(.caption2.bold())
                                .padding(6)
                                .background(.ultraThinMaterial, in: Capsule())
                                .padding(8)
                        }
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                        .aspectRatio(16 / 9, contentMode: .fit)
                        .overlay {
                            Text("No frames received yet")
                                .foregroundStyle(.secondary)
                        }
                }

                Text("What this test proves")
                    .font(.headline)
                Text("If the pointer is visible in this live preview while you move it over another app, we can investigate automatic coordinate detection. If the pointer is absent from the captured frames, ReplayKit cannot be used as the tracking source.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text("Privacy: frames are sent only over the iPad's local loopback interface to this app. No cloud upload or App Groups container is used by this diagnostic.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle("Capture Test")
        .onAppear { model.startListening() }
    }
}
