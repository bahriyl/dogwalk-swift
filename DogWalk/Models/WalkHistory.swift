// Models/WalkHistory.swift
import Foundation

enum WalkHistoryStatus: String, Codable, Hashable {
    case scheduled, completed, canceled
}

struct WalkHistoryItem: Identifiable, Hashable {
    let id = UUID()
    var walkerName: String
    var petPhoto: String?      // asset name
    var date: Date
    var durationMin: Int
    var status: WalkHistoryStatus
    var rated: Bool = false
}
