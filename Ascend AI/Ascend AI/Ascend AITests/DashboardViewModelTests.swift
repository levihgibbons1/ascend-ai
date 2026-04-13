import XCTest
@testable import Ascend_AI

final class DashboardViewModelTests: XCTestCase {

    // MARK: - currentScore

    func testCurrentScoreFromFirstAnalysis() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 74), makeAnalysis(score: 71)]
        XCTAssertEqual(vm.currentScore, 74)
    }

    func testCurrentScoreIsZeroWhenEmpty() {
        let vm = DashboardViewModel()
        XCTAssertEqual(vm.currentScore, 0)
    }

    // MARK: - scoreDelta

    func testScoreDeltaPositive() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 77), makeAnalysis(score: 74)]
        XCTAssertEqual(vm.scoreDelta, 3)
    }

    func testScoreDeltaNegative() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 70), makeAnalysis(score: 74)]
        XCTAssertEqual(vm.scoreDelta, -4)
    }

    func testScoreDeltaNilWithOneEntry() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 74)]
        XCTAssertNil(vm.scoreDelta)
    }

    func testScoreDeltaNilWhenEmpty() {
        let vm = DashboardViewModel()
        XCTAssertNil(vm.scoreDelta)
    }

    // MARK: - weekDotStates

    func testTodayDotCompleteWhenAllTasksDone() {
        let vm = DashboardViewModel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let today = calendar.startOfDay(for: Date())
        vm.weekTaskHistory = [
            makeTask(date: today, completed: true),
            makeTask(date: today, completed: true)
        ]
        XCTAssertEqual(vm.weekDotStates[6], .complete)
    }

    func testTodayDotInProgressWhenSomePending() {
        let vm = DashboardViewModel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let today = calendar.startOfDay(for: Date())
        vm.weekTaskHistory = [
            makeTask(date: today, completed: true),
            makeTask(date: today, completed: false)
        ]
        XCTAssertEqual(vm.weekDotStates[6], .today)
    }

    func testTodayDotTodayWhenNoTasks() {
        let vm = DashboardViewModel()
        XCTAssertEqual(vm.weekDotStates[6], .today)
    }

    func testPastDayCompleteWhenAllDone() {
        let vm = DashboardViewModel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: Date()))!
        vm.weekTaskHistory = [
            makeTask(date: yesterday, completed: true),
            makeTask(date: yesterday, completed: true)
        ]
        XCTAssertEqual(vm.weekDotStates[5], .complete)
    }

    func testPastDayMissedWhenIncomplete() {
        let vm = DashboardViewModel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: Date()))!
        vm.weekTaskHistory = [
            makeTask(date: yesterday, completed: false)
        ]
        XCTAssertEqual(vm.weekDotStates[5], .missed)
    }

    func testPastDayMissedWhenNoTasks() {
        let vm = DashboardViewModel()
        XCTAssertEqual(vm.weekDotStates[5], .missed)
    }

    // MARK: - daysSinceLastAnalysis

    func testDaysSinceLastAnalysisZeroWhenToday() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 74, createdAt: Date())]
        XCTAssertEqual(vm.daysSinceLastAnalysis, 0)
    }

    func testDaysSinceLastAnalysisNilWhenNoHistory() {
        let vm = DashboardViewModel()
        XCTAssertNil(vm.daysSinceLastAnalysis)
    }

    // MARK: - Helpers

    private func makeAnalysis(score: Int, createdAt: Date = Date()) -> Analysis {
        Analysis(
            id: UUID(),
            userId: UUID(),
            score: score,
            feedback: AnalysisFeedback(score: score, strengths: [], improvements: [], summary: "", tasks: []),
            imageUrl: "",
            createdAt: createdAt
        )
    }

    private func makeTask(date: Date, completed: Bool) -> AscendTask {
        AscendTask(
            id: UUID(),
            userId: UUID(),
            category: "Skincare",
            title: "Test task",
            completed: completed,
            date: date
        )
    }
}
