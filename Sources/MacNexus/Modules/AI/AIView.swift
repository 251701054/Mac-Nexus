import SwiftUI
import AppIntents
import AppKit
import ScreenCaptureKit

@MainActor final class AIStore: ObservableObject {
    @Published var provider: AIProvider = .openAI
    @Published var model = ""
    @Published var prompt = ""
    @Published var response = ""
    @Published var messages: [AIMessage] = []
    @Published var attachedTextSummary = ""
    @Published var councilResults: [String: String] = [:]
    @Published var status = "Choose a provider and enter its model identifier."
    @Published var busy = false
    @Published var useStreaming = true

    private var task: Task<Void, Never>?

    func saveKey(_ key: String) {
        do { try KeychainStore.save(key, account: provider.id); status = "API key stored in Keychain." }
        catch { status = error.localizedDescription }
    }

    func removeKey() {
        do { try KeychainStore.remove(provider.id); status = "API key removed." }
        catch { status = error.localizedDescription }
    }

    func clearHistory() {
        messages = []
        response = ""
        councilResults = [:]
        attachedTextSummary = ""
    }

    func attachFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.count <= 262_144,
              let text = String(data: data, encoding: .utf8) else {
            status = "Selected file is binary or exceeds 256 KB text limit."
            return
        }
        attachedTextSummary = "Attached file \(url.lastPathComponent):\n\(String(text.prefix(4000)))"
        status = "Attached \(url.lastPathComponent) (sent only after explicit consent)."
    }

    func captureScreenSummaryConsent() {
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                guard let display = content.displays.first else { status = "No display available."; return }
                let filter = SCContentFilter(display: display, excludingWindows: [])
                let cfg = SCStreamConfiguration()
                cfg.width = 640
                cfg.height = 400
                let img = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: cfg)
                attachedTextSummary = "Captured explicit display snapshot (\(img.width)×\(img.height)px). Describe what you want to analyze."
                status = "Screen snapshot metadata attached."
            } catch {
                status = "Screen capture permission denied or unavailable: \(error.localizedDescription)"
            }
        }
    }

    func send() {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !busy, !trimmed.isEmpty else { return }
        let p = provider
        let m = model.trimmingCharacters(in: .whitespacesAndNewlines)
        let fullPrompt = attachedTextSummary.isEmpty ? trimmed : "\(trimmed)\n\n\(attachedTextSummary)"
        let key = KeychainStore.read(p.id)
        let priorHistory = messages

        messages.append(AIMessage(role: "user", provider: p.rawValue, text: trimmed))
        busy = true
        response = ""
        status = "Requesting \(p.rawValue)…"

        task = Task {
            defer { busy = false }
            do {
                if useStreaming {
                    var streamed = ""
                    let result = try await AIClient.stream(
                        provider: p, model: m, prompt: fullPrompt, history: priorHistory, key: key
                    ) { delta in
                        await MainActor.run {
                            streamed += delta
                            self.response = streamed
                        }
                    }
                    response = result
                } else {
                    response = try await AIClient.send(provider: p, model: m, prompt: fullPrompt, history: priorHistory, key: key)
                }
                messages.append(AIMessage(role: "assistant", provider: p.rawValue, text: response))
                prompt = ""
                status = "Response from \(p.rawValue)."
            } catch {
                status = Task.isCancelled ? "Cancelled." : error.localizedDescription
            }
        }
    }

    func sendCouncil(providers: [AIProvider]) {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let m = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !busy, !trimmed.isEmpty, !m.isEmpty else { return }
        busy = true
        councilResults = [:]
        status = "Running AI Council across \(providers.count) selected providers…"

        task = Task {
            defer { busy = false }
            await withTaskGroup(of: (String, String).self) { group in
                for p in providers where p.apiSupported {
                    let key = KeychainStore.read(p.id)
                    group.addTask {
                        do {
                            let res = try await AIClient.send(provider: p, model: m, prompt: trimmed, key: key)
                            return (p.rawValue, res)
                        } catch {
                            return (p.rawValue, "Error: \(error.localizedDescription)")
                        }
                    }
                }
                for await (name, out) in group {
                    councilResults[name] = out
                }
            }
            status = "AI Council completed (\(councilResults.count) responses)."
        }
    }

    func cancel() { task?.cancel() }
}

