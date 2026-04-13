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

        guard let jpeg = image.jpegData(compressionQuality: 0.5) else {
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

        if let userId = await AuthService.shared.currentUserId {
            let today = Date()
            let tasks = feedback.tasks.map { seed in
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
            let routineTasks = feedback.tasks.map {
                RoutineTask(title: $0.title, category: $0.category, slot: $0.slot)
            }
            let routine = Routine(id: UUID(), userId: userId, generatedAt: today, planJson: routineTasks)

            do {
                try? await SupabaseService.shared.deleteTasksForDate(userId: userId, date: today)
                try await SupabaseService.shared.insertTasks(tasks)
                try? await SupabaseService.shared.insertRoutine(routine)
            } catch {
                await MainActor.run {
                    self.error = "Couldn't save your routine. You can try again from the dashboard."
                }
            }
        }

        await MainActor.run {
            routineReady = true
            isRoutineLoading = false
        }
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
