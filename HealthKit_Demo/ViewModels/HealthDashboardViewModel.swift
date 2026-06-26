import Foundation

@Observable
final class HealthDashboardViewModel {
    private(set) var metrics: [HealthMetric] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let service: HealthKitServiceProtocol

    init(service: HealthKitServiceProtocol) {
        self.service = service
    }

    func loadMetrics() async {
        isLoading = true
        errorMessage = nil
        do {
            let raw = try await service.fetchMetrics()
            metrics = HealthMetricType.allCases.map { type in
                let value = raw[type] ?? nil
                return HealthMetric(
                    id: type,
                    type: type,
                    value: value,
                    formattedValue: formatted(value, for: type),
                    lastUpdated: value != nil ? Date() : nil
                )
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func formatted(_ value: Double?, for type: HealthMetricType) -> String {
        guard let value else { return "データなし" }
        switch type {
        case .stepCount:
            return "\(Int(value)) \(type.unit)"
        case .heartRate:
            return "\(Int(value)) \(type.unit)"
        case .activeEnergyBurned:
            return String(format: "%.1f \(type.unit)", value)
        case .distanceWalkingRunning:
            return String(format: "%.2f \(type.unit)", value)
        case .bodyMass:
            return String(format: "%.1f \(type.unit)", value)
        case .height:
            return String(format: "%.1f \(type.unit)", value)
        case .sleepAnalysis:
            return String(format: "%.1f \(type.unit)", value)
        }
    }
}
