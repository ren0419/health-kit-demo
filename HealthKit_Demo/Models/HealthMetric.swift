import Foundation

enum HealthMetricType: String, CaseIterable, Identifiable {
    case stepCount
    case heartRate
    case activeEnergyBurned
    case distanceWalkingRunning
    case bodyMass
    case height
    case sleepAnalysis

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .stepCount:              return "歩数"
        case .heartRate:              return "心拍数"
        case .activeEnergyBurned:     return "消費カロリー"
        case .distanceWalkingRunning: return "歩行・ランニング距離"
        case .bodyMass:               return "体重"
        case .height:                 return "身長"
        case .sleepAnalysis:          return "睡眠時間"
        }
    }

    var unit: String {
        switch self {
        case .stepCount:              return "歩"
        case .heartRate:              return "bpm"
        case .activeEnergyBurned:     return "kcal"
        case .distanceWalkingRunning: return "km"
        case .bodyMass:               return "kg"
        case .height:                 return "cm"
        case .sleepAnalysis:          return "時間"
        }
    }

    var systemImageName: String {
        switch self {
        case .stepCount:              return "figure.walk"
        case .heartRate:              return "heart.fill"
        case .activeEnergyBurned:     return "flame.fill"
        case .distanceWalkingRunning: return "map.fill"
        case .bodyMass:               return "scalemass.fill"
        case .height:                 return "ruler.fill"
        case .sleepAnalysis:          return "moon.fill"
        }
    }

    var accentColor: String {
        switch self {
        case .stepCount:              return "green"
        case .heartRate:              return "red"
        case .activeEnergyBurned:     return "orange"
        case .distanceWalkingRunning: return "blue"
        case .bodyMass:               return "purple"
        case .height:                 return "teal"
        case .sleepAnalysis:          return "indigo"
        }
    }
}

struct HealthMetric: Identifiable {
    let id: HealthMetricType
    let type: HealthMetricType
    let value: Double?
    let formattedValue: String
    let lastUpdated: Date?
}
