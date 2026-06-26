import SwiftUI

struct HealthDashboardView: View {
    @State private var viewModel: HealthDashboardViewModel

    init(service: HealthKitServiceProtocol) {
        _viewModel = State(initialValue: HealthDashboardViewModel(service: service))
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    ProgressView("データを取得中...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = viewModel.errorMessage {
                    ContentUnavailableView(
                        "データ取得エラー",
                        systemImage: "exclamationmark.triangle.fill",
                        description: Text(error)
                    )
                } else {
                    List(viewModel.metrics) { metric in
                        HealthMetricRowView(metric: metric)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("健康データ")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await viewModel.loadMetrics() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(viewModel.isLoading)
                }
            }
        }
        .task {
            await viewModel.loadMetrics()
        }
    }
}
