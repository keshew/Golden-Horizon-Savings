import Combine
import SwiftUI

@main
struct GoldenHorizonApp: App {
    @UIApplicationDelegateAdaptor(ReceiptDelegate.self) private var receiptDelegate
    @StateObject private var store = SavingsStore()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ArrivalPresentation()
                .environmentObject(store)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.calendar, .savings)
                .preferredColorScheme(scheme)
                .tint(.highlight)
                .onAppear { CSVExport.clear() }
                .onChange(of: phase) { value in
                    if value == .active {
                        store.refreshDay()
                        if store.unavailable { store.load() }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                    store.refreshDay()
                }
        }
    }

    private var scheme: ColorScheme? {
        switch store.data.appearance {
        case .midnight: return .dark
        case .daylight: return .light
        case .system: return nil
        }
    }
}
