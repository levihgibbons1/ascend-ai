import Foundation
import Supabase
import Auth

final class AuthService {
    static let shared = AuthService()

    private init() {}

    var currentUserId: UUID? {
        get async {
            guard let session = try? await SupabaseService.shared.client.auth.session else {
                return nil
            }
            return UUID(uuidString: session.user.id.uuidString)
        }
    }

    var currentUserEmail: String? {
        get async {
            guard let session = try? await SupabaseService.shared.client.auth.session else {
                return nil
            }
            return session.user.email
        }
    }

    func signUp(email: String, password: String) async throws {
        try await SupabaseService.shared.client.auth.signUp(
            email: email,
            password: password
        )
    }

    func signIn(email: String, password: String) async throws {
        try await SupabaseService.shared.client.auth.signIn(
            email: email,
            password: password
        )
    }

    func signOut() async throws {
        try await SupabaseService.shared.client.auth.signOut()
    }

    func isAuthenticated() async -> Bool {
        (try? await SupabaseService.shared.client.auth.session) != nil
    }
}
