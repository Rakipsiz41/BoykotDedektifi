import SwiftUI

struct UpdateBanner: View {
    enum Style {
        case progress
        case error
    }

    private var isError: Bool {
        if case .error = style { return true }
        return false
    }

    let text: String
    let style: Style
    var retry: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 10) {
            if isError {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.boycottRed)
            } else {
                ProgressView()
                    .scaleEffect(0.8)
            }

            Text(text)
                .font(.footnote)
                .foregroundColor(.primary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 4)

            if let retry, isError {
                Button("Dene", action: retry)
                    .font(.footnote)
                    .fontWeight(.semibold)
                    .foregroundColor(.boycottRed)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            (isError ? Color.boycottRed : Color.accentColor)
                .opacity(0.09)
        )
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(Color.primary.opacity(0.08)),
            alignment: .bottom
        )
    }
}
