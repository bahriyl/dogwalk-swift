import SwiftUI

public enum UserRole: String, Codable, Hashable, CaseIterable, Identifiable {
    case owner
    case walker

    public var id: String { rawValue }

    var title: String {
        switch self {
        case .owner: return "Pet Owner"
        case .walker: return "Walker"
        }
    }

    var systemImage: String {
        switch self {
        case .owner: return "pawprint"
        case .walker: return "figure.walk"
        }
    }
}
