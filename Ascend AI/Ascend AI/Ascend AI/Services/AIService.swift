import Foundation
import Supabase

final class AIService {
    static let shared = AIService()

    private init() {}

    func analyzeImage(_ base64Image: String) async throws -> AnalysisFeedback {
        try await SupabaseService.shared.client.functions.invoke(
            "analyze-face",
            options: FunctionInvokeOptions(body: ["base64Image": base64Image])
        )
    }
}
