import CoreGraphics

/// Ringmaat; waarden komen uit `shared/glowcursor-tokens.json` (`ringSizes`).
enum RingSize: String, CaseIterable {
    case S, M, L, XL

    var diameter: CGFloat {
        switch self {
        case .S: return 60
        case .M: return 90
        case .L: return 130
        case .XL: return 180
        }
    }

    var lineWidth: CGFloat {
        switch self {
        case .S: return 3
        case .M: return 4
        case .L: return 5
        case .XL: return 6
        }
    }

    var glowRadius: CGFloat {
        switch self {
        case .S: return 8
        case .M: return 12
        case .L: return 16
        case .XL: return 20
        }
    }

    /// S → M → L → XL → S
    var next: RingSize {
        let all = RingSize.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }

    /// v1-diameters 40 en 60 → S, 90 → M; anders dichtstbijzijnde maat,
    /// bij gelijke afstand de grotere.
    static func migrated(fromLegacyDiameter d: Double) -> RingSize {
        if d <= 60 { return .S }
        var best = RingSize.S
        var bestDistance = Double.infinity
        for size in allCases {
            let distance = abs(Double(size.diameter) - d)
            if distance <= bestDistance { best = size; bestDistance = distance }
        }
        return best
    }
}
