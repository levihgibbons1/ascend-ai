# Analysis Flow Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Wire the selfie → AI analysis → score reveal → task generation → Supabase persistence flow, and add re-scan capability from the dashboard.

**Architecture:** AnalysisViewModel orchestrates all AI + persistence calls; AnalysisRevealView observes its state; OnboardingCoordinator inserts AnalysisRevealView as step 10 between SelfieUpload and PlanPreview; DashboardView presents RescanView as a sheet. The analyze/buildRoutine phases are split so the score is revealed before task generation starts.

**Tech Stack:** SwiftUI (iOS 17+), `@Observable`, OpenAI GPT-4o mini Vision, Supabase Swift client, async/await

---

## File Map

| Action | File | Purpose |
|--------|------|---------|
| Modify | `Ascend AI/Ascend AI/Models/Analysis.swift` | Add `score` to `AnalysisFeedback` (AI returns it; currently dropped) |
| Modify | `Ascend AI/Ascend AI/Models/Task.swift` | Add `RoutineTask`; swap `Routine.planJson` from `[AscendTask]` to `[RoutineTask]` |
| Modify | `Ascend AI/Ascend AI/Services/SupabaseService.swift` | Add `insertTasks(_:)` bulk insert |
| Modify | `Ascend AI/Ascend AI/Services/AIService.swift` | Add `TaskSeed` struct + `generateTasks(from:)` |
| Modify | `Ascend AI/Ascend AI/ViewModels/AnalysisViewModel.swift` | Full implementation: `analyze`, `retry`, `buildRoutine`, `reset` |
| Create | `Ascend AI/Ascend AI/Views/Analysis/AnalysisRevealView.swift` | Score reveal + strengths/improvements/summary + routine build button |
| Create | `Ascend AI/Ascend AI/Views/Onboarding/CameraPickerView.swift` | Extracted from SelfieUploadView (promoted from private to internal) |
| Modify | `Ascend AI/Ascend AI/Views/Onboarding/SelfieUploadView.swift` | Remove private CameraPickerView; accept `analysisVm`; trigger analysis on Continue |
| Modify | `Ascend AI/Ascend AI/Views/Onboarding/OnboardingCoordinator.swift` | Add step 10 (AnalysisRevealView); shift PlanPreview→11, Paywall→12 |
| Create | `Ascend AI/Ascend AI/Views/Analysis/RescanView.swift` | Re-scan sheet for dashboard |
| Modify | `Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift` | Wire NextAnalysisCard onTap → RescanView sheet |

---

### Task 1: Fix AnalysisFeedback to capture score

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/Models/Analysis.swift`
- Modify: `Ascend AI/Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift` (preview fix)

The AI response JSON includes `score` at the root level, but `AnalysisFeedback` has no `score` field — so it is silently dropped on decode. Add it.

- [ ] **Step 1: Update Analysis.swift**

Replace the full file content:

```swift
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
}

struct ImprovementCategory: Codable {
    let category: String
    let items: [String]
}
```

- [ ] **Step 2: Fix DashboardView.swift #Preview**

In `DashboardView.swift`, the `#Preview` constructs `AnalysisFeedback` directly. Find both occurrences of:
```swift
feedback: AnalysisFeedback(strengths: [], improvements: [], summary: ""),
```
Replace each with:
```swift
feedback: AnalysisFeedback(score: 74, strengths: [], improvements: [], summary: ""),
```

- [ ] **Step 3: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED` with no errors.

- [ ] **Step 4: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Models/Analysis.swift" "Ascend AI/Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift" && git commit -m "fix: add score field to AnalysisFeedback so AI score is captured on decode"
```

---

### Task 2: Add RoutineTask and fix Routine model

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/Models/Task.swift`

`Routine.planJson: [AscendTask]` encodes dates as TimeInterval doubles (JSONEncoder default), which won't decode correctly later. Replace with a lightweight `RoutineTask` that only stores the plan shape — no dates or UUIDs.

- [ ] **Step 1: Replace Task.swift**

```swift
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
```

- [ ] **Step 2: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Models/Task.swift" && git commit -m "refactor: add RoutineTask, fix Routine.planJson encoding"
```

---

