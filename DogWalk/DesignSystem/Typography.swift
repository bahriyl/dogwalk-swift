// DesignSystem/Typography.swift
import SwiftUI

enum AppFont {
    // якщо додаси "Plus Jakarta Sans" у проект — заміниш на .custom(...)
    static let h1   = Font.system(.title2, design: .rounded).weight(.bold)
    static let label = Font.system(.body, design: .rounded).weight(.medium)
    static let body = Font.system(.body, design: .rounded)
    static let button = Font.system(.title3, design: .rounded).weight(.bold)
    static let nav = Font.system(.headline, design: .rounded).weight(.bold)
}
