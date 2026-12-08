import Foundation

enum JournalStatistics {
    /// Pearson correlation coefficient, or nil when there is too little data to say anything.
    static func correlation(_ pairs: [(Double, Double)], minimumCount: Int = 5) -> Double? {
        guard pairs.count >= minimumCount else { return nil }
        let n = Double(pairs.count)
        let meanX = pairs.map(\.0).reduce(0, +) / n
        let meanY = pairs.map(\.1).reduce(0, +) / n
        var covariance = 0.0, varianceX = 0.0, varianceY = 0.0
        for (x, y) in pairs {
            covariance += (x - meanX) * (y - meanY)
            varianceX += (x - meanX) * (x - meanX)
            varianceY += (y - meanY) * (y - meanY)
        }
        guard varianceX > 0, varianceY > 0 else { return 0 }
        return covariance / (varianceX * varianceY).squareRoot()
    }

    enum Strength { case strong, moderate, weak }

    static func strength(of correlation: Double) -> Strength {
        switch correlation {
        case 0.6...: .strong
        case 0.3..<0.6: .moderate
        default: .weak
        }
    }
}
