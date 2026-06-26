import SwiftUI

struct HealthMetricRowView: View {
    let metric: HealthMetric

    private var accentColor: Color {
        switch metric.type.accentColor {
        case "red":    return .red
        case "orange": return .orange
        case "blue":   return .blue
        case "purple": return .purple
        case "teal":   return .teal
        case "indigo": return .indigo
        default:       return .green
        }
    }

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: metric.type.systemImageName)
                .font(.title2)
                .foregroundStyle(accentColor)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 4) {
                Text(metric.type.displayName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(metric.formattedValue)
                    .font(.title3.bold())
                    .foregroundStyle(metric.value != nil ? .primary : .secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}
