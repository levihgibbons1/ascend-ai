# Ascend AI — Pre-Submission Checklist

Everything Claude could do in code has been done. What remains requires your credentials, accounts, or manual action.

---

## 🔴 Must-Do Before Submitting

### ~~1. Set OpenAI API Key as Supabase Secret~~ ✅ Done

### 2. Confirm StoreKit Entitlement ID
`PurchaseService.entitlementID = "Ascend AI Pro"` must match **exactly** what's configured in:
- RevenueCat dashboard → Entitlements
- App Store Connect → In-App Purchases

If there's a mismatch, pro users will be treated as free users.

### ~~3. Publish Privacy Policy and Terms of Service~~ ✅ Done

---

## 🟡 App Store Connect Assets

- [ ] App Store screenshots — 6.9" (iPhone 16 Pro Max) and 6.5" (iPhone 15 Plus) required
- [ ] App description and keywords
- [ ] App icon — confirm all sizes present (no missing @1x/@2x/@3x), no alpha channel on App Store icon
- [ ] Age rating — complete the questionnaire in App Store Connect

---

## 🟢 Recommended Before Shipping

- [ ] **TestFlight end-to-end test** — full onboarding → paywall → analysis → dashboard → delete account flow on a real device
- [ ] **Update changelog date** — `"Apr 13, 2026"` in `SettingsView.swift:257` is hardcoded; update when you cut the release
- [ ] **Sign Out confirmation** — currently fires immediately on tap; accidental taps drop users back to onboarding

---

## What Was Fixed (reference)

| Item | Fix |
|------|-----|
| Auth deletion (Apple guideline 5.1.1) | Deployed `delete-account` Edge Function; `deleteAccount()` now calls it before sign-out |
| OpenAI key shipped in binary | Deployed `analyze-face` Edge Function; `AIService` now proxies through Supabase; key removed from `Info.plist` |
| Entitlement not refreshed mid-session | `ContentView` now calls `PurchaseService.refreshStatus()` on every foreground resume |
| PaywallView legal buttons were no-ops | Privacy Policy and Terms buttons now open `openURL` |
| `.gitignore` path concern | Verified correct — `git check-ignore` confirmed file is properly ignored |
