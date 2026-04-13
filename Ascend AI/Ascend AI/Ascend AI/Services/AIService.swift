import Foundation

final class AIService {
    static let shared = AIService()

    private let apiKey: String
    private let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!

    private init() {
        apiKey = Bundle.main.infoDictionary?["OPENAI_API_KEY"] as? String ?? ""
    }

    func analyzeImage(_ base64Image: String) async throws -> AnalysisFeedback {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "max_tokens": 1024,
            "messages": [
                [
                    "role": "system",
                    "content": "You are an elite men's appearance coach. Analyze this face and return ONLY a JSON object — no markdown, no extra text — with these exact fields: score (integer 1-100), strengths (array of strings), improvements (array of {category, items[]} objects), summary (2 sentences), tasks (array of exactly 6 objects: 3 with slot=morning, 3 with slot=night; each has title, category, slot — titles must be specific and actionable, e.g. \"Apply SPF 50 — 2 min\"; categories: Skincare, Hair, Jawline, Style, Fitness, or Grooming)."
                ],
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)",
                                "detail": "low"
                            ]
                        ]
                    ]
                ]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AIError.requestFailed
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard
            let choices = json?["choices"] as? [[String: Any]],
            let message = choices.first?["message"] as? [String: Any],
            let content = message["content"] as? String,
            let contentData = content.data(using: .utf8)
        else {
            throw AIError.invalidResponse
        }

        return try JSONDecoder().decode(AnalysisFeedback.self, from: contentData)
    }
}

enum AIError: LocalizedError {
    case requestFailed
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .requestFailed: return "Analysis request failed. Please try again."
        case .invalidResponse: return "Could not read the analysis result. Please try again."
        }
    }
}
