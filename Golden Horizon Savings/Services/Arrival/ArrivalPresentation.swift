import AdjustSdk
import AdSupport
import AppTrackingTransparency
import Combine
import OSLog
import SwiftUI
import UserNotifications

@MainActor
final class ArrivalPresenter: ObservableObject {

    @Published var destination: URL?
    @Published var preparing = true

    private var task: Task<Void, Never>?
    private var active = false
    private var needsSession = true
    private var sentToken: String?
    private var sentCampaign: String?
    private var ready = false

    private let logger = Logger(
        subsystem: "com.goldenhorizonsavings.app",
        category: "Registration"
    )

    func activate(_ foreground: Bool) {
        guard active != foreground else { return }

        active = foreground

        if foreground {
            refresh()
        }
    }

    func refresh() {
        guard active, task == nil else { return }

        task = Task {
            defer { task = nil }

            if !ready {
                await permissions()
                ready = true
            }

            for _ in 0..<30 {
                if LaunchReceipt.token != nil || Task.isCancelled {
                    break
                }

                try? await Task.sleep(
                    nanoseconds: 500_000_000
                )
            }

            while active,
                  !Task.isCancelled,
                  let token = LaunchReceipt.token,
                  needsSession ||
                  LaunchReceipt.notice != nil ||
                  sentToken != token ||
                  sentCampaign != LaunchReceipt.attribution {

                let opensPage = needsSession ||
                    LaunchReceipt.notice != nil ||
                    destination == nil

                let notice = LaunchReceipt.notice

                let receipt = await collect(
                    token: token,
                    notice: notice
                )

                let campaignSnapshot = LaunchReceipt.attribution

                do {
                    let address = try await ReceiptExchange()
                        .resolve(receipt)

                    needsSession = false
                    sentToken = receipt.token
                    sentCampaign = campaignSnapshot

                    if LaunchReceipt.notice == notice {
                        LaunchReceipt.notice = nil
                    }

                    if let address {
                        LaunchReceipt.destination = address

                        if opensPage {
                            destination = address
                        }
                    }

                } catch {
                    logger.error(
                        "Registration failed: \(String(describing: error), privacy: .private)"
                    )

                    break
                }

                preparing = false
            }

            preparing = false

            if destination == nil {
                destination = LaunchReceipt.destination
            }
        }
    }

    private func permissions() async {
        for _ in 0..<20 {
            if UIApplication.shared.applicationState == .active {
                break
            }

            try? await Task.sleep(
                nanoseconds: 200_000_000
            )
        }

        if UIApplication.shared.applicationState == .active,
           ATTrackingManager.trackingAuthorizationStatus == .notDetermined {

            _ = await Adjust.requestAppTrackingAuthorization()
        }

        let center = UNUserNotificationCenter.current()

        if await center.notificationSettings()
            .authorizationStatus == .notDetermined {

            _ = try? await center.requestAuthorization(
                options: [.alert, .sound, .badge]
            )
        }

        UIApplication.shared.registerForRemoteNotifications()
    }

    private func collect(
        token: String,
        notice: String?
    ) async -> ArrivalReceipt {

        var adid = ""

        if ATTrackingManager.trackingAuthorizationStatus == .authorized {

            async let pending = Adjust.adid(
                withTimeout: 15_000
            )

            ReceiptDelegate.store(
                await Adjust.attribution(
                    withTimeout: 15_000
                )
            )

            adid = await pending ?? ""
        }

        let permitted =
            ATTrackingManager.trackingAuthorizationStatus == .authorized

        if !permitted {
            LaunchReceipt.attribution = nil
        }

        var campaign: [String: Any] = [:]

        if permitted,
           let raw = LaunchReceipt.attribution,
           let source = try? JSONSerialization.jsonObject(
                with: Data(raw.utf8)
           ) as? [String: Any] {

            campaign = source

            let aliases = [
                "trackerToken": "tracker_token",
                "trackerName": "tracker_name",
                "clickLabel": "click_label",
                "costType": "cost_type",
                "costAmount": "cost_amount",
                "costCurrency": "cost_currency"
            ]

            for (key, alias) in aliases {
                if let value = source[alias] ?? source[key] {
                    campaign[key] = value
                    campaign[alias] = value
                }
            }

            campaign["jsonResponse"] = raw
        }

        logger.notice(
            "Registration readiness. ADID: \(!adid.isEmpty), attribution: \(!campaign.isEmpty)"
        )

        return ArrivalReceipt(
            adid: permitted ? adid : "",
            idfa: permitted
                ? ASIdentifierManager.shared()
                    .advertisingIdentifier.uuidString
                : "",
            token: LaunchReceipt.token ?? token,
            campaign: campaign,
            notice: notice
        )
    }
}

