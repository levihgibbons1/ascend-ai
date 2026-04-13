# Settings Screen Design Spec
**Date:** 2026-04-13  
**Status:** Approved

---

## Overview

Full-featured Settings screen for Ascend AI. Follows the same card-feed layout pattern as Dashboard and Progress. The screen is purely presentational — a `SettingsViewModel` handles all async logic (sign out, delete account, subscription status, user email fetch).

---

## Sections

### ACCOUNT
Gold-gradient hero card (`analysisCardBackground1 → analysisCardBackground2`). Shows:
- Avatar circle (gold border, initial letter in gold)
- Username + inline **PRO** pill (gold background, dark text, `padding: 3px 7px 3px 8px` to compensate for `letter-spacing`)
- Email beneath username
- **Sign Out** row below a divider — calls `AuthService.shared.signOut()`, clears `@AppStorage("onboardingComplete")`

### SUBSCRIPTION
Standard surface card. Rows:
- **Renewal** — date string from RevenueCat `customerInfo.latestExpirationDate`, or "—" if unavailable
- **Restore Purchases** — calls `PurchaseService.shared.restorePurchases()`, shows loading state, success/error toast

### NOTIFICATIONS
Single-row card. Tapping opens iOS Settings app via `UIApplication.openSettingsURLString` — no in-app toggle (respects system permission model).

### PREFERENCES
- **Haptic Feedback** — toggle, persisted via `@AppStorage("hapticFeedbackEnabled")`, default `true`
- **Dark Mode** — static row, trailing label "Always On" (non-interactive placeholder)
- **Rate Ascend AI** — opens App Store product page via `SKStoreReviewController.requestReview()` with fallback URL

### SUPPORT
- **Share Feedback** — opens `MFMailComposeViewController` (if available) pre-addressed to support email; falls back to `mailto:` URL
- **Help & FAQ** — opens in-app `SafariViewController` with FAQ URL
- **What's New** — sheet presenting a static `ChangelogView` listing version history; subtitle shows current version + date

### LEGAL
- **Privacy Policy** — opens `SafariViewController`
- **Terms of Service** — opens `SafariViewController`

### DANGER ZONE
- **Delete Account** — red text. Tapping shows a confirmation `.alert` ("This will permanently delete your account and all data. This cannot be undone."). On confirm: deletes all Supabase rows for user, calls `AuthService.shared.signOut()`, clears `onboardingComplete`.

### Version Footer
Static text below final card: `"Ascend AI · v{CFBundleShortVersionString}"` in `textTertiary`, centered, small.

---

## Architecture

### SettingsViewModel
`@Observable` class. Responsibilities:
- `userEmail: String` — fetched async from `AuthService` on appear
- `isPro: Bool` — from `PurchaseService.shared.isPro`
- `renewalDateString: String` — fetched from RevenueCat `customerInfo`
- `isLoading: Bool` — covers restore and delete operations
- `error: String?` / `successMessage: String?` — for toast feedback
- `signOut() async` — sign out + clear onboarding flag
- `restorePurchases() async`
- `deleteAccount() async` — delete Supabase data + sign out + clear flag

### SettingsView
Thin view, all logic delegated to ViewModel. Uses `@Environment(SettingsViewModel.self)`. Sections rendered as private `var` computed properties matching the Dashboard pattern.

### ChangelogView
Simple standalone view — static list of version entries. No network call. Presented as a `.sheet`.

---

## Behavior Details

- **Sign out / Delete** both clear `@AppStorage("onboardingComplete") = false`, which returns the user to `OnboardingCoordinator` via `ContentView`
- **Error/success toasts** use the same error banner pattern as Dashboard (top-of-screen, auto-dismiss)
- **No shimmer** on settings load — email/renewal date render as "—" until fetched, no layout shift
- Section labels match Dashboard: uppercased, `textTertiary`, `kerning(1.8)`, `caption` font weight semibold

---

## Files to Create / Modify

| File | Action |
|------|--------|
| `Views/Settings/SettingsView.swift` | Replace stub with full implementation |
| `ViewModels/SettingsViewModel.swift` | Create new |
| `Views/Settings/ChangelogView.swift` | Create new |
| `ContentView.swift` | Inject `SettingsViewModel` into environment |
