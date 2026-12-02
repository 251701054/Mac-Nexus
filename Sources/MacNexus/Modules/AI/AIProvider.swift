import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

enum AIProvider: String, CaseIterable, Identifiable {
    case openAI = "ChatGPT / OpenAI", anthropic = "Claude / Anthropic", gemini = "Gemini / Google", grok = "Grok / xAI", perplexity = "Perplexity", deepSeek = "DeepSeek", mistral = "Mistral", openRouter = "OpenRouter", ollama = "Ollama", siri = "Siri"
    var id: String { rawValue }
    var website: URL { URL(string: switchURL)! }
    private var switchURL: String {
        switch self {
        case .openAI: "https://chatgpt.com/"
        case .anthropic: "https://claude.ai/"
        case .gemini: "https://gemini.google.com/"
        case .grok: "https://grok.com/"
        case .perplexity: "https://www.perplexity.ai/"
        case .deepSeek: "https://chat.deepseek.com/"
        case .mistral: "https://chat.mistral.ai/"
        case .openRouter: "https://openrouter.ai/"
        case .ollama: "https://ollama.com/"
        case .siri: "https://support.apple.com/guide/mac-help/use-siri-mchl6b029310/mac"
        }
    }
    var apiSupported: Bool { self != .siri }
    var requiresKey: Bool { self != .ollama && self != .siri }
    var chatEndpoint: String? {
        switch self {
        case .grok: "https://api.x.ai/v1/chat/completions"
        case .perplexity: "https://api.perplexity.ai/chat/completions"
        case .deepSeek: "https://api.deepseek.com/chat/completions"
        case .mistral: "https://api.mistral.ai/v1/chat/completions"
        case .openRouter: "https://openrouter.ai/api/v1/chat/completions"
        default: nil
        }
    }
}

struct AIMessage: Identifiable, Equatable {
    let id = UUID()
    let role: String // "user" or "assistant"
    let provider: String
    var text: String
}

enum AIError: LocalizedError {
    case missingModel, missingKey, unsupported, invalidResponse, http(Int)
    var errorDescription: String? {
        switch self {
        case .missingModel: "Enter a valid model identifier from the provider."
        case .missingKey: "Save an API key first."
        case .unsupported: "This provider does not expose a chat API through this adapter."
        case .invalidResponse: "No text in provider response."
        case .http(let code): "Provider returned HTTP \(code). Check model, credentials, rate limits and billing."
        }
    }
}