struct ArrivalPresentation: View {

    @StateObject private var presenter = ArrivalPresenter()
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ZStack {
            if presenter.destination == nil,
               !presenter.preparing {

                RootView()

            } else {
                ArrivalProgress()
            }
        }
        .onAppear {
            presenter.activate(phase == .active)
        }
        .onChange(of: phase) { value in
            if value == .active || value == .background {
                presenter.activate(value == .active)
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: LaunchReceipt.changed
            )
        ) { _ in
            presenter.refresh()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: LaunchReceipt.selected
            )
        ) { _ in
            presenter.refresh()
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { presenter.destination != nil },
                set: { _ in }
            )
        ) {
            if let destination = presenter.destination {
                ArrivalDocumentPresentation(
                    destination: destination,
                    onClose: {
                        presenter.destination = nil
                    }
                )
                .id(destination)
                .interactiveDismissDisabled()
            }
        }
    }
}

private struct ArrivalDocumentPresentation: View {

    let destination: URL
    let onClose: () -> Void

    @State private var committed: URL?
    @State private var loadingFailed = false
    @State private var reloadID = UUID()

    var body: some View {
        DocumentDeck(
            destination: destination,
            committed: { address in
                committed = address
                loadingFailed = false
            },
            unavailable: {
                loadingFailed = true
            }
        )
        .id(reloadID)
        .overlay {
            if loadingFailed {
                errorView
            } else if committed != destination {
                ArrivalProgress()
                    .allowsHitTesting(false)
            }
        }
        .task(id: reloadID) {
            do {
                try await Task.sleep(
                    nanoseconds: 25_000_000_000
                )

                guard !Task.isCancelled else {
                    return
                }

                if committed != destination {
                    loadingFailed = true
                }

            } catch {
                return
            }
        }
    }

    private var errorView: some View {
        ZStack {
            Color.white
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 42))
                    .foregroundStyle(.secondary)

                Text("Unable to load the page")
                    .font(.headline)

                Text("Please check your connection and try again.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    committed = nil
                    loadingFailed = false
                    reloadID = UUID()
                } label: {
                    Text("Try Again")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button("Close") {
                    onClose()
                }
                .buttonStyle(.bordered)
            }
            .padding(32)
            .frame(maxWidth: 340)
        }
    }
}

struct ArrivalProgress: View {

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @State private var rotating = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(
                        red: 0.95,
                        green: 0.97,
                        blue: 0.99
                    ),
                    .white,
                    Color(
                        red: 0.91,
                        green: 0.94,
                        blue: 0.97
                    )
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 26) {
                ZStack {
                    Circle()
                        .stroke(
                            Color.black.opacity(0.04),
                            lineWidth: 1
                        )
                        .frame(
                            width: 106,
                            height: 106
                        )

                    Circle()
                        .trim(from: 0, to: 0.72)
                        .stroke(
                            AngularGradient(
                                colors: [
                                    .clear,
                                    Color(
                                        red: 0.31,
                                        green: 0.44,
                                        blue: 0.57
                                    )
                                ],
                                center: .center
                            ),
                            style: StrokeStyle(
                                lineWidth: 3,
                                lineCap: .round
                            )
                        )
                        .frame(
                            width: 72,
                            height: 72
                        )
                        .rotationEffect(
                            .degrees(rotating ? 360 : 0)
                        )
                }

                VStack(spacing: 8) {
                    Text("Preparing your connection")
                        .font(
                            .system(
                                size: 21,
                                weight: .medium,
                                design: .rounded
                            )
                        )

                    Text("Please wait a moment")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(
                    Color(
                        red: 0.18,
                        green: 0.24,
                        blue: 0.30
                    )
                )
            }
            .padding(28)
            .multilineTextAlignment(.center)
        }
        .onAppear {
            guard !reduceMotion else { return }

            withAnimation(
                .linear(duration: 1.8)
                    .repeatForever(autoreverses: false)
            ) {
                rotating = true
            }
        }
    }
}
