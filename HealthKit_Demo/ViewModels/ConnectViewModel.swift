import Foundation
import HealthKit

@Observable
final class ConnectViewModel {
    enum State: Equatable {
        case idle
        case requesting
        case authorized
        case unavailable
        case error(String)

        static func == (lhs: State, rhs: State) -> Bool {
            switch (lhs, rhs) {
            case (.idle, .idle), (.requesting, .requesting),
                 (.authorized, .authorized), (.unavailable, .unavailable):
                return true
            case (.error(let a), .error(let b)):
                return a == b
            default:
                return false
            }
        }
    }

    private(set) var state: State = .idle
    private let service: HealthKitServiceProtocol

    init(service: HealthKitServiceProtocol) {
        self.service = service
        if !service.isHealthDataAvailable() {
            state = .unavailable
        }
    }

    func connect() async {
        guard state != .requesting else { return }
        state = .requesting
        do {
            try await service.requestAuthorization()
            state = .authorized
        } catch {
            state = .error(error.localizedDescription)
        }
    }
}
