// DesignSystem/Colors.swift
import SwiftUI

extension Color {
    // from HTML design tokens
    static let appPrimary   = Color(hex: "#A7D8FF")   // Save btn, focus ring
    static let appBG        = Color(hex: "#FFFDF5")   // screen background
    static let textPrimary  = Color(hex: "#4F4F4F")
    static let textSecondary = Color(hex: "#BDBDBD")  // placeholders
    static let fieldBorder  = Color(hex: "#E0E0E0")
    static let surface      = Color.white
    static let peachCTA    = Color(hex: "#FFDAB9")   // Find Walkers button
    static let tealPill    = Color(hex: "#9ADAE3")   // selected time
    static let cardStroke  = Color(hex: "#E8E3DE")
    static let warmBG      = Color(hex: "#FCF9F3")   // screen bg
    static let coralAction = Color(hex: "#F27C78")   // Accept Walk button
    static let mintChip    = Color(hex: "#B8E3CF")   // selected district chip (soft green)
    static let petMint  = Color(hex: "#DFF4E9")   // mint row bg
    static let petBlue  = Color(hex: "#D9ECFF")   // blue row bg
    static let softTeal   = Color(hex: "88D4C3")   // FAB “Add Dog”
    static let statusGreen  = Color(hex: "#CDEFD8")
    static let statusRed    = Color(hex: "#F8D5D5")
    static let statusBlue   = Color(hex: "#D8EAFB")
    // Dashboard (dark)
    static let dashBG       = Color(hex: "#0E1A1A")
    static let dashCard     = Color(hex: "#1B2626")
    static let dashCardHi   = Color(hex: "#222E2E")
    static let dashText     = Color.white.opacity(0.92)
    static let dashSubText  = Color.white.opacity(0.65)
    static let dashAccent   = Color(hex: "#FF8C66") // coral line & accents
    static let dashAccentDim = Color.white.opacity(0.12)
    static let white = Color(hex: "#FFFFFF")
    static let black = Color(hex: "#000000")
}

extension Color {
    init(hex: String) {
        var s = hex
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r = Double((v >> 16) & 0xFF) / 255.0
        let g = Double((v >> 8) & 0xFF) / 255.0
        let b = Double(v & 0xFF) / 255.0
        self = Color(red: r, green: g, blue: b)
    }
}