struct AIClient {
    static func request(
        provider: AIProvider,
        model: String,
        prompt: String,
        history: [AIMessage] = [],
        key: String?,
        stream: Bool = false
    ) throws -> URLRequest {
        guard provider.apiSupported else { throw AIError.unsupported }
        guard !model.isEmpty else { throw AIError.missingModel }
        if provider.requiresKey && (key ?? "").isEmpty { throw AIError.missingKey }
        var url: URL
        var body: [String: Any]
        var headers: [String: String] = [:]

        var messages: [[String: String]] = history.map { ["role": $0.role, "content": $0.text] }
        messages.append(["role": "user", "content": prompt])

        switch provider {
        case .openAI:
            url = URL(string: "https://api.openai.com/v1/responses")!
            let combined = history.isEmpty ? prompt : messages.map { "\($0["role"] ?? ""): \($0["content"] ?? "")" }.joined(separator: "\n")
            body = ["model": model, "input": combined, "store": false, "stream": stream]
            headers["Authorization"] = "Bearer \(key ?? "")"
        case .anthropic:
            url = URL(string: "https://api.anthropic.com/v1/messages")!
            body = ["model": model, "messages": messages, "max_tokens": 2048, "stream": stream]
            headers["x-api-key"] = key
            headers["anthropic-version"] = "2023-06-01"
        case .gemini:
            let clean = model.hasPrefix("models/") ? String(model.dropFirst(7)) : model
            let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._")
            guard !clean.isEmpty, clean.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { throw AIError.missingModel }
            let action = stream ? "streamGenerateContent?alt=sse" : "generateContent"
            url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(clean):\(action)")!
            body = ["contents": [["parts": [["text": prompt]]]]]
            headers["x-goog-api-key"] = key
        case .ollama:
            url = URL(string: "http://127.0.0.1:11434/api/chat")!
            body = ["model": model, "messages": messages, "stream": stream]
        default:
            guard let endpoint = provider.chatEndpoint, let target = URL(string: endpoint) else { throw AIError.unsupported }
            url = target
            body = ["model": model, "messages": messages, "stream": stream]
            headers["Authorization"] = "Bearer \(key ?? "")"
        }
        var request = URLRequest(url: url, timeoutInterval: 180)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    static func text(provider: AIProvider, data: Data) throws -> String {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw AIError.invalidResponse }
        var parts: [String] = []
        switch provider {
        case .openAI:
            for item in json["output"] as? [[String: Any]] ?? [] {
                for content in item["content"] as? [[String: Any]] ?? [] where content["type"] as? String == "output_text" {
                    if let text = content["text"] as? String { parts.append(text) }
                }
            }
        case .anthropic:
            parts = (json["content"] as? [[String: Any]] ?? []).compactMap { $0["text"] as? String }
        case .gemini:
            for candidate in json["candidates"] as? [[String: Any]] ?? [] {
                let content = candidate["content"] as? [String: Any]
                parts += (content?["parts"] as? [[String: Any]] ?? []).compactMap { $0["text"] as? String }
            }
        case .ollama:
            if let text = (json["message"] as? [String: Any])?["content"] as? String { parts = [text] }
        default:
            if let choice = (json["choices"] as? [[String: Any]])?.first,
               let text = (choice["message"] as? [String: Any])?["content"] as? String { parts = [text] }
        }
        guard !parts.isEmpty else { throw AIError.invalidResponse }
        return parts.joined(separator: "\n")
    }

    static func streamDelta(provider: AIProvider, line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != "data: [DONE]" else { return nil }
        let payload = trimmed.hasPrefix("data: ") ? String(trimmed.dropFirst(6)) : trimmed
        guard let data = payload.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        switch provider {
        case .openAI:
            if (json["type"] as? String) == "response.output_text.delta" {
                return json["delta"] as? String
            }
            return nil
        case .anthropic:
            if (json["type"] as? String) == "content_block_delta",
               let delta = json["delta"] as? [String: Any] {
                return delta["text"] as? String
            }
            return nil
        case .gemini:
            return try? text(provider: .gemini, data: data)
        case .ollama:
            return (json["message"] as? [String: Any])?["content"] as? String
        default:
            if let choice = (json["choices"] as? [[String: Any]])?.first,
               let delta = choice["delta"] as? [String: Any] {
                return delta["content"] as? String
            }
            return nil
        }
    }

    static func send(provider: AIProvider, model: String, prompt: String, history: [AIMessage] = [], key: String?) async throws -> String {
        let request = try request(provider: provider, model: model, prompt: prompt, history: history, key: key, stream: false)
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 300
        let session = URLSession(configuration: config, delegate: NoRedirectDelegate(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw AIError.http(http.statusCode) }
        return try text(provider: provider, data: data)
    }

    static func stream(
        provider: AIProvider,
        model: String,
        prompt: String,
        history: [AIMessage] = [],
        key: String?,
        onChunk: @Sendable (String) async -> Void
    ) async throws -> String {
        let req = try request(provider: provider, model: model, prompt: prompt, history: history, key: key, stream: true)
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 300
        let session = URLSession(configuration: config, delegate: NoRedirectDelegate(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (bytes, response) = try await session.bytes(for: req)
        guard let http = response as? HTTPURLResponse else { throw AIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw AIError.http(http.statusCode) }
        var full = ""
        for try await line in bytes.lines {
            try Task.checkCancellation()
            if let delta = streamDelta(provider: provider, line: line), !delta.isEmpty {
                full += delta
                await onChunk(delta)
            }
        }
        if full.isEmpty { throw AIError.invalidResponse }
        return full
    }
}

// Do not forward credentials or prompts to a redirected host.
final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}

