import XCTest
import UserNotifications
@testable import Golden_Horizon_Savings

final class SavingsTests: XCTestCase {
    private let usd = Currency.USD
    private var today: Date { Date().day }

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try XCTUnwrap(Calendar.savings.date(from: DateComponents(year: year, month: month, day: day)))
    }

    private func goal(_ target: Decimal = 100, saved: Decimal = 0) -> SavingsGoal {
        var item = SavingsGoal(title: "Travel", target: target)
        if saved > 0 { item.entries = [Entry(kind: .opening, amount: saved, date: today, note: "")] }
        return item
    }

    func testInputPrecisionAndCurrency() throws {
        for invalid in ["", "-1", "+1", "3,2.1", "1.234", "NaN", "1e3", "1 000", "1.", ".", "1234567890123456"] {
            XCTAssertNil(usd.parse(invalid), invalid)
        }
        XCTAssertEqual(usd.parse("12,03"), Decimal(1203) / 100)
        XCTAssertEqual(usd.parse(".5"), Decimal(1) / 2)
        XCTAssertEqual(usd.parse("١٢٫٥٠"), Decimal(125) / 10)
        XCTAssertEqual(usd.parse("", optional: true), 0)
        XCTAssertNil(Currency.JPY.parse("4.1"))
        XCTAssertNil(Currency.KRW.parse("12,5"))
        XCTAssertEqual(usd.format(try XCTUnwrap(usd.parse("999999999999999.99")), locale: Locale(identifier: "en_US")),
                       "$999,999,999,999,999.99")
        XCTAssertTrue(usd.format(Decimal(125) / 10, locale: Locale(identifier: "fr_FR")).contains("12,50"))
    }

    func testOverallProgressDoesNotMoveSurplus() {
        let over = goal(100, saved: 150)
        let active = goal(100, saved: 20)
        var archived = goal(700, saved: 300)
        archived.archived = true
        let goals = Portfolio(goals: [over, active, archived]).includedGoals
        XCTAssertEqual(goals.total, 170)
        XCTAssertEqual(goals.gap, 80)
        XCTAssertEqual(goals.target, 200)
        XCTAssertEqual(goals.progress, Decimal(6) / 10)
        XCTAssertEqual(over.progress, 1)
        XCTAssertEqual(goal(0).progress, 0)
        XCTAssertThrowsError(try Portfolio(goals: [goal(0)]).validate())
    }

    func testForecastMonthEndsAndRounding() throws {
        let start = try date(2024, 1, 31)
        let plan = Projection(start: 0, target: 100, monthly: 35, deadline: try date(2024, 4, 30), today: start, currency: usd)
        XCTAssertEqual(plan.months, 3)
        XCTAssertEqual(plan.payments, 3)
        XCTAssertEqual(plan.requiredAmount, Decimal(3334) / 100)
        XCTAssertEqual(plan.balance(at: 3), 100)
        XCTAssertEqual(plan.balance(at: 4), 100)
        XCTAssertEqual(start.addingMonths(1), try date(2024, 2, 29))
        let short = Projection(start: 10, target: 100, monthly: 0, extra: 30,
                               deadline: try date(2024, 3, 30), today: start, currency: usd)
        XCTAssertEqual(short.payments, 1)
        XCTAssertNil(short.months)
        XCTAssertEqual(short.gap, 60)
        XCTAssertEqual(short.balance(at: 9), 40)
    }

    func testNoDeadlinePastDeadlineAndCompletion() {
        let expired = Projection(start: 0, target: 1, monthly: 0, deadline: today.addingMonths(-1), today: today, currency: usd)
        XCTAssertNil(expired.requiredAmount)
        XCTAssertEqual(expired.payments, 0)
        let funded = Projection(start: 110, target: 100, monthly: 0, deadline: nil, today: today, currency: usd)
        XCTAssertEqual(funded.requiredAmount, 0)
        XCTAssertEqual(funded.months, 0)
        XCTAssertEqual(funded.balance(at: 10), 110)
        XCTAssertNil(goal().plan(on: today, currency: usd).requiredAmount)
    }

    func testHistoryAndMonthlyPlan() {
        var item = goal()
        item.entries = [
            Entry(kind: .opening, amount: 25, date: today.addingMonths(-4), note: ""),
            Entry(kind: .deposit, amount: 8, date: today.addingMonths(-2), note: ""),
            Entry(kind: .deposit, amount: 12, date: today.addingMonths(-1), note: ""),
            Entry(kind: .deposit, amount: 10, date: today, note: ""),
            Entry(kind: .withdrawal, amount: 1, date: today, note: "")
        ]
        let report = SavingsReport(goals: [item], period: .quarter, today: today)
        XCTAssertEqual(report.deposits.map(\.value), [8, 12, 10])
        XCTAssertEqual(report.average, 10)
        XCTAssertEqual(report.largest, 12)
        XCTAssertEqual(report.received, 30)
        XCTAssertEqual(report.withdrawn, 1)
        XCTAssertEqual(report.net, 29)
        XCTAssertEqual(report.streak.count, 3)
        XCTAssertEqual(report.balances.last?.value, 54)
        XCTAssertEqual(item.deposited(in: today), 10)
        XCTAssertEqual(SavingsReport(goals: [], period: .all, today: today).average, 0)
        XCTAssertEqual(SavingsReport(goals: [item], period: .month, today: today).net, 9)
        XCTAssertTrue(Milestone.list([item]).contains { $0.title == "Consistent Saver" && $0.achieved })
        XCTAssertFalse(Milestone.list([item]).contains { $0.title == "Goal Completed" && $0.achieved })
    }

    func testQueriesAndDuplication() {
        var a = goal(12, saved: 7)
        a.notes = "Kyoto"
        var b = goal(50, saved: 1)
        b.deadline = today
        var c = goal(75, saved: 75)
        c.archived = true
        let goals = [a, b, c]
        XCTAssertEqual(GoalQuery(text: "kyoto").results(in: goals, filter: .completed), [a])
        XCTAssertEqual(GoalQuery(order: .amount).results(in: goals, filter: .active), [b, a])
        XCTAssertEqual(GoalQuery(order: .deadline).results(in: goals, filter: .active), [b, a])
        XCTAssertEqual(GoalQuery(order: .progress).results(in: goals, filter: .active), [a, b])
        XCTAssertEqual(GoalQuery().results(in: goals, filter: .archived), [c])
        XCTAssertEqual(ActivityFilter(kind: .deposit).apply(to: goals.records, today: today).count, 0)
        XCTAssertEqual(ActivityFilter(kind: .opening, search: "TRAVEL").apply(to: goals.records, today: today).count, 3)
        let copy = c.duplicate()
        XCTAssertNotEqual(copy.id, c.id)
        XCTAssertFalse(copy.archived)
        XCTAssertTrue(copy.entries.isEmpty)
        XCTAssertEqual(copy.target, c.target)
    }

    @MainActor func testStoreLifecycle() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let file = PortfolioFile(url: url)
        let store = SavingsStore(file: file)
        let originalID = store.data.clientID
        try store.update {
            $0.onboarded = true
            $0.currency = .EUR
            $0.appearance = .daylight
            $0.reminder.weekday = 5
            $0.name = "Sam"
        }
        var goal = goal(10)
        goal.entries = [Entry(kind: .deposit, amount: 10, date: today, note: "")]
        try store.save(goal)
        XCTAssertEqual(store.celebration?.id, goal.id)
        goal.entries.append(Entry(kind: .withdrawal, amount: 4, date: today, note: ""))
        try store.save(goal)
        XCTAssertFalse(store.goals[0].complete)
        goal.entries[0].amount = 3
        XCTAssertThrowsError(try store.save(goal))
        XCTAssertEqual(store.goals.total, 6)
        goal.entries[0].amount = Decimal(925) / 100
        goal.entries[1].date = today.addingMonths(-1)
        XCTAssertThrowsError(try store.save(goal))
        goal.entries.removeLast()
        try store.save(goal)
        XCTAssertThrowsError(try store.update { $0.currency = .JPY })
        XCTAssertEqual(store.currency, .EUR)
        goal.archived = true
        try store.save(goal)
        XCTAssertTrue(store.goals.isEmpty)
        let reopened = SavingsStore(file: file)
        XCTAssertEqual(reopened.data, store.data)
        goal.archived = false
        try reopened.save(goal)
        XCTAssertEqual(reopened.goals.total, Decimal(925) / 100)
        try reopened.update { $0.goals.removeAll() }
        XCTAssertTrue(try file.read().goals.isEmpty)
        try reopened.reset()
        let reset = try file.read()
        XCTAssertFalse(reset.onboarded)
        XCTAssertNotEqual(reset.clientID, originalID)
        XCTAssertEqual(reset.name, "")
        XCTAssertEqual(reset.reminder, Reminder())
    }

    func testLegacyAndLargeDecimalPersistence() throws {
        var item = goal(100)
        item.monthly = try XCTUnwrap(usd.parse("999999999999999.99"))
        let data = Portfolio(goals: [item])
        let encoded = try JSONEncoder().encode(data)
        let legacy = String(decoding: encoded, as: UTF8.self).replacingOccurrences(of: "\"target\":\"100\"", with: "\"target\":100")
        XCTAssertTrue(legacy.contains("\"target\":100"))
        XCTAssertEqual(try JSONDecoder().decode(Portfolio.self, from: Data(legacy.utf8)), data)
        XCTAssertThrowsError(try Portfolio(goals: [item, item]).validate())
    }

    @MainActor func testCorruptFileIsNotOverwritten() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let bytes = Data("invalid".utf8)
        try bytes.write(to: url)
        let store = SavingsStore(file: PortfolioFile(url: url))
        XCTAssertTrue(store.unavailable)
        XCTAssertThrowsError(try store.update { $0.onboarded = true })
        XCTAssertEqual(try Data(contentsOf: url), bytes)
    }

    func testEntryCorrectionsPreserveOrderAndDailyBalances() {
        let deposit = Entry(kind: .deposit, amount: 40, date: today.addingMonths(-1), note: "")
        let withdrawal = Entry(kind: .withdrawal, amount: 30, date: today, note: "")
        let item = goal().recording(deposit).recording(withdrawal)
        XCTAssertEqual(item.recording(deposit), item)
        var corrected = deposit
        corrected.amount = 35
        let changed = item.recording(corrected)
        XCTAssertEqual(changed.entries.map(\.id), [deposit.id, withdrawal.id])
        XCTAssertEqual(changed.saved, 5)
        XCTAssertTrue(changed.hasValidBalances)
        XCTAssertFalse(changed.removing(deposit).hasValidBalances)
        XCTAssertEqual(changed.removing(withdrawal).saved, 35)
        corrected.amount = 20
        XCTAssertFalse(changed.recording(corrected).hasValidBalances)
    }

    func testAllocationUsesActualSavingsIncludingSurplus() {
        let small = goal(100, saved: 40)
        let large = goal(100, saved: 120)
        let items = Allocation.breakdown([small, large])
        XCTAssertEqual(items.map(\.amount), [120, 40])
        XCTAssertEqual(items.map(\.fraction), [Decimal(3) / 4, Decimal(1) / 4])
        XCTAssertEqual(Allocation.breakdown([goal(), goal()]).map(\.fraction), [0, 0])
    }

    func testAggregateBalanceAndSmallestMonthlyPayment() throws {
        let maximum = try XCTUnwrap(usd.parse("999999999999999.99"))
        let total = maximum * 2
        XCTAssertEqual(usd.parse(total.input, wholeDigits: 30), total)
        XCTAssertNil(usd.parse(total.input))
        let plan = Projection(start: 0, target: maximum, monthly: Decimal(1) / 100,
                              deadline: nil, today: today, currency: usd)
        XCTAssertEqual(plan.months, 99_999_999_999_999_999)
        XCTAssertEqual(plan.estimate, "Over 100 years")
        XCTAssertEqual(plan.balance(at: 1200), 12)
        XCTAssertThrowsError(try Portfolio(goals: [goal(total)]).validate())
    }

    func testReminderSchedule() {
        var reminder = Reminder(enabled: true, weekday: 6, hour: 21, minute: 5, weekly: true)
        let weekly = ReminderService.trigger(for: reminder)
        XCTAssertTrue(weekly.repeats)
        XCTAssertEqual(weekly.dateComponents.weekday, 6)
        XCTAssertEqual(weekly.dateComponents.hour, 21)
        XCTAssertEqual(weekly.dateComponents.minute, 5)
        reminder.weekly = false
        XCTAssertNil(ReminderService.trigger(for: reminder).dateComponents.weekday)
    }

    func testCompletedGoalMilestonesAndInvalidTransactions() {
        var item = goal(10, saved: 11)
        let earned = Milestone.list([item]).filter(\.achieved).map(\.title)
        XCTAssertTrue(earned.contains("Goal Completed"))
        XCTAssertFalse(earned.contains("First Contribution"))
        item.entries.append(item.entries[0])
        XCTAssertThrowsError(try Portfolio(goals: [item]).validate())
        item.entries = [Entry(kind: .deposit, amount: -1, date: today, note: "")]
        XCTAssertThrowsError(try Portfolio(goals: [item]).validate())
        item.entries[0].amount = 0
        XCTAssertThrowsError(try Portfolio(goals: [item]).validate())
    }

    func testAllTimeHistoryExcludesGapsFromStreak() {
        var item = goal()
        item.entries = [
            Entry(kind: .deposit, amount: 12, date: today.addingMonths(-3), note: ""),
            Entry(kind: .deposit, amount: 5, date: today.addingMonths(-1), note: ""),
            Entry(kind: .deposit, amount: 3, date: today, note: "")
        ]
        let report = SavingsReport(goals: [item], period: .all, today: today)
        XCTAssertEqual(report.average, 5)
        XCTAssertEqual(report.streak.count, 2)
        XCTAssertEqual(report.deposits.map(\.value), [12, 0, 5, 3])
        XCTAssertEqual(ActivityFilter(period: .month).apply(to: [item].records, today: today).count, 1)
        XCTAssertFalse(Milestone.list([item]).contains { $0.title == "Consistent Saver" && $0.achieved })
    }

    func testExportEscapesTextAndOmitsProfile() throws {
        var item = goal(10)
        item.title = "=formula"
        item.entries = [Entry(kind: .deposit, amount: 5, date: today, note: "A, \"B\"")]
        let portfolio = Portfolio(name: "Private name", goals: [item])
        defer { CSVExport.clear() }
        let csv = try String(contentsOf: CSVExport.write(portfolio), encoding: .utf8)
        XCTAssertFalse(csv.contains(portfolio.name))
        XCTAssertFalse(csv.contains(portfolio.clientID.uuidString))
        XCTAssertTrue(csv.contains("\"'=formula\""))
        XCTAssertTrue(csv.contains("\"A, \"\"B\"\"\""))
    }
}
