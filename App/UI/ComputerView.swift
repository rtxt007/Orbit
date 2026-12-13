import SwiftUI
import UIKit
import OrbitCore

struct ComputerView: View {
    var store: OrbitStore
    @Bindable private var host = EmbeddedComputerHost.shared
    @State private var showFiles = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Eyebrow(text: "Entirely on your side")
                Text("A place to work.\nNot just a window.").font(.system(.largeTitle, design: .serif)).accessibilityAddTraits(.isHeader)
                Text("Its own desktop, browser, files, and terminal. Built to live alongside the agent.").foregroundStyle(OrbitTheme.secondary).lineSpacing(4)
                if host.started { DesktopSurface(store: store) } else { ComputerCard() }
                if host.isBundled && !host.started {
                    Button("Boot local Linux computer", systemImage: "power") { host.boot() }.buttonStyle(OrbitPrimaryStyle())
                }
                Text(host.status).font(.footnote).foregroundStyle(OrbitTheme.secondary)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    feature("Linux desktop", symbol: "desktopcomputer", status: "Integration pending")
                    feature("Browser", symbol: "globe", status: "Runs inside Linux")
                    feature("Local files", symbol: "folder", status: "Native file check ready")
                    feature("Terminal", symbol: "terminal", status: "Guest bridge pending")
                }
                Text("The computer runs inside this app. No remote computer is connected. The current experiment pauses the agent and guest CPU when you leave the app.").font(.subheadline).foregroundStyle(OrbitTheme.secondary).lineSpacing(4)
                if !host.started { Button("Take over · desktop unavailable", systemImage: "hand.point.up.left") {}.buttonStyle(.bordered).controlSize(.large).disabled(true) }
                Button("Open diagnostic files", systemImage: "folder") { showFiles = true }.buttonStyle(.bordered).controlSize(.large)
                if store.isActive { Button("Pause agent", systemImage: "pause") { Task { await store.pause(takeover: true) } }.buttonStyle(.bordered) }
            }.padding(24).frame(maxWidth: 640).frame(maxWidth: .infinity)
        }.background(OrbitTheme.page).foregroundStyle(OrbitTheme.ink).navigationTitle("Computer").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showFiles) { LocalFilesView(directory: store.filesURL) }
    }
    private func feature(_ title: String, symbol: String, status: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: symbol).font(.title2).accessibilityHidden(true)
            Text(title).font(.subheadline.weight(.medium))
            Text(status).font(.caption).foregroundStyle(OrbitTheme.secondary)
        }.padding(16).frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .background(OrbitTheme.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(OrbitTheme.line, lineWidth: 1))
    }
}

private struct DesktopSurface: View {
    @Bindable var store: OrbitStore
    @Bindable private var host = EmbeddedComputerHost.shared
    @State private var takeover = false
    @State private var input = ""
    @State private var x = 0.5
    @State private var y = 0.5
    @State private var sending = false
    @State private var error: String?
    private var canControl: Bool {
        takeover && [.idle, .paused, .takeover, .finished, .failed].contains(store.snapshot.phase) && store.snapshot.inFlight == nil && !sending
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            StatusPill(title: takeover ? "You’re in control" : "Agent computer", symbol: takeover ? "hand.point.up.left" : "desktopcomputer")
            if let bytes = host.frame, let image = UIImage(data: bytes) {
                GeometryReader { geometry in
                    Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
                        .contentShape(Rectangle())
                        .gesture(SpatialTapGesture().onEnded { value in
                            guard canControl else { return }
                            send(ToolAction(kind: .click, x: min(1, max(0, value.location.x / geometry.size.width)), y: min(1, max(0, value.location.y / geometry.size.height))))
                        })
                }.aspectRatio(image.size.width / image.size.height, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel("Live local Linux computer. Use the controls below for accessible input.")
            } else { ProgressView("Waiting for the local display…").frame(maxWidth: .infinity, minHeight: 180) }
            if let error { Text(error).font(.footnote).foregroundStyle(.red) }
            if takeover {
                Text("Tap the image to click, or use these controls.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                if store.snapshot.inFlight != nil { Text("Waiting for the dispatched action to return before manual input.").font(.footnote).foregroundStyle(OrbitTheme.secondary) }
                Slider(value: $x).accessibilityLabel("Pointer horizontal position")
                Slider(value: $y).accessibilityLabel("Pointer vertical position")
                Button("Click at \(Int(x*100))%, \(Int(y*100))%") { send(ToolAction(kind: .click, x: x, y: y)) }.buttonStyle(.bordered).disabled(!canControl)
                TextField("Type on the computer", text: $input, axis: .vertical).textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
                HStack {
                    Button("Type text") { send(ToolAction(kind: .type, value: input)); input = "" }
                    Button("Enter") { send(ToolAction(kind: .type, value: "\n")) }
                }.buttonStyle(.bordered).disabled(!canControl)
                HStack {
                    Button("Scroll up") { send(ToolAction(kind: .scroll, value: "up", x: x, y: y)) }
                    Button("Scroll down") { send(ToolAction(kind: .scroll, value: "down", x: x, y: y)) }
                }.buttonStyle(.bordered).disabled(!canControl)
                Button("Return control to agent") { takeover = false; if !store.snapshot.goal.isEmpty && [.paused, .takeover].contains(store.snapshot.phase) { store.resume() } }.buttonStyle(.bordered).disabled(store.commandBusy)
            } else {
                Button("Take over", systemImage: "hand.point.up.left") {
                    Task { if !store.snapshot.goal.isEmpty { await store.pause(takeover: true) }; takeover = true }
                }.buttonStyle(.bordered).disabled(!host.ready)
            }
        }.task {
            while !Task.isCancelled {
                // Agent observations feed frames while it is running. Only poll during manual/idle periods.
                if !store.isActive && !store.commandBusy && !sending { await host.refreshFrame() }
                try? await Task.sleep(for: .milliseconds(750))
            }
        }
    }
    private func send(_ action: ToolAction) {
        guard canControl, let computer = host.computer else { return }
        sending = true
        Task {
            defer { sending = false }
            do { _ = try await computer.execute(action); await host.refreshFrame() }
            catch { self.error = error.localizedDescription }
        }
    }
}

struct LocalFilesView: View {
    let directory: URL
    @State private var files: [URL] = []
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                if let error { Text(error).foregroundStyle(.red) }
                if files.isEmpty { ContentUnavailableView("No files yet", systemImage: "folder", description: Text("Run the local file check to create your first file.")) }
                ForEach(files, id: \.path) { url in
                    NavigationLink(url.lastPathComponent) {
                        ScrollView { Text((try? String(contentsOf: url, encoding: .utf8)) ?? "This file cannot be displayed as text.").font(.body.monospaced()).textSelection(.enabled).padding(24) }
                            .navigationTitle(url.lastPathComponent).toolbar { ShareLink(item: url) }
                    }
                }
            }.navigationTitle("Local files").toolbar { Button("Done") { dismiss() } }
                .task {
                    do {
                        if FileManager.default.fileExists(atPath: directory.path) {
                            files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey]).filter { url in
                                let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
                                return values.isRegularFile == true && (values.fileSize ?? 0) <= 65_536
                            }.sorted { $0.lastPathComponent < $1.lastPathComponent }
                        }
                    } catch { self.error = error.localizedDescription }
                }
        }
    }
}
