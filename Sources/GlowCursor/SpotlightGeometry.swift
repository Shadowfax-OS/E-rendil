import CoreGraphics

enum SpotlightPreset: String, CaseIterable {
    case klein = "Klein", middel = "Middel", groot = "Groot", breed = "Breed"

    static let defaultPreset: SpotlightPreset = .middel

    var size: CGSize {
        switch self {
        case .klein: return CGSize(width: 360, height: 220)
        case .middel: return CGSize(width: 560, height: 340)
        case .groot: return CGSize(width: 800, height: 450)
        case .breed: return CGSize(width: 1100, height: 240)
        }
    }
}

enum SpotlightMode { case follow, pinned }

enum SpotlightStyle: String { case dim, frosted }

/// Pure geometrie voor de rechthoekige spotlight (AppKit-coördinaten, punten).
enum SpotlightGeometry {
    static let minSize = CGSize(width: 120, height: 80)
    static let resizeStep: CGFloat = 40
    static let cornerRadius: CGFloat = 14
    static let borderWidth: CGFloat = 1.5
    static let borderOpacity: CGFloat = 0.6
    static let frostedDim: CGFloat = 0.20
    static let dimLevels: [(name: String, opacity: CGFloat)] = [
        (name: "Licht", opacity: 0.35),
        (name: "Middel", opacity: 0.55),
        (name: "Sterk", opacity: 0.75),
    ]

    static func rect(centeredOn p: CGPoint, size: CGSize) -> CGRect {
        CGRect(x: p.x - size.width / 2, y: p.y - size.height / 2, width: size.width, height: size.height)
    }

    /// Clamp per dimensie op [min, scherm]; bij een scherm kleiner dan min wint min.
    static func resized(_ size: CGSize, dw: CGFloat, dh: CGFloat, screen: CGSize) -> CGSize {
        CGSize(width: max(minSize.width, min(size.width + dw, screen.width)),
               height: max(minSize.height, min(size.height + dh, screen.height)))
    }

    static func rect(fromDrag a: CGPoint, to b: CGPoint) -> CGRect? {
        let r = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
        guard r.width >= minSize.width, r.height >= minSize.height else { return nil }
        return r
    }

    /// Schermrechthoek + (optioneel) afgerond gat; bedoeld voor even-odd fill.
    static func holePath(screenBounds: CGRect, hole: CGRect?, cornerRadius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.addRect(screenBounds)
        if let hole {
            let r = max(0, min(cornerRadius, min(hole.width, hole.height) / 2))
            path.addRoundedRect(in: hole, cornerWidth: r, cornerHeight: r)
        }
        return path
    }
}
