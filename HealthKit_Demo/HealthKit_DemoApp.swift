import SwiftUI

enum AppScreen {
    case connect
    case dashboard
}

@main
struct HealthKit_DemoApp: App {
    @State private var screen: AppScreen = .connect
    private let service: HealthKitServiceProtocol = HealthKitService()

    var body: some Scene {
        WindowGroup {
            switch screen {
            case .connect:
                ConnectView(onAuthorized: { screen = .dashboard }, service: service)
            case .dashboard:
                HealthDashboardView(service: service)
            }
        }
    }
}
