// Models/Pet.swift
import Foundation
import UIKit

struct Pet: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var breed: String
    var ageYears: Int
    var photoName: String? = nil
    var uiImage: UIImage? = nil
}