### Task 3: Add insertTasks to SupabaseService

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/Services/SupabaseService.swift`

- [ ] **Step 1: Add insertTasks after insertAnalysis**

In `SupabaseService.swift`, after the existing `insertAnalysis` function, add:

```swift
func insertTasks(_ tasks: [AscendTask]) async throws {
    try await client
        .from("tasks")
        .insert(tasks)
        .execute()
}
```

- [ ] **Step 2: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Services/SupabaseService.swift" && git commit -m "feat: add insertTasks bulk insert to SupabaseService"
```

---

### Task 4: Add TaskSeed and generateTasks to AIService

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/Services/AIService.swift`

- [ ] **Step 1: Add TaskSeed struct at the bottom of AIService.swift**

After the closing `}` of the `AIError` enum, append:

```swift
struct TaskSeed: Codable {
    let title: String
    let category: String
    let slot: String
}
```

- [ ] **Step 2: Add generateTasks method inside AIService**

Inside the `AIService` class, after `analyzeImage`, add:

```swift
func generateTasks(from feedback: AnalysisFeedback) async throws -> [TaskSeed] {
    var request = URLRequest(url: endpoint)
    request.httpMethod = "POST"
    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

    let improvementText = feedback.improvements.map { cat in
        "\(cat.category): \(cat.items.joined(separator: ", "))"
    }.joined(separator: "; ")

    let body: [String: Any] = [
        "model": "gpt-4o-mini",
        "max_tokens": 512,
        "messages": [
            [
                "role": "system",
                "content": "You are a men's appearance coach. Return ONLY a JSON array, no other text. Generate exactly 6 specific daily tasks: 3 morning, 3 night. Each task takes 2-10 minutes. Be specific: 'Apply SPF 50 moisturizer — 2 min' not 'use sunscreen'. Categories must be one of: Skincare, Hair, Jawline, Style, Fitness, Grooming. Format: [{\"title\": \"...\", \"category\": \"...\", \"slot\": \"morning\"}]"
            ],
            [
                "role": "user",
                "content": "Generate 6 daily tasks (3 morning, 3 night) targeting these improvements: \(improvementText)"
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

    return try JSONDecoder().decode([TaskSeed].self, from: contentData)
}
```

- [ ] **Step 3: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 4: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Services/AIService.swift" && git commit -m "feat: add generateTasks to AIService for 6-task daily routine generation"
```

---

### Task 5: Implement AnalysisViewModel

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/ViewModels/AnalysisViewModel.swift`

The flow is split into two phases so the score is shown before task generation begins:
- `analyze(image:)` → calls OpenAI vision, saves Analysis to Supabase, sets `feedback`
- `buildRoutine()` → calls OpenAI text, inserts tasks + routine to Supabase, sets `routineReady = true`

If not authenticated yet (paywall hasn't run), Supabase inserts fail silently — the reveal still works.

- [ ] **Step 1: Replace AnalysisViewModel.swift**

```swift
import Foundation
import UIKit

@Observable
final class AnalysisViewModel {
    var feedback: AnalysisFeedback? = nil
    var isLoading: Bool = false
    var isRoutineLoading: Bool = false
    var error: String? = nil
    var routineReady: Bool = false

    private var lastImage: UIImage? = nil

    func analyze(image: UIImage) async {
        lastImage = image
        await MainActor.run {
            isLoading = true
            error = nil
            feedback = nil
            routineReady = false
        }

        guard let jpeg = image.jpegData(compressionQuality: 0.7) else {
            await MainActor.run {
                error = "Could not process your photo. Please try again."
                isLoading = false
            }
            return
        }

        do {
            let result = try await AIService.shared.analyzeImage(jpeg.base64EncodedString())
            await MainActor.run { feedback = result }

            if let userId = await AuthService.shared.currentUserId {
                let analysis = Analysis(
                    id: UUID(),
                    userId: userId,
                    score: result.score,
                    feedback: result,
                    imageUrl: "",
                    createdAt: Date()
                )
                try? await SupabaseService.shared.insertAnalysis(analysis)
            }
        } catch {
            await MainActor.run {
                self.error = "Analysis failed. Please check your connection and try again."
            }
        }

        await MainActor.run { isLoading = false }
    }

    func retry() async {
        guard let image = lastImage else { return }
        await analyze(image: image)
    }

    func buildRoutine() async {
        guard let feedback else { return }
        await MainActor.run {
            isRoutineLoading = true
            error = nil
        }

        do {
            let seeds = try await AIService.shared.generateTasks(from: feedback)

            if let userId = await AuthService.shared.currentUserId {
                let today = Date()
                let tasks = seeds.map { seed in
                    AscendTask(
                        id: UUID(),
                        userId: userId,
                        category: seed.category,
                        title: seed.title,
                        completed: false,
                        date: today,
                        slot: seed.slot
                    )
                }
                let routineTasks = seeds.map { RoutineTask(title: $0.title, category: $0.category, slot: $0.slot) }
                let routine = Routine(id: UUID(), userId: userId, generatedAt: today, planJson: routineTasks)

                try await SupabaseService.shared.insertTasks(tasks)
                try? await SupabaseService.shared.insertRoutine(routine)
            }

            await MainActor.run { routineReady = true }
        } catch {
            await MainActor.run {
                self.error = "Couldn't build your routine. You can try again from the dashboard."
                routineReady = true
            }
        }

        await MainActor.run { isRoutineLoading = false }
    }

    func reset() {
        feedback = nil
        isLoading = false
        isRoutineLoading = false
        error = nil
        routineReady = false
        lastImage = nil
    }
}
```

- [ ] **Step 2: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/ViewModels/AnalysisViewModel.swift" && git commit -m "feat: implement AnalysisViewModel — analyze, buildRoutine, retry, reset"
```

---

### Task 6: Create AnalysisRevealView

**Files:**
- Create: `Ascend AI/Ascend AI/Ascend AI/Views/Analysis/AnalysisRevealView.swift`

Three states: loading spinner → results with animated score counter → error with retry. The "Build My Routine →" button triggers `buildRoutine()` and navigates when `routineReady` flips true.

- [ ] **Step 1: Create the file**

```swift
import SwiftUI

struct AnalysisRevealView: View {
    @Bindable var analysisVm: AnalysisViewModel
    let onNext: () -> Void
    var onBack: (() -> Void)? = nil

    @State private var displayScore: Int = 0
    @State private var contentVisible: Bool = false

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            if analysisVm.isLoading {
                loadingView
            } else if let feedback = analysisVm.feedback {
                resultView(feedback: feedback)
            } else {
                errorView
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            ProgressView()
                .tint(Theme.Colors.accent)
                .scaleEffect(1.5)
            Text("Analyzing your face…")
                .font(Theme.Typography.bodyMedium())
                .foregroundColor(Theme.Colors.textSecondary)
            Spacer()
        }
    }

    private var errorView: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            Text("Analysis failed")
                .font(Theme.Typography.headingMedium())
                .foregroundColor(Theme.Colors.textPrimary)
            Text(analysisVm.error ?? "Please check your connection and try again.")
                .font(Theme.Typography.bodyMedium())
                .foregroundColor(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Spacing.xl)
            Button("Try Again") {
                Task { await analysisVm.retry() }
            }
            .font(Theme.Typography.bodyMedium())
            .fontWeight(.semibold)
            .foregroundColor(Theme.Colors.accent)
            if let onBack {
                Button("Go Back") { onBack() }
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            Spacer()
        }
    }

    private func resultView(feedback: AnalysisFeedback) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                scoreSection(score: feedback.score)
                    .padding(.bottom, Theme.Spacing.xl)

                Divider()
                    .background(Theme.Colors.divider)
                    .padding(.bottom, Theme.Spacing.xl)

                strengthsSection(strengths: feedback.strengths)
                    .padding(.bottom, Theme.Spacing.xl)

                improvementsSection(improvements: feedback.improvements)
                    .padding(.bottom, Theme.Spacing.xl)

                summarySection(summary: feedback.summary)
                    .padding(.bottom, Theme.Spacing.xxxl)

                buildButton
                    .padding(.bottom, Theme.Spacing.xl)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.xl)
            .opacity(contentVisible ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeIn(duration: 0.4)) { contentVisible = true }
            startCounter(to: feedback.score)
        }
        .onChange(of: analysisVm.routineReady) { _, ready in
            if ready { onNext() }
        }
    }

    private func scoreSection(score: Int) -> some View {
        VStack(spacing: Theme.Spacing.sm) {
            Text("YOUR SCORE")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)
                .frame(maxWidth: .infinity, alignment: .center)

            Text("\(displayScore)")
                .font(.system(size: 80, weight: .heavy))
                .foregroundColor(Theme.Colors.accent)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .center)

            Text(tierLabel(for: score))
                .font(Theme.Typography.caption())
                .fontWeight(.semibold)
                .foregroundColor(.black)
                .kerning(1.5)
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.xs)
                .background(Theme.Colors.accent)
                .clipShape(Capsule())
                .frame(maxWidth: .infinity, alignment: .center)

            Text("out of 100")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private func strengthsSection(strengths: [String]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("STRENGTHS")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)
                .padding(.bottom, Theme.Spacing.xs)

            ForEach(strengths, id: \.self) { strength in
                HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                    Text("✓")
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.success)
                    Text(strength)
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.textPrimary)
                }
            }
        }
    }

    private func improvementsSection(improvements: [ImprovementCategory]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("AREAS TO DEVELOP")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)

            ForEach(improvements, id: \.category) { cat in
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(cat.category.uppercased())
                        .font(Theme.Typography.caption())
                        .fontWeight(.semibold)
                        .foregroundColor(Theme.Colors.accentDim)
                        .kerning(1)

                    ForEach(cat.items, id: \.self) { item in
                        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                            Text("→")
                                .font(Theme.Typography.caption())
                                .foregroundColor(Theme.Colors.textTertiary)
                            Text(item)
                                .font(Theme.Typography.bodySmall())
                                .foregroundColor(Theme.Colors.textSecondary)
                        }
                    }
                }
            }
        }
    }

    private func summarySection(summary: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("COACH NOTES")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)

            Text(summary)
                .font(Theme.Typography.bodyMedium())
                .foregroundColor(Theme.Colors.textSecondary)
                .lineSpacing(4)
        }
    }

    private var buildButton: some View {
        Button {
            Task { await analysisVm.buildRoutine() }
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                if analysisVm.isRoutineLoading {
                    ProgressView()
                        .tint(.black)
                        .scaleEffect(0.85)
                } else {
                    Text("Build My Routine →")
                        .font(Theme.Typography.bodyMedium())
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Theme.Colors.accent)
            .foregroundColor(.black)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
        }
        .disabled(analysisVm.isRoutineLoading)
    }

    private func tierLabel(for score: Int) -> String {
        switch score {
        case 90...100: return "ELITE"
        case 75..<90:  return "STRONG"
        case 60..<75:  return "ABOVE AVERAGE"
        case 40..<60:  return "DEVELOPING"
        default:       return "FOUNDATION"
        }
    }

    private func startCounter(to target: Int) {
        let steps = min(target, 50)
        let interval: Double = 1.5 / Double(steps)
        var step = 0
        Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { timer in
            step += 1
            DispatchQueue.main.async {
                self.displayScore = Int(Double(target) * Double(step) / Double(steps))
                if step >= steps {
                    self.displayScore = target
                    timer.invalidate()
                }
            }
        }
    }
}
```

- [ ] **Step 2: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Views/Analysis/AnalysisRevealView.swift" && git commit -m "feat: create AnalysisRevealView with animated score counter, strengths, improvements"
```

---

### Task 7: Extract CameraPickerView to standalone file

**Files:**
- Create: `Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/CameraPickerView.swift`
- Modify: `Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/SelfieUploadView.swift`

`CameraPickerView` is currently a `private struct` inside `SelfieUploadView.swift`. It needs to be accessible from `RescanView` too. Extract it.

- [ ] **Step 1: Create CameraPickerView.swift**

```swift
import SwiftUI
import UIKit

struct CameraPickerView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraDevice = .front
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPickerView
        init(_ parent: CameraPickerView) { self.parent = parent }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let img = info[.originalImage] as? UIImage {
                parent.image = img
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
```

- [ ] **Step 2: Remove private CameraPickerView from SelfieUploadView.swift**

In `SelfieUploadView.swift`, delete the entire `private struct CameraPickerView` block — from `private struct CameraPickerView: UIViewControllerRepresentable {` through its closing `}`. The name `CameraPickerView` will now resolve to the new file.

- [ ] **Step 3: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 4: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/CameraPickerView.swift" "Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/SelfieUploadView.swift" && git commit -m "refactor: extract CameraPickerView to standalone file for reuse"
```

---

### Task 8: Wire SelfieUploadView to trigger analysis on Continue

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/SelfieUploadView.swift`

When the user taps "Continue →", start analysis immediately (as a background Task) then navigate to AnalysisRevealView. The reveal screen shows the loading spinner while analysis runs.

- [ ] **Step 1: Add analysisVm parameter**

Change the struct declaration from:
```swift
struct SelfieUploadView: View {
    @Bindable var vm: OnboardingViewModel
    let onNext: () -> Void
    let onBack: () -> Void
```
to:
```swift
struct SelfieUploadView: View {
    @Bindable var vm: OnboardingViewModel
    var analysisVm: AnalysisViewModel
    let onNext: () -> Void
    let onBack: () -> Void
```

- [ ] **Step 2: Update the Continue button to trigger analysis**

Find:
```swift
if vm.selectedImage != nil {
    OnboardingPrimaryButton("Continue →", action: onNext)
        .padding(.bottom, 12)
}
```

Replace with:
```swift
if let image = vm.selectedImage {
    OnboardingPrimaryButton("Continue →") {
        Task { await analysisVm.analyze(image: image) }
        onNext()
    }
    .padding(.bottom, 12)
}
```

- [ ] **Step 3: Build (may show an error at OnboardingCoordinator — resolved in Task 9)**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: One error about missing `analysisVm` argument at the call site in `OnboardingCoordinator.swift`. This is resolved in Task 9.

---

### Task 9: Update OnboardingCoordinator with analysis step

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/OnboardingCoordinator.swift`

Insert AnalysisRevealView as step 10. Shift PlanPreview to 11, Paywall to 12. Add `analysisVm` state and pass it to `SelfieUploadView`.

- [ ] **Step 1: Replace OnboardingCoordinator.swift**

```swift
import SwiftUI

struct OnboardingCoordinator: View {
    @State private var step: Int = 1
    @State private var vm = OnboardingViewModel()
    @State private var analysisVm = AnalysisViewModel()
    @State private var goingForward = true
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    var body: some View {
        ZStack {
            currentView
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: goingForward ? .trailing : .leading),
                    removal: .move(edge: goingForward ? .leading : .trailing)
                ))
        }
        .animation(.easeInOut(duration: 0.3), value: step)
    }

    @ViewBuilder
    private var currentView: some View {
        switch step {
        case 1:
            WelcomeView(onNext: next)
        case 2:
            QuizStruggleView(vm: vm, onNext: next, onBack: back)
        case 3:
            QuizGoalView(vm: vm, onNext: next, onBack: back)
        case 4:
            QuizRatingView(vm: vm, onNext: next, onBack: back)
        case 5:
            PainLooksGapView(onNext: next, onBack: back)
        case 6:
            PainFirstImpressionsView(onNext: next, onBack: back)
        case 7:
            PainAttractionInequalityView(onNext: next, onBack: back)
        case 8:
            FeaturesView(onNext: next)
        case 9:
            SelfieUploadView(vm: vm, analysisVm: analysisVm, onNext: next, onBack: back)
        case 10:
            AnalysisRevealView(analysisVm: analysisVm, onNext: next, onBack: back)
        case 11:
            PlanPreviewView(onNext: next)
        case 12:
            PaywallView(onComplete: complete)
        default:
            WelcomeView(onNext: next)
        }
    }

    private func next() {
        goingForward = true
        withAnimation(.easeInOut(duration: 0.3)) {
            step = min(step + 1, 12)
        }
    }

    private func back() {
        goingForward = false
        withAnimation(.easeInOut(duration: 0.3)) {
            step = max(step - 1, 1)
        }
    }

    private func complete() {
        onboardingComplete = true
    }
}
```

- [ ] **Step 2: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add \
  "Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/OnboardingCoordinator.swift" \
  "Ascend AI/Ascend AI/Ascend AI/Views/Onboarding/SelfieUploadView.swift" && \
git commit -m "feat: wire analysis into onboarding — selfie triggers analyze, reveals score at step 10"
```

---

### Task 10: Create RescanView

**Files:**
- Create: `Ascend AI/Ascend AI/Ascend AI/Views/Analysis/RescanView.swift`

RescanView is a sheet with two states: camera capture UI → AnalysisRevealView (which handles loading and results internally). It owns its own `AnalysisViewModel` instance so it doesn't pollute the onboarding one.

- [ ] **Step 1: Create RescanView.swift**

```swift
import SwiftUI
import AVFoundation

struct RescanView: View {
    @State private var analysisVm = AnalysisViewModel()
    @State private var capturedImage: UIImage? = nil
    @State private var showCamera = false
    @State private var showCameraAlert = false
    @State private var cameraAlertMessage = ""
    let onComplete: () -> Void

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            if capturedImage != nil {
                AnalysisRevealView(
                    analysisVm: analysisVm,
                    onNext: {
                        analysisVm.reset()
                        capturedImage = nil
                        onComplete()
                    },
                    onBack: {
                        analysisVm.reset()
                        capturedImage = nil
                    }
                )
            } else {
                captureScreen
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPickerView(image: Binding(
                get: { capturedImage },
                set: { image in
                    capturedImage = image
                    if let img = image {
                        Task { await analysisVm.analyze(image: img) }
                    }
                }
            ))
        }
        .alert(cameraAlertMessage, isPresented: $showCameraAlert) {
            Button("OK") {}
        }
    }

    private var captureScreen: some View {
        VStack(spacing: 0) {
            AnimatedGoldSpheres()
                .frame(height: 0)

            VStack(spacing: Theme.Spacing.xl) {
                Spacer()

                Text("Rescan")
                    .font(Theme.Typography.displayMedium())
                    .foregroundColor(Theme.Colors.textPrimary)

                Text("Take a new selfie to track your progress since your last analysis.")
                    .font(Theme.Typography.bodyMedium())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)

                ZStack {
                    Circle()
                        .fill(Color(hex: "111111"))
                        .frame(width: 160, height: 160)
                        .overlay(
                            Circle()
                                .stroke(Theme.Colors.accent.opacity(0.5), lineWidth: 2)
                        )
                    Image(systemName: "camera")
                        .font(.system(size: 40))
                        .foregroundColor(Theme.Colors.accent)
                }
                .shadow(color: Theme.Colors.accent.opacity(0.2), radius: 20)

                Spacer()

                Button {
                    requestCameraAccess()
                } label: {
                    Text("Take Selfie")
                        .font(Theme.Typography.bodyMedium())
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.Colors.accent)
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.xl)
            }
        }
        .ignoresSafeArea(edges: .top)
    }

    private func requestCameraAccess() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            cameraAlertMessage = "Camera is not available on this device."
            showCameraAlert = true
            return
        }
        Task {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            await MainActor.run {
                if granted { showCamera = true }
                else {
                    cameraAlertMessage = "Camera access denied. Please enable it in Settings."
                    showCameraAlert = true
                }
            }
        }
    }
}
```

- [ ] **Step 2: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 3: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Views/Analysis/RescanView.swift" && git commit -m "feat: create RescanView sheet for dashboard re-scan flow"
```

---

### Task 11: Wire DashboardView NextAnalysisCard

**Files:**
- Modify: `Ascend AI/Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift`

- [ ] **Step 1: Add showRescan state**

After `@State private var displayedScore: Int = 0`, add:

```swift
@State private var showRescan = false
```

- [ ] **Step 2: Replace empty onTap**

Find:
```swift
NextAnalysisCardView(
    daysSinceLastAnalysis: viewModel.daysSinceLastAnalysis,
    onTap: {}
)
```

Replace with:
```swift
NextAnalysisCardView(
    daysSinceLastAnalysis: viewModel.daysSinceLastAnalysis,
    onTap: { showRescan = true }
)
```

- [ ] **Step 3: Add sheet modifier**

After `.task { await viewModel.load() }`, add:

```swift
.sheet(isPresented: $showRescan) {
    RescanView {
        showRescan = false
        Task { await viewModel.load() }
    }
}
```

- [ ] **Step 4: Build**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" build 2>&1 | grep -E "error:|BUILD"
```

Expected: `BUILD SUCCEEDED`

- [ ] **Step 5: Run tests**

```bash
cd "/Users/levihgibbons/Ascend AI" && xcodebuild test -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 15 Pro" 2>&1 | grep -E "passed|failed|error:"
```

Expected: All existing tests pass.

- [ ] **Step 6: Commit**

```bash
cd "/Users/levihgibbons/Ascend AI" && git add "Ascend AI/Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift" && git commit -m "feat: wire NextAnalysisCard to RescanView sheet, refresh dashboard on complete"
```

---

## Completion Checklist

After all tasks are done, verify end-to-end:

- [ ] New user can upload selfie → loading spinner shows → score reveals with counter animation
- [ ] Strengths, improvements, and summary are displayed correctly
- [ ] "Build My Routine →" shows loading then navigates to PlanPreview
- [ ] Dashboard loads with tasks from Supabase after first analysis
- [ ] NextAnalysisCard (unlocked or first-scan state) opens RescanView sheet
- [ ] After rescan, dashboard refreshes and shows updated score
- [ ] Error states show retry option, not raw API messages
- [ ] All existing unit tests still pass
