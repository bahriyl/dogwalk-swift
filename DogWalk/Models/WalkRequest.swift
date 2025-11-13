// Models/WalkRequest.swift
import Foundation

struct WalkRequest: Identifiable, Hashable {
    let id = UUID()
    var pet: Pet
    var district: String
    var date: Date
    var timeLabel: String     // e.g. "2:00 PM"
    var durationMinutes: Int  // e.g. 30
    var notes: String
    var estimatedPrice: Decimal
}
