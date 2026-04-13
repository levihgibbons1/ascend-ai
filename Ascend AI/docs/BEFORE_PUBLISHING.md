# Before Publishing

Things that must be resolved before App Store submission.

---

## 🔴 Account Deletion — Auth User Not Deleted

**File:** `Ascend AI/Ascend AI/ViewModels/SettingsViewModel.swift` — `deleteAccount()`

**Problem:** The current implementation deletes all user data from Supabase tables (tasks, analyses, routines, users) and signs the user out, but does not delete the actual Supabase Auth user record. The user can sign back in with a ghost auth identity. Apple's App Store Review Guidelines require complete account deletion — not just data wipe + sign out.

**Fix required:** Create a Supabase Edge Function that accepts the user's JWT, verifies identity, and calls `supabase.auth.admin.deleteUser(userId)` using the service role key. Then call it from `deleteAccount()`:

```swift
try await SupabaseService.shared.client.functions.invoke(
    "delete-account",
    options: .init(body: ["user_id": userId.uuidString])
)
```

The Edge Function should:
1. Verify the caller's JWT matches the `user_id` being deleted
2. Delete the auth user via the admin API
3. Return success/failure

**Risk:** App Store rejection under guideline 5.1.1 (Data Collection and Storage — account deletion).

---

## 🟡 Legal URLs Are Placeholder

**File:** `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift`

The following URLs are hardcoded placeholders and must be replaced with real hosted pages before submission:

```swift
private let privacyURL = URL(string: "https://ascendai.app/privacy")!
private let tosURL = URL(string: "https://ascendai.app/terms")!
private let faqURL = URL(string: "https://ascendai.app/faq")!
private let feedbackEmail = "support@ascendai.app"
```

Apple requires Privacy Policy and Terms of Service links to be live and accessible during review.

---

## 🟡 App Store Connect — StoreKit Product ID

**File:** `Ascend AI/Ascend AI/Services/PurchaseService.swift`

```swift
static let entitlementID = "Ascend AI Pro"
```

Confirm this entitlement ID matches exactly what is configured in App Store Connect and RevenueCat before submission.

---

## 🟢 Nice to Have Before Launch

- **Sign Out confirmation alert** — currently fires immediately on tap; accidental taps send users back to onboarding.
- **Changelog date auto-sync** — `"Apr 13, 2026"` in `SettingsView.swift:257` is hardcoded; update it whenever a new version ships.
