import Foundation

enum FaceMath {
    static func cosine(_ a: [Double], _ b: [Double]) -> Double? {
        guard !a.isEmpty, a.count == b.count, a.allSatisfy(\.isFinite), b.allSatisfy(\.isFinite) else { return nil }
        let aa = a.reduce(0) { $0 + $1 * $1 }, bb = b.reduce(0) { $0 + $1 * $1 }
        guard aa > 0, bb > 0, aa.isFinite, bb.isFinite else { return nil }
        let score = zip(a, b).reduce(0) { $0 + $1.0 * $1.1 } / (sqrt(aa) * sqrt(bb))
        return score.isFinite ? min(1, max(-1, score)) : nil
    }
}
