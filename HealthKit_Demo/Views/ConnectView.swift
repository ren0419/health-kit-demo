import SwiftUI

struct ConnectView: View {
    @State private var viewModel: ConnectViewModel
    let onAuthorized: () -> Void

    init(onAuthorized: @escaping () -> Void, service: HealthKitServiceProtocol) {
        self.onAuthorized = onAuthorized
        _viewModel = State(initialValue: ConnectViewModel(service: service))
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.red)

                Text("HealthKit デモ")
                    .font(.largeTitle.bold())

                Text("このアプリはHealthKitと連携して\n健康データを表示します。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 16) {
                switch viewModel.state {
                case .unavailable:
                    Label("このデバイスではHealthKitを利用できません", systemImage: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                case .requesting:
                    ProgressView("アクセスを要求中...")

                case .authorized:
                    EmptyView()

                case .error(let message):
                    VStack(spacing: 12) {
                        Label(message, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                        connectButton
                    }

                case .idle:
                    connectButton
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding()
        .onChange(of: viewModel.state) { _, newState in
            if case .authorized = newState {
                onAuthorized()
            }
        }
    }

    private var connectButton: some View {
        Button {
            Task { await viewModel.connect() }
        } label: {
            Label("HealthKitと接続する", systemImage: "heart.fill")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(.red)
    }
}
