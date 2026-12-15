import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ContentView: View {
    @StateObject private var model = CursorModel()
    @State private var showImporter = false

    var body: some View {
        TabView {
            NavigationView {
                ScrollView {
                    VStack(spacing: 16) {
                        previewCard
                        styleSection
                        appearanceSection
                        hotspotSection
                        systemStatusSection
                    }
                    .padding()
                }
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationTitle("iCursor")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Reset") { model.reset() }
                    }
                }
            }
            .tabItem { Label("Cursor", systemImage: "cursorarrow") }

            NavigationView {
                List {
                    Section("Your cursor library") {
                        Button {
                            showImporter = true
                        } label: {
                            Label("Import image (PNG, JPEG, GIF)", systemImage: "photo.badge.plus")
                        }
                        if let name = model.importedName {
                            LabeledContent("Selected file", value: name)
                        }
                        Text("PNG and JPEG are shown as still images. Animated GIFs are decoded and played in the preview. The colored Pointer Lab simulation uses the selected built-in vector shape.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Section("Built-in styles") {
                        ForEach(CursorStyle.allCases) { style in
                            HStack {
                                Text(style.rawValue)
                                Spacer()
                                if model.selectedStyle == style {
                                    Image(systemName: "checkmark").foregroundColor(.accentColor)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { model.selectedStyle = style }
                        }
                    }
                }
                .navigationTitle("Library")
            }
            .tabItem { Label("Library", systemImage: "square.stack") }

            NavigationView {
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Move your Bluetooth mouse over the test pad.")
                                .font(.headline)
                            Text("The native pointer is hidden inside this test pad, leaving only the colored simulation visible. Hold the mouse button and move: the simulated pointer should continue tracking smoothly while pressed and after release. This is limited to this app and test pad.")
                                .font(.footnote).foregroundStyle(.secondary)
                            NativePointerLab(model: model)
                                .frame(height: 220)
                            Label("Single colored pointer · tracks while pressed", systemImage: "cursorarrow.motionlines")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                        appearanceSection
                    }
                    .padding()
                }
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationTitle("Pointer Lab")
            }
            .tabItem { Label("Pointer Lab", systemImage: "cursorarrow.rays") }

            NavigationView {
                PiPCursorPanel(model: model)
            }
            .tabItem { Label("Floating PiP", systemImage: "pip") }

            NavigationView {
                ReplayKitProbePanel()
            }
            .tabItem { Label("Capture Test", systemImage: "record.circle") }

            NavigationView {
                List {
                    Section("Application") {
                        LabeledContent("Version", value: "0.8 ReplayKit experiment")
                        LabeledContent("Bundle ID", value: "com.icursor.app")
                        LabeledContent("Minimum iOS", value: "16.0")
                    }
                    Section("Permissions") {
                        LabeledContent("App Groups", value: "Not used · loopback transport")
                        LabeledContent("Jailbreak", value: "Not required")
                        LabeledContent("Screen broadcast", value: "User-started ReplayKit extension")
                    }
                    Section("Important limitation") {
                        Text("iCursor is a cursor theme editor and in-app pointer test. iPadOS does not expose a public API for changing the system-wide pointer from an ordinary third-party app. The colored simulation only follows the pointer while it is over the Pointer Lab test pad.")
                        Text("UIKit's native pointer styling is also scoped to Pointer Lab. The test pad hides the system-rendered pointer only within its own region and draws a colored in-app simulation instead. This does not change the pointer in other apps.")
                    }
                }
                .navigationTitle("Settings")
            }
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.png, .jpeg, .gif, .image],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let didAccess = url.startAccessingSecurityScopedResource()
                defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
                do {
                    let data = try Data(contentsOf: url)
                    model.importImage(data: data, name: url.lastPathComponent)
                } catch {
                    model.status = "Could not read file"
                }
            case .failure:
                model.status = "Import cancelled or failed"
            }
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("LIVE PREVIEW").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                Spacer()
                Text(model.status).font(.caption2).foregroundStyle(.secondary)
            }
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(LinearGradient(
                        colors: [Color.white, Color(red: 0.91, green: 0.94, blue: 0.98)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                VStack(spacing: 12) {
                    Text("iPad pointer preview")
                        .font(.headline)
                        .foregroundStyle(.black.opacity(0.65))
                    CursorPreview(model: model)
                        .frame(height: 72)
                    Text("Preview only · does not change the system cursor")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .frame(height: 174)
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 22))
    }

    private var styleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Cursor style", detail: "Choose a starting design")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(CursorStyle.allCases) { style in
                    Button {
                        model.selectedStyle = style
                    } label: {
                        VStack(spacing: 8) {
                            CursorPreview(model: model, styleOverride: style).frame(height: 44)
                            Text(style.rawValue).font(.subheadline.weight(.medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            model.selectedStyle == style ? Color.accentColor.opacity(0.12) :
                                Color(uiColor: .secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(model.selectedStyle == style ? Color.accentColor : .clear, lineWidth: 1.2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20))
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader("Appearance", detail: "Tune the preview and colored Pointer Lab layer")
            VStack(alignment: .leading, spacing: 6) {
                HStack { Text("Size"); Spacer(); Text("\(Int(model.size)) pt").foregroundStyle(.secondary) }
                Slider(value: $model.size, in: 16...88, step: 1)
            }
            ColorPicker("Cursor color", selection: $model.color, supportsOpacity: false)
            Toggle("Drop shadow (preview only)", isOn: $model.shadowEnabled)
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20))
    }

    private var hotspotSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Hotspot", detail: "The click point in the cursor image")
            HStack {
                Text("Horizontal")
                Slider(value: $model.hotspotX, in: 0...20, step: 1)
                Text("\(Int(model.hotspotX))").monospacedDigit().foregroundStyle(.secondary)
            }
            HStack {
                Text("Vertical")
                Slider(value: $model.hotspotY, in: 0...20, step: 1)
                Text("\(Int(model.hotspotY))").monospacedDigit().foregroundStyle(.secondary)
            }
            Text("Hotspot values control the image preview alignment only. The Pointer Lab simulation uses the top-left tip of the selected vector shape.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20))
    }

    private var systemStatusSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("System integration", detail: "Current capability")
            Label("System-wide pointer replacement is not available",
                  systemImage: "info.circle.fill")
                .font(.subheadline)
                .foregroundStyle(.orange)
            Text("The app uses public UIKit pointer interactions, AVKit Picture in Picture, and an optional user-started ReplayKit broadcast diagnostic. It does not request App Groups or jailbreak access.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20))
    }

    private func sectionHeader(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.headline)
            Text(detail).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