struct AIView: View {
    @ObservedObject var store: AIStore
    @State private var configure = false
    @State private var apiKey = ""
    @State private var consent = false
    @State private var councilMode = false
    @State private var councilProviders: Set<AIProvider> = [.openAI, .anthropic, .gemini]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Ask a provider", systemImage: "sparkles").font(.headline).onAppear { configure = store.model.isEmpty }
            HStack {
                Picker("Provider", selection: $store.provider) {
                    ForEach(AIProvider.allCases) { Text($0.rawValue).tag($0) }
                }
                .disabled(store.busy)
                .onChange(of: store.provider) { _, _ in
                    configure = true; apiKey = ""; consent = false; store.model = ""; store.response = ""
                }
                Toggle("Council", isOn: $councilMode).toggleStyle(.switch)
                Toggle("Stream", isOn: $store.useStreaming).toggleStyle(.switch)
            }

            if store.provider == .siri {
                HStack {
                    Button("Open Shortcuts") {
                        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.shortcuts") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    Link("Siri Support", destination: store.provider.website)
                }
                ModuleNote(text: "Siri does not expose a general chat API. An example App Intent is included (registration requires signed Xcode target).")
            } else {
                DisclosureGroup("Provider setup", isExpanded: $configure) {
                HStack {
                    TextField("Model identifier (e.g. gpt-4.1-mini, claude-sonnet-4-5, llama3.2)", text: $store.model).disabled(store.busy)
                    Link("Web", destination: store.provider.website)
                }

                if store.provider.requiresKey {
                    HStack {
                        SecureField("API key", text: $apiKey)
                        Button("Save key") { store.saveKey(apiKey); apiKey = "" }.disabled(apiKey.isEmpty)
                        Button("Remove") { store.removeKey() }
                    }.disabled(store.busy)
                }

                }
                if councilMode {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(AIProvider.allCases.filter { $0.apiSupported }) { p in
                                Toggle(p.rawValue, isOn: Binding(
                                    get: { councilProviders.contains(p) },
                                    set: { if $0 { councilProviders.insert(p) } else { councilProviders.remove(p) } }
                                ))
                                .toggleStyle(.button)
                                .font(.caption)
                            }
                        }
                    }
                }

                Text("Your prompt").font(.caption.weight(.semibold))
                TextEditor(text: $store.prompt)
                    .frame(minHeight: 72, maxHeight: 110)
                    .padding(4)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                    .disabled(store.busy)

                HStack {
                    Button("Attach file…") { store.attachFile() }
                    Button("Screen snapshot") { store.captureScreenSummaryConsent() }
                    Button("Clear") { store.clearHistory() }
                    Spacer()
                }
                .font(.caption)
                .disabled(store.busy)

                if !store.attachedTextSummary.isEmpty {
                    Text(store.attachedTextSummary.prefix(120) + "…").font(.caption2).foregroundStyle(NexusTheme.cyan)
                }

                Toggle(
                    store.provider == .ollama ? "Send prompt to local Ollama" : "I agree to send this prompt to the selected provider (API charges may apply)",
                    isOn: $consent
                )
                .font(.caption)
                .disabled(store.busy)

                HStack {
                    Button(councilMode ? "Run Council" : "Send") {
                        if councilMode {
                            store.sendCouncil(providers: Array(councilProviders))
                        } else {
                            store.send()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(NexusTheme.violet)
                    .disabled(store.busy || !consent || store.model.isEmpty || store.prompt.isEmpty)

                    if store.busy { Button("Cancel") { store.cancel() } }
                    Spacer()
                }

                if !store.messages.isEmpty || !store.response.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(store.messages) { msg in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(msg.role == "user" ? "You" : msg.provider)
                                        .font(.caption2.bold())
                                        .foregroundStyle(msg.role == "user" ? NexusTheme.cyan : NexusTheme.violet)
                                    Text((try? AttributedString(markdown: msg.text)) ?? AttributedString(msg.text))
                                        .font(.callout)
                                        .textSelection(.enabled)
                                }
                                .padding(6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                            }
                            if store.busy && !store.response.isEmpty {
                                Text((try? AttributedString(markdown: store.response)) ?? AttributedString(store.response))
                                    .font(.callout)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                    .frame(maxHeight: 160)
                }

                if !store.councilResults.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(store.councilResults.keys.sorted(), id: \.self) { name in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(name).font(.caption.bold()).foregroundStyle(NexusTheme.mint)
                                    Text(store.councilResults[name] ?? "").font(.caption).textSelection(.enabled)
                                }
                                .padding(6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                    .frame(maxHeight: 150)
                }
            }
            Text(store.status).font(.caption).foregroundStyle(.secondary)
        }
    }
}

// Example Siri/Shortcuts entry point. AppIntents discovery requires validation in an Xcode app target.
struct NexusInfoIntent: AppIntent {
    static var title: LocalizedStringResource = "About Mac Nexus"
    static var description = IntentDescription("Get a description of the Mac Nexus utility.")
    func perform() async throws -> some IntentResult & ProvidesDialog { .result(dialog: "Mac Nexus provides media, file sharing and system utilities.") }
}

