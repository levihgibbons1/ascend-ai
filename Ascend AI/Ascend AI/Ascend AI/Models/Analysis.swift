import Foundation

struct Analysis: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let score: Int
    let feedback: AnalysisFeedback
    let imageUrl: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case score
        case feedback
        case imageUrl = "image_url"
        case createdAt = "created_at"
    }
}

struct AnalysisFeedback: Codable {
    let score: Int
    let strengths: [String]
    let improvements: [ImprovementCategory]
    let summary: String
    let tasks: [TaskSeed]
}

struct ImprovementCategory: Codable {
    let category: String
    let items: [String]
}

struct TaskSeed: Codable {
    let title: String
    let category: String
    let slot: String
}
