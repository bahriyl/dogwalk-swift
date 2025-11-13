import SwiftUI

public struct Avatar: View {
    public let symbol: String
    public let size: CGFloat

    public init(symbol: String, size: CGFloat) {
        self.symbol = symbol
        self.size = size
    }

    public var body: some View {
        ZStack {
            Circle()
                .fill(Color(.systemGray5))
            Image(systemName: symbol)
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color(.systemGray))
                .padding(size * 0.22)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Avatar")
    }
}

#Preview {
    VStack(spacing: 16) {
        Avatar(symbol: "person.circle.fill", size: 36)
        Avatar(symbol: "dog.fill", size: 48)
    }
    .padding()
}
