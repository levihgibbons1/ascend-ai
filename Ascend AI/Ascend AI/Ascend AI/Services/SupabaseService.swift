import Foundation
import Supabase

final class SupabaseService {
    static let shared = SupabaseService()

    let client: SupabaseClient

    private init() {
        let urlString = Bundle.main.infoDictionary?["SUPABASE_URL"] as? String ?? ""
        let anonKey = Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String ?? ""
        let url = URL(string: urlString) ?? URL(string: "https://placeholder.supabase.co")!
        client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: anonKey
        )
    }

    func fetchUser(id: UUID) async throws -> AscendUser {
        try await client
            .from("users")
            .select()
            .eq("id", value: id.uuidString)
            .single()
            .execute()
            .value
    }

    func fetchLatestAnalysis(userId: UUID) async throws -> Analysis? {
        let results: [Analysis] = try await client
            .from("analyses")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("created_at", ascending: false)
            .limit(1)
            .execute()
            .value
        return results.first
    }

    func fetchAnalysisHistory(userId: UUID, limit: Int = 30) async throws -> [Analysis] {
        try await client
            .from("analyses")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value
    }

    func fetchTasksInRange(userId: UUID, from: Date, to: Date) async throws -> [AscendTask] {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        formatter.timeZone = TimeZone(identifier: "UTC")
        return try await client
            .from("tasks")
            .select()
            .eq("user_id", value: userId.uuidString)
            .gte("date", value: formatter.string(from: from))
            .lte("date", value: formatter.string(from: to))
            .execute()
            .value
    }

    func fetchAllTimeTasks(userId: UUID) async throws -> [AscendTask] {
        try await client
            .from("tasks")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("date", ascending: true)
            .execute()
            .value
    }

    func insertAnalysis(_ analysis: Analysis) async throws {
        try await client
            .from("analyses")
            .insert(analysis)
            .execute()
    }

    func insertTasks(_ tasks: [AscendTask]) async throws {
        try await client
            .from("tasks")
            .insert(tasks)
            .execute()
    }

    func deleteTasksForDate(userId: UUID, date: Date) async throws {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        formatter.timeZone = TimeZone(identifier: "UTC")!
        let dateString = formatter.string(from: date)
        try await client
            .from("tasks")
            .delete()
            .eq("user_id", value: userId.uuidString)
            .eq("date", value: dateString)
            .execute()
    }

    func fetchTasks(userId: UUID, date: Date) async throws -> [AscendTask] {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        formatter.timeZone = TimeZone(identifier: "UTC")!
        let dateString = formatter.string(from: date)
        return try await client
            .from("tasks")
            .select()
            .eq("user_id", value: userId.uuidString)
            .eq("date", value: dateString)
            .execute()
            .value
    }

    func updateTaskCompletion(taskId: UUID, completed: Bool) async throws {
        try await client
            .from("tasks")
            .update(["completed": completed])
            .eq("id", value: taskId.uuidString)
            .execute()
    }

    func insertRoutine(_ routine: Routine) async throws {
        try await client
            .from("routines")
            .insert(routine)
            .execute()
    }

    func fetchLatestRoutine(userId: UUID) async throws -> Routine? {
        let results: [Routine] = try await client
            .from("routines")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("generated_at", ascending: false)
            .limit(1)
            .execute()
            .value
        return results.first
    }
}
