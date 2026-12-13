import SwiftUI
import OrbitCore

private enum OrbitTab: String { case workspace, computer, library }
private enum OrbitSheet: String, Identifiable { case lab, approval; var id: String { rawValue } }

struct OrbitRootView: View {
    @Bindable var store: OrbitStore
    @State private var tab: OrbitTab = .workspace
    @State private var sheet: OrbitSheet?
    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                workspace
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) { HStack(spacing: 8) { OrbitGlyph(); Text("orbit").font(.title2.weight(.semibold)).tracking(-1) }.foregroundStyle(OrbitTheme.ink) }
                        ToolbarItem(placement: .topBarTrailing) { Button { sheet = .lab } label: { Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44) }.accessibilityLabel("Open model and background lab") }
                    }
            }.tabItem { Label("Workspace", systemImage: "square.grid.2x2") }.tag(OrbitTab.workspace)
            NavigationStack { ComputerView(store: store) }.tabItem { Label("Computer", systemImage: "desktopcomputer") }.tag(OrbitTab.computer)
            NavigationStack { LibraryView(store: store) }.tabItem { Label("Memory", systemImage: "square.stack") }.tag(OrbitTab.library)
        }
        .tint(OrbitTheme.accent)
        .sheet(item: $sheet) { route in
            switch route {
            case .lab: LabView(store: store)
            case .approval: ApprovalView(store: store)
            }
        }
        .onChange(of: store.snapshot.pending?.action.id) { _, pending in if pending != nil { sheet = .approval } }
        .alert("Couldn’t continue", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("OK") { store.error = nil }
        } message: { Text(store.error ?? "") }
    }
    private var workspace: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack { Eyebrow(text: "A computer of its own"); Spacer(); Text("01 / LAB").font(.caption.monospaced()).foregroundStyle(OrbitTheme.secondary) }
                Text("Small world.\nBig possibilities.")
                    .font(.system(.largeTitle, design: .serif).weight(.regular))
                    .tracking(-0.7).foregroundStyle(OrbitTheme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("An agent, a computer, and a little room to get things done. All on your iPhone.")
                    .font(.body).foregroundStyle(OrbitTheme.secondary).lineSpacing(4)
                Button { tab = .computer } label: { ComputerCard() }.buttonStyle(.plain)
                    .accessibilityLabel("Your computer. Not installed. Open computer setup.")
                if store.snapshot.phase != .idle { runCard }
                composer
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "internaldrive").font(.body)
                    Text("Early prototype · Your files stay on this device. The full Linux computer is still being connected.")
                        .font(.footnote).lineSpacing(3)
                }.foregroundStyle(OrbitTheme.secondary)
                if store.isDesignPreview { Text("DESIGN PREVIEW · Example content").font(.caption.bold()).foregroundStyle(OrbitTheme.accent) }
            }.padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 32).frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
        }
        .background(OrbitTheme.page)
        .toolbarBackground(OrbitTheme.page, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
    private var composer: some View {
        Panel {
            VStack(alignment: .leading, spacing: 16) {
                HStack { Text("Let’s begin.").font(.title2.weight(.medium)); Spacer(); Image(systemName: "sparkle").foregroundStyle(OrbitTheme.accent) }
                Picker("Model for a new goal", selection: $store.modelChoice) { ForEach(ModelChoice.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.menu).disabled(store.isActive || store.commandBusy)
                Picker("Computer for a new goal", selection: $store.computerChoice) { ForEach(ComputerChoice.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.menu).disabled(store.isActive || store.commandBusy)
                if store.modelChoice == .diagnostic {
                    Text("First, try saving and reopening a file. This checks real local tools and approvals, without AI.")
                        .font(.subheadline).foregroundStyle(OrbitTheme.secondary).lineSpacing(3)
                } else {
                    TextField("What would you like to do?", text: $store.goal, axis: .vertical)
                        .lineLimit(3...6).font(.body).padding(14)
                        .background(OrbitTheme.page, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(OrbitTheme.secondary, lineWidth: 1))
                        .accessibilityLabel("Goal for your local files")
                    Text(store.modelChoice == .apple ? "Text files only in this build. Apple’s local model is a comparison baseline; it cannot see a desktop." : "Native open-model inference. A verified local model folder is required. Desktop tasks become available after the computer boots.")
                        .font(.footnote).foregroundStyle(OrbitTheme.secondary)
                }
                Button { store.start() } label: {
                    HStack { Text(store.commandBusy ? "Working locally…" : store.modelChoice == .diagnostic ? "Try the local file check" : store.computerChoice == .desktop ? "Start on my computer" : "Start with local files"); Spacer(); Image(systemName: "arrow.up.right") }
                        .padding(.horizontal, 18)
                }.buttonStyle(OrbitPrimaryStyle()).disabled(store.isActive || store.commandBusy || store.snapshot.inFlight != nil || store.loading)
            }
        }
    }
    private var runCard: some View {
        Panel {
            VStack(alignment: .leading, spacing: 14) {
                HStack { StatusPill(title: store.snapshot.phase.label, symbol: store.snapshot.phase.symbol); Spacer(); Text("\(store.snapshot.steps) actions").font(.caption.monospaced()).foregroundStyle(OrbitTheme.secondary) }
                Text(store.snapshot.goal).font(.headline)
                Text("This run: \(store.runModelLabel)").font(.caption).foregroundStyle(OrbitTheme.secondary)
                Text(store.snapshot.message).font(.subheadline).foregroundStyle(OrbitTheme.secondary).lineSpacing(3)
                if store.snapshot.phase == .awaitingApproval {
                    Button("Review next action") { sheet = .approval }.buttonStyle(.bordered)
                } else if [.paused, .takeover].contains(store.snapshot.phase), store.snapshot.inFlight == nil {
                    Button("Resume with a fresh look") { store.resume() }.buttonStyle(.bordered).disabled(store.commandBusy)
                } else if store.snapshot.inFlight != nil {
                    Text("An action may still be in progress. Inspect the files before acknowledging it.").font(.footnote)
                    Button("I’ve inspected the result") { Task { await store.resolve() } }.buttonStyle(.bordered).disabled(store.commandBusy)
                }
                if store.isActive { Button("Pause agent", systemImage: "pause") { Task { await store.pause() } }.buttonStyle(.bordered) }
            }
        }.foregroundStyle(OrbitTheme.ink)
    }
}

struct ComputerCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                Label("YOUR COMPUTER", systemImage: "desktopcomputer").font(.caption.weight(.semibold)).tracking(1)
                Spacer()
                Image(systemName: "arrow.up.right").font(.body)
            }.foregroundStyle(OrbitTheme.consoleText)
            HStack(alignment: .center, spacing: 22) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.35), lineWidth: 1).frame(width: 80, height: 60)
                    Image(systemName: "asterisk").font(.system(size: 33, weight: .ultraLight)).foregroundStyle(Color(red: 1, green: 0.45, blue: 0.23))
                    Rectangle().fill(.white.opacity(0.35)).frame(width: 25, height: 1).offset(y: 37)
                    Rectangle().fill(.white.opacity(0.35)).frame(width: 1, height: 7).offset(y: 33)
                }.frame(width: 90, height: 90).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 7) {
                    Text("A space of its own.").font(.system(.title3, design: .serif))
                    Text("Linux desktop\nNot installed yet").font(.subheadline).foregroundStyle(OrbitTheme.consoleText.opacity(0.75)).lineSpacing(3)
                }.foregroundStyle(OrbitTheme.consoleText)
            }
            HStack(spacing: 8) {
                ForEach(["Browser", "Files", "Terminal"], id: \.self) { name in
                    Text(name).font(.caption).padding(.horizontal, 12).padding(.vertical, 7)
                        .background(.white.opacity(0.08), in: Capsule())
                }
            }.foregroundStyle(OrbitTheme.consoleText)
        }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
            .background(OrbitTheme.console, in: RoundedRectangle(cornerRadius: 28))
    }
}

extension RunPhase {
    var label: String {
        switch self {
        case .idle: "Ready"
        case .observing: "Looking"
        case .thinking: "Thinking"
        case .awaitingApproval: "Needs your approval"
        case .executing: "Working"
        case .checking: "Checking"
        case .paused: "Paused"
        case .takeover: "You’re in control"
        case .finished: "Complete"
        case .failed: "Needs attention"
        case .uncertain: "Check before resuming"
        }
    }
    var symbol: String {
        switch self {
        case .awaitingApproval: "hand.raised"
        case .paused, .takeover: "pause.circle"
        case .finished: "checkmark.circle"
        case .failed, .uncertain: "exclamationmark.circle"
        default: "circle.dotted"
        }
    }
}

#Preview("Fresh workspace") { OrbitRootView(store: OrbitStore(preview: true)) }
#Preview("Large text") { OrbitRootView(store: OrbitStore(preview: true)).environment(\.dynamicTypeSize, .accessibility3) }
