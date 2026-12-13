import SwiftUI
import OrbitCore

struct LibraryView: View {
    @Bindable var store: OrbitStore
    @State private var showProcedureReview = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Eyebrow(text: "Familiar, on your terms")
                Text("A little more you.\nEvery time.").font(.system(.largeTitle, design: .serif)).accessibilityAddTraits(.isHeader)
                Text("Keep the preferences you choose. Review a useful procedure before saving it for next time.").foregroundStyle(OrbitTheme.secondary).lineSpacing(4)
                Panel {
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Approved preferences").font(.headline)
                        if store.snapshot.memory.isEmpty { Text("Nothing remembered yet.").font(.subheadline).foregroundStyle(OrbitTheme.secondary) }
                        ForEach(store.snapshot.memory) { entry in
                            HStack(alignment: .top) {
                                Text(entry.text).font(.subheadline).textSelection(.enabled)
                                Spacer()
                                Button(role: .destructive) { Task { await store.forget(entry) } } label: { Image(systemName: "trash").frame(width: 44, height: 44) }.accessibilityLabel("Forget preference: \(entry.text)")
                            }
                        }
                        TextField("Add a preference", text: $store.memoryDraft, axis: .vertical).font(.body).padding(14)
                            .background(OrbitTheme.page, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(OrbitTheme.secondary, lineWidth: 1))
                        Button("Approve & remember", systemImage: "plus") { Task { await store.remember() } }.buttonStyle(.bordered)
                        Text("Preferences provide context. They never grant permission to act.").font(.footnote).foregroundStyle(OrbitTheme.secondary)
                    }
                }
                Panel {
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Reusable procedures").font(.headline)
                        if store.procedures.isEmpty { Text("A good run can become a reviewed set of steps. Nothing is learned silently.").font(.subheadline).foregroundStyle(OrbitTheme.secondary) }
                        ForEach(store.procedures) { procedure in
                            VStack(alignment: .leading, spacing: 9) {
                                Text(procedure.name).font(.subheadline.weight(.medium))
                                Text("\(procedure.actions.count) exact steps · approval still required").font(.caption).foregroundStyle(OrbitTheme.secondary)
                                HStack {
                                    Button("Run reviewed steps") { store.runProcedure(procedure) }.buttonStyle(.bordered).disabled(store.isActive || store.commandBusy)
                                    Button("Delete", role: .destructive) { store.removeProcedure(procedure) }.buttonStyle(.borderless)
                                }
                            }
                            Divider()
                        }
                        Button("Review this run as a procedure", systemImage: "square.stack") { showProcedureReview = true }.buttonStyle(.bordered)
                            .disabled(store.snapshot.actions.isEmpty || store.isActive || store.commandBusy || store.snapshot.inFlight != nil)
                    }
                }
                Panel {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Standing permissions").font(.headline)
                        Text("\(store.snapshot.grants.count) exact action permissions in this run. Repeated successes never expand these automatically.").font(.subheadline).foregroundStyle(OrbitTheme.secondary)
                        Button("Revoke all permissions") { Task { await store.revoke() } }.buttonStyle(.bordered).disabled(store.snapshot.grants.isEmpty)
                    }
                }
            }.padding(24).frame(maxWidth: 640).frame(maxWidth: .infinity)
        }.background(OrbitTheme.page).foregroundStyle(OrbitTheme.ink).navigationTitle("Memory").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showProcedureReview) { ProcedureReviewView(store: store) }
    }
}

private struct ProcedureReviewView: View {
    @Bindable var store: OrbitStore
    @State private var name = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Section("Name") { TextField("Procedure name", text: $name) }
                Section("Review every step") {
                    ForEach(store.snapshot.actions) { action in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(action.summary).font(.headline)
                            if !action.value.isEmpty { Text(action.value).font(.footnote.monospaced()).textSelection(.enabled) }
                        }.padding(.vertical, 8)
                    }
                }
                Section {
                    Text("This saves these exact steps, including filenames and text. It doesn’t infer a general rule. Replaying still requires approval; a changed computer can make a step fail.").font(.footnote)
                    Button("Save reviewed procedure") {
                        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { store.error = "Give this procedure a name."; return }
                        Task { await store.saveProcedure(name: name); dismiss() }
                    }
                }
            }.navigationTitle("Review procedure").navigationBarTitleDisplayMode(.inline).toolbar { Button("Cancel") { dismiss() } }
        }
    }
}
