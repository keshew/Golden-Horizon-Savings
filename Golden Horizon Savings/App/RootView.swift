import Combine
import SwiftUI

enum Destination: Hashable {
    case goal(UUID), activity(UUID?), achievements
}

enum Modal: Identifiable {
    case goal(SavingsGoal?)
    case duplicate(SavingsGoal)
    case contribution(SavingsGoal?, Entry.Kind, Entry?)
    case forecast(SavingsGoal?)
    case reminders
    case replay
    case export(URL)

    var id: String {
        switch self {
        case .goal: return "goal"
        case .duplicate: return "duplicate"
        case .contribution: return "entry"
        case .forecast: return "forecast"
        case .reminders: return "reminders"
        case .replay: return "replay"
        case .export: return "export"
        }
    }
}

@MainActor
final class Navigator: ObservableObject {
    @Published var path: [Destination] = []
    @Published var modal: Modal?
    @Published var tab = HomeTab.overview
    @Published var goalFilter = GoalFilter.active
}

struct RootView: View {
    @EnvironmentObject private var store: SavingsStore

    var body: some View {
        if store.unavailable {
            VStack {
                EmptyPanel(icon: "lock", title: "Savings unavailable",
                           message: "We couldn’t open your records. Your file has been left untouched. Unlock your device and try again.")
                ActionButton(title: "Try again") { store.load() }
            }.padding().foregroundColor(.ink).background(Color.canvas.ignoresSafeArea())
        } else if store.data.onboarded {
            MainNavigation().id(store.data.clientID)
        } else {
            WelcomeView(currency: store.currency)
        }
    }
}

private struct MainNavigation: View {
    @StateObject private var nav = Navigator()
    @State private var presentingAward = false
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        NavigationStack(path: $nav.path) {
            ZStack {
                Color.canvas.ignoresSafeArea()
                Group {
                    switch nav.tab {
                    case .overview: OverviewView()
                    case .goals: GoalsView()
                    case .insights: InsightsView()
                    case .profile: ProfileView()
                    }
                }.transition(.opacity)
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) { TabDock(selection: $nav.tab) }
            .navigationDestination(for: Destination.self) { destination in
                Group {
                    switch destination {
                    case .goal(let id): GoalDetailView(id: id)
                    case .activity(let id): ActivityView(goalID: id)
                    case .achievements: AchievementsView()
                    }
                }.navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            }
        }
        .accessibilityHidden(presentingAward)
        .sheet(item: $nav.modal, onDismiss: {
            CSVExport.clear()
            presentingAward = store.celebration != nil
        }) { modal in
            switch modal {
            case .goal(let goal): GoalEditor(existing: goal)
            case .duplicate(let source): GoalEditor(existing: source.duplicate(), duplicate: true)
            case let .contribution(goal, kind, entry):
                ContributionView(goal: goal, kind: kind, entry: entry, goals: store.goals)
            case .forecast(let goal): ForecastView(goal: goal)
            case .reminders: ReminderView(reminder: store.data.reminder)
            case .replay: WelcomeView(currency: store.currency, replay: true)
            case .export(let url): ExportSheet(url: url)
            }
        }
        .overlay {
            if presentingAward, let goal = store.celebration {
                CelebrationView(goal: goal).transition(reduced ? .opacity : .scale(scale: 0.94).combined(with: .opacity))
            }
        }
        .onChange(of: store.celebration?.id) { id in
            if id == nil { presentingAward = false }
        }
        .animation(reduced ? nil : .easeOut(duration: 0.33), value: presentingAward)
        .environmentObject(nav)
    }
}
