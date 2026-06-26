import HealthKit
import Foundation

protocol HealthKitServiceProtocol {
    func isHealthDataAvailable() -> Bool
    func requestAuthorization() async throws
    func fetchMetrics() async throws -> [HealthMetricType: Double?]
}

final class HealthKitService: HealthKitServiceProtocol {
    private let healthStore = HKHealthStore()

    private var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        let quantityIdentifiers: [HKQuantityTypeIdentifier] = [
            .stepCount, .heartRate, .activeEnergyBurned, .distanceWalkingRunning, .bodyMass, .height
        ]
        for id in quantityIdentifiers {
            if let type = HKObjectType.quantityType(forIdentifier: id) {
                types.insert(type)
            }
        }
        if let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleepType)
        }
        return types
    }

    nonisolated func isHealthDataAvailable() -> Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    nonisolated func requestAuthorization() async throws {
        try await healthStore.requestAuthorization(toShare: [], read: readTypes)
    }

    nonisolated func fetchMetrics() async throws -> [HealthMetricType: Double?] {
        try await withThrowingTaskGroup(of: (HealthMetricType, Double?).self) { group in
            group.addTask { (.stepCount, try await self.fetchCumulativeSum(for: .stepCount, unit: .count())) }
            group.addTask { (.heartRate, try await self.fetchMostRecent(for: .heartRate, unit: HKUnit.count().unitDivided(by: .minute()))) }
            group.addTask { (.activeEnergyBurned, try await self.fetchCumulativeSum(for: .activeEnergyBurned, unit: .kilocalorie())) }
            group.addTask { (.distanceWalkingRunning, try await self.fetchCumulativeSum(for: .distanceWalkingRunning, unit: .meterUnit(with: .kilo))) }
            group.addTask { (.bodyMass, try await self.fetchLatestSample(for: .bodyMass, unit: .gramUnit(with: .kilo))) }
            group.addTask { (.height, try await self.fetchLatestSample(for: .height, unit: .meterUnit(with: .centi))) }
            group.addTask { (.sleepAnalysis, try await self.fetchSleepDuration()) }

            var results: [HealthMetricType: Double?] = [:]
            for try await (type, value) in group {
                results[type] = value
            }
            return results
        }
    }

    private nonisolated func fetchCumulativeSum(
        for identifier: HKQuantityTypeIdentifier,
        unit: HKUnit
    ) async throws -> Double? {
        guard let quantityType = HKQuantityType.quantityType(forIdentifier: identifier) else {
            return nil
        }
        let predicate = HKQuery.predicateForSamples(
            withStart: Calendar.current.startOfDay(for: Date()),
            end: Date(),
            options: .strictStartDate
        )
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: quantityType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = statistics?.sumQuantity()?.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            healthStore.execute(query)
        }
    }

    private nonisolated func fetchMostRecent(
        for identifier: HKQuantityTypeIdentifier,
        unit: HKUnit
    ) async throws -> Double? {
        guard let quantityType = HKQuantityType.quantityType(forIdentifier: identifier) else {
            return nil
        }
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: quantityType,
                quantitySamplePredicate: nil,
                options: .discreteMostRecent
            ) { _, statistics, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = statistics?.mostRecentQuantity()?.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            healthStore.execute(query)
        }
    }

    private nonisolated func fetchLatestSample(
        for identifier: HKQuantityTypeIdentifier,
        unit: HKUnit
    ) async throws -> Double? {
        guard let quantityType = HKQuantityType.quantityType(forIdentifier: identifier) else {
            return nil
        }
        return try await withCheckedThrowingContinuation { continuation in
            let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: quantityType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            healthStore.execute(query)
        }
    }

    private nonisolated func fetchSleepDuration() async throws -> Double? {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return nil
        }
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let lastNightStart = calendar.date(byAdding: .hour, value: -16, to: startOfToday)!
        let predicate = HKQuery.predicateForSamples(
            withStart: lastNightStart,
            end: now,
            options: .strictStartDate
        )
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let asleepValues: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue
                ]
                let totalSeconds = (samples as? [HKCategorySample])?
                    .filter { asleepValues.contains($0.value) }
                    .reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }
                if let totalSeconds, totalSeconds > 0 {
                    continuation.resume(returning: totalSeconds / 3600.0)
                } else {
                    continuation.resume(returning: nil)
                }
            }
            healthStore.execute(query)
        }
    }
}
