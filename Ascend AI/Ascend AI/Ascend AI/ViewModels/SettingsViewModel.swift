import Foundation
import RevenueCat
import Supabase

@Observable
final class SettingsViewModel {
    var userEmail: String = ""
    var isPro: Bool = false
    var renewalDateString: String = "—"
    var isLoading: Bool = false
    var error: String? = nil
    var successMessage: String? = nil
    var showDeleteConfirmation: Bool = false
    var showChangelog: Bool = false
    var morningEnabled: Bool = NotificationService.shared.morningEnabled
    var eveningEnabled: Bool = NotificationService.shared.eveningEnabled
    var morningTime: Date = NotificationService.shared.morningDate
    var eveningTime: Date = NotificationService.shared.eveningDate
    var showMorningPicker: Bool = false
    var showEveningPicker: Bool = false

    func setMorningEnabled(_ value: Bool) {
        morningEnabled = value
        NotificationService.shared.morningEnabled = value
    }

    func setEveningEnabled(_ value: Bool) {
        eveningEnabled = value
        NotificationService.shared.eveningEnabled = value
    }

    func setMorningTime(_ date: Date) {
        morningTime = date
        NotificationService.shared.morningDate = date
    }

    func setEveningTime(_ date: Date) {
        eveningTime = date
        NotificationService.shared.eveningDate = date
    }

    func load() async {
        isPro = PurchaseService.shared.isPro
        if let email = await AuthService.shared.currentUserEmail {
            userEmail = email
        }
        if let info = try? await Purchases.shared.customerInfo(),
           let expDate = info.latestExpirationDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            renewalDateString = formatter.string(from: expDate)
        }
    }

    func signOut() async {
        isLoading = true
        defer { isLoading = false }
        do {
            NotificationService.shared.cancelAll()
            try await AuthService.shared.signOut()
            try? await PurchaseService.shared.logOut()
            UserDefaults.standard.set(false, forKey: "onboardingComplete")
        } catch {
            self.error = error.localizedDescription
            Task { try? await Task.sleep(for: .seconds(3)); self.error = nil }
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await PurchaseService.shared.restorePurchases()
            isPro = PurchaseService.shared.isPro
            successMessage = "Purchases restored successfully."
            Task { try? await Task.sleep(for: .seconds(3)); self.successMessage = nil }
        } catch {
            self.error = error.localizedDescription
            Task { try? await Task.sleep(for: .seconds(3)); self.error = nil }
        }
    }

    func deleteAccount() async {
        isLoading = true
        defer { isLoading = false }
        do {
            guard let userId = await AuthService.shared.currentUserId else { return }
            let client = SupabaseService.shared.client
            try await client.from("tasks").delete().eq("user_id", value: userId.uuidString).execute()
            try await client.from("analyses").delete().eq("user_id", value: userId.uuidString).execute()
            try await client.from("routines").delete().eq("user_id", value: userId.uuidString).execute()
            try await client.from("users").delete().eq("id", value: userId.uuidString).execute()
            try await client.functions.invoke("delete-account")
            NotificationService.shared.cancelAll()
            try? await AuthService.shared.signOut()
            try? await PurchaseService.shared.logOut()
            UserDefaults.standard.set(false, forKey: "onboardingComplete")
        } catch {
            self.error = error.localizedDescription
            Task { try? await Task.sleep(for: .seconds(3)); self.error = nil }
        }
    }
}
