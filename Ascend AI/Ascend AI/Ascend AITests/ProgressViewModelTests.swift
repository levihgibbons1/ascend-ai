import Testing
@testable import Ascend_AI
import Foundation

@Suite("ProgressViewModel")
struct ProgressViewModelTests {

    @Test("defaults to morning before 5pm")
    func defaultSlotMorning() {
        let vm = ProgressViewModel()
        let components = DateComponents(hour: 10, minute: 0)
        let date = Calendar.current.date(from: components)!
        #expect(vm.defaultSlot(for: date) == .morning)
    }

    @Test("defaults to night at 5pm or later")
    func defaultSlotNight() {
        let vm = ProgressViewModel()
        let components = DateComponents(hour: 17, minute: 0)
        let date = Calendar.current.date(from: components)!
        #expect(vm.defaultSlot(for: date) == .night)
    }

    @Test("filteredTasks returns only tasks matching selected slot")
    func filteredTasksSlot() {
        let vm = ProgressViewModel()
        vm.todayTasks = [
            AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "A", completed: false, date: Date(), slot: "morning"),
            AscendTask(id: UUID(), userId: UUID(), category: "Hair", title: "B", completed: false, date: Date(), slot: "night"),
        ]
        vm.selectedSlot = .morning
        #expect(vm.filteredTasks.count == 1)
        #expect(vm.filteredTasks.first?.title == "A")
    }

    @Test("weekDayStates marks today correctly")
    func weekDayStateToday() {
        let vm = ProgressViewModel()
        let state = vm.weekDayStates.last
        #expect(state == .today)
    }

    @Test("earns FirstScan when score history is non-empty")
    func earnFirstScan() {
        let vm = ProgressViewModel()
        vm.scoreHistory = [
            Analysis(id: UUID(), userId: UUID(), score: 70,
                     feedback: AnalysisFeedback(score: 70, strengths: [], improvements: [], summary: "", tasks: []),
                     imageUrl: "", createdAt: Date())
        ]
        #expect(vm.earnedAchievements.contains(where: { $0.id == "first_scan" }))
    }

    @Test("earns Score70 when top score is 70 or above")
    func earnScore70() {
        let vm = ProgressViewModel()
        vm.scoreHistory = [
            Analysis(id: UUID(), userId: UUID(), score: 72,
                     feedback: AnalysisFeedback(score: 70, strengths: [], improvements: [], summary: "", tasks: []),
                     imageUrl: "", createdAt: Date())
        ]
        #expect(vm.earnedAchievements.contains(where: { $0.id == "score_70" }))
    }

    @Test("does not earn Score70 when top score is below 70")
    func noScore70() {
        let vm = ProgressViewModel()
        vm.scoreHistory = [
            Analysis(id: UUID(), userId: UUID(), score: 65,
                     feedback: AnalysisFeedback(score: 70, strengths: [], improvements: [], summary: "", tasks: []),
                     imageUrl: "", createdAt: Date())
        ]
        #expect(!vm.earnedAchievements.contains(where: { $0.id == "score_70" }))
    }
}
