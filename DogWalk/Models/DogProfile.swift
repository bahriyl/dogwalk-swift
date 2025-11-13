import Foundation
import UIKit

struct DogProfile: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var photo: String?
    var photoBase64: String?
    var name: String
    var breed: String?
    var age: Double?
    var weight: Double?
    var specialNotes: String?
    var ownerEmail: String?
    var createdAt: String?
    var updatedAt: String?

    var detailLine: String {
        var parts: [String] = []
        if let age {
            parts.append("\(age.cleanString) yrs")
        }
        if let weight {
            parts.append("\(weight.cleanString) lbs")
        }
        if let notes = specialNotes?.trimmingCharacters(in: .whitespacesAndNewlines), !notes.isEmpty {
            parts.append(notes)
        }
        if parts.isEmpty {
            return "No extra details yet."
        }
        return parts.joined(separator: " | ")
    }

    var uiImage: UIImage? {
        guard let base64 = photoBase64?.strippingDataPrefix(),
              let data = Data(base64Encoded: base64, options: [.ignoreUnknownCharacters]),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }
}

struct DogPayload: Encodable {
    var photoBase64: String?
    var photo: String?
    var name: String
    var breed: String?
    var age: Double?
    var weight: Double?
    var specialNotes: String?
}

private extension Double {
    var cleanString: String {
        let formatter = NumberFormatter()
        formatter.maximumFractionDigits = 1
        formatter.minimumFractionDigits = self.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1
        return formatter.string(from: NSNumber(value: self)) ?? String(self)
    }
}

private extension String {
    func strippingDataPrefix() -> String {
        guard let range = range(of: ",") else { return self }
        if prefix(5).lowercased() == "data:" {
            return String(self[range.upperBound...])
        }
        return self
    }
}
