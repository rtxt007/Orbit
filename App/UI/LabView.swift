import SwiftUI
import OrbitCore

struct LabView: View {
    @Bindable var store: OrbitStore
    @Bindable private var probe = BackgroundProbe.shared
    @State private var collectingComputerReport = false
    @State private var computerReport: URL?
    @State private var computerReportError: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Eyebrow(text: "Know what’s real")
                        Text("The local lab.").font(.system(.largeTitle, design: .serif))
                        Text("Measure this phone before making promises.").foregroundStyle(OrbitTheme.secondary)
                    }.padding(.vertical, 10)
                }.listRowBackground(Color.clear)
                Section("Available in this build") {
                    capability("Native local files", value: "Implemented", symbol: "folder")
                    capability("Controller & approval loop", value: "Implemented", symbol: "arrow.trianglehead.2.clockwise.rotate.90")
                    capability("Apple on-device text model", value: store.appleAvailable ? "Available on this phone" : "Not ready on this phone", symbol: "apple.intelligence")
                    Text("Apple’s model is an optional text-only comparison baseline. Its weights are not open source. Device execution and task quality still need testing.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                }
                Section("Computer & vision") {
                    capability("Local Linux desktop", value: EmbeddedComputerHost.shared.isBundled ? EmbeddedComputerHost.shared.status : "Runtime not installed", symbol: "desktopcomputer")
                    capability("Native MLX vision model", value: OpenModelFactory.isCompiled ? (OpenModelFactory.isInstalled ? "Local folder present · verification on load" : "Copy a verified model folder") : "Build the open-model profile", symbol: "eye")
                    Text("The local desktop control adapter is experimental. There is no remote runtime and no embedded browser standing in for Linux.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                    Button(collectingComputerReport ? "Collecting computer report…" : "Save computer report", systemImage: "doc.text.magnifyingglass") {
                        collectingComputerReport = true
                        computerReportError = nil
                        Task {
                            defer { collectingComputerReport = false }
                            do { computerReport = try await EmbeddedComputerHost.shared.saveDiagnostics() }
                            catch { computerReportError = error.localizedDescription }
                        }
                    }.disabled(!EmbeddedComputerHost.shared.ready || store.isActive || collectingComputerReport)
                    if collectingComputerReport { ProgressView().accessibilityLabel("Collecting local computer diagnostics") }
                    if let computerReportError { Text(computerReportError).font(.footnote).foregroundStyle(.red) }
                    if let computerReport { ShareLink("Share computer report", item: computerReport) }
                    Text("Reads display size, process names, memory and startup logs from the local guest, then saves a report on this phone. Run it while the agent is idle.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                }
                Section("Home Screen experiment") {
                    Text("Run a 120-batch CPU check, then return to the Home Screen. The log records completed work and app state. This does not test a VM or background GPU inference.").font(.subheadline)
                    Toggle("Debugger attached · tester report", isOn: $probe.debuggerAttached).disabled(probe.running)
                    Text(probe.status).font(.subheadline).accessibilityLabel("Background check: \(probe.status)")
                    if probe.running { ProgressView(value: Double(probe.completed), total: 120); Button("Stop check") { probe.stop() } }
                    else { Button("Start background CPU check") { probe.submit() } }
                    ShareLink("Export probe log", item: probe.logURL)
                    Text("iOS can interrupt this work. Force-closing ends it. Test again without a debugger before drawing conclusions.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                }
                Section("Run evidence") {
                    if store.snapshot.events.isEmpty { Text("No run recorded yet.").foregroundStyle(OrbitTheme.secondary) }
                    ForEach(store.snapshot.events.suffix(50)) { event in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(event.message).font(.subheadline)
                            HStack {
                                Text(event.date, style: .time)
                                if let ms = event.latencyMS { Text("\(ms, specifier: "%.0f") ms").monospacedDigit() }
                            }.font(.caption).foregroundStyle(OrbitTheme.secondary)
                        }.padding(.vertical, 5)
                    }
                    ShareLink("Export local checkpoint", item: store.checkpointURL)
                    ShareLink("Export resource metrics", item: NativeTelemetry.shared.url)
                    ShareLink("Export model metrics", item: URL.documentsDirectory.appendingPathComponent("Orbit/model-metrics.jsonl"))
                    ShareLink("Export computer boot log", item: URL.documentsDirectory.appendingPathComponent("Orbit/Computer/boot.log"))
                    Text("Exports can contain your goal, file contents and approved preferences. Share them only when you choose.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                }
            }.scrollContentBackground(.hidden).background(OrbitTheme.page).foregroundStyle(OrbitTheme.ink)
                .navigationTitle("Lab").navigationBarTitleDisplayMode(.inline).toolbar { Button("Done") { dismiss() } }
        }
    }
    private func capability(_ title: String, value: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).frame(width: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) { Text(title).font(.subheadline.weight(.medium)); Text(value).font(.caption).foregroundStyle(OrbitTheme.secondary) }
        }.padding(.vertical, 5)
    }
}
