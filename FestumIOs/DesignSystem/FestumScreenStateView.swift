import SwiftUI

struct FestumScreenStateView: View {
    enum Kind {
        case loading(String)
        case empty(title: String, message: String, systemImage: String)
        case error(title: String, message: String, systemImage: String)
        case success(title: String, message: String, systemImage: String)
    }

    let kind: Kind
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            icon

            VStack(spacing: 6) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var icon: some View {
        switch kind {
        case .loading:
            ProgressView()
                .controlSize(.large)
                .frame(width: 58, height: 58)
        case .empty(_, _, let systemImage),
             .error(_, _, let systemImage),
             .success(_, _, let systemImage):
            Image(systemName: systemImage)
                .font(.title2.weight(.semibold))
                .foregroundStyle(iconColor)
                .frame(width: 58, height: 58)
                .background(iconColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private var iconColor: Color {
        switch kind {
        case .error:
            return .red
        case .success:
            return .green
        default:
            return FestumColor.primary
        }
    }

    private var title: String {
        switch kind {
        case .loading(let value):
            return value
        case .empty(let value, _, _),
             .error(let value, _, _),
             .success(let value, _, _):
            return value
        }
    }

    private var message: String {
        switch kind {
        case .loading:
            return "Estamos preparando la informacion."
        case .empty(_, let value, _),
             .error(_, let value, _),
             .success(_, let value, _):
            return value
        }
    }
}
