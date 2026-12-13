import SwiftUI
import OrbitCore

struct ApprovalView: View {
    @Bindable var store: OrbitStore
    @Environment(\.dismiss) private var dismiss
    @State private var standing = false
    var body: some View {
        NavigationStack {
            ScrollView {
                if let pending = store.snapshot.pending {
                    VStack(alignment: .leading, spacing: 22) {
                        Eyebrow(text: "You’re in the loop")
                        Image(systemName: "arrow.turn.down.right").font(.title).foregroundStyle(OrbitTheme.accent)
                            .frame(width: 72, height: 72).background(OrbitTheme.surface, in: RoundedRectangle(cornerRadius: 24)).accessibilityHidden(true)
                        Text("A small step.\nYour call.").font(.system(.largeTitle, design: .serif)).accessibilityAddTraits(.isHeader)
                        Text(pending.explanation).foregroundStyle(OrbitTheme.secondary).lineSpacing(4)
                        StatusPill(title: "On this iPhone", symbol: "internaldrive")
                        VStack(alignment: .leading, spacing: 16) {
                            detail("Proposed action", value: pending.action.summary)
                            if !pending.action.target.isEmpty { detail("Destination", value: "Orbit / Files / " + pending.action.target) }
                            if !pending.action.value.isEmpty {
                                VStack(alignment: .leading, spacing: 9) {
                                    Eyebrow(text: pending.action.kind == .command ? "Command" : "Contents")
                                    Text(pending.action.value).font(.footnote.monospaced()).textSelection(.enabled)
                                        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(OrbitTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                                }
                            }
                        }.padding(.vertical, 6)
                        Toggle(isOn: $standing) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Allow this exact action for this run").font(.subheadline)
                                Text("Same computer, file, and contents. Expires in 1 hour. You can revoke it in Memory.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                            }
                        }.tint(OrbitTheme.accent)
                        Button { store.approve(standing: standing); dismiss() } label: {
                            HStack { Text("Approve & continue"); Spacer(); Image(systemName: "arrow.up.right") }.padding(.horizontal, 18)
                        }.buttonStyle(OrbitPrimaryStyle()).disabled(store.commandBusy)
                        Button("Decline action") { Task { await store.deny(); dismiss() } }
                            .buttonStyle(.bordered).frame(maxWidth: .infinity).controlSize(.large).disabled(store.commandBusy)
                    }.padding(24)
                } else {
                    ContentUnavailableView("No action waiting", systemImage: "checkmark.circle", description: Text("You can return to your workspace."))
                }
            }.background(OrbitTheme.page).foregroundStyle(OrbitTheme.ink)
                .navigationTitle("Next action").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close", systemImage: "xmark") { dismiss() } } }
        }.presentationDragIndicator(.visible)
    }
    private func detail(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) { Divider(); Eyebrow(text: title); Text(value).font(.body).textSelection(.enabled) }
    }
}

#Preview("Approval") {
    let store = OrbitStore(preview: true)
    store.snapshot.phase = .awaitingApproval
    store.snapshot.pending = PendingApproval(action: ToolAction(kind: .writeFile, target: "hello-orbit.txt", value: "Hello from Orbit."), explanation: "Save a small test file inside Orbit’s local workspace.", revision: "fixture")
    return ApprovalView(store: store)
}
