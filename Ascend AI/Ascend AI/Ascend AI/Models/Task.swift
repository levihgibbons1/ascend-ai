import Foundation

struct AscendTask: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let category: String
    let title: String
    var completed: Bool
    let date: Date
    let slot: String

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case category
        case title
        case completed
        case date
        case slot
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        userId = try container.decode(UUID.self, forKey: .userId)
        category = try container.decode(String.self, forKey: .category)
        title = try container.decode(String.self, forKey: .title)
        completed = try container.decode(Bool.self, forKey: .completed)
        date = try container.decode(Date.self, forKey: .date)
        slot = (try? container.decode(String.self, forKey: .slot)) ?? "morning"
    }

    init(id: UUID, userId: UUID, category: String, title: String, completed: Bool, date: Date, slot: String = "morning") {
        self.id = id
        self.userId = userId
        self.category = category
        self.title = title
        self.completed = completed
        self.date = date
        self.slot = slot
    }
}

struct RoutineTask: Codable {
    let title: String
    let category: String
    let slot: String
}

struct Routine: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let generatedAt: Date
    let planJson: [RoutineTask]

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case generatedAt = "generated_at"
        case planJson = "plan_json"
    }
}
