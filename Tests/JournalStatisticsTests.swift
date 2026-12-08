import Testing

@Suite("Journal statistics")
struct JournalStatisticsTests {
    @Test("Perfectly linked series correlate at 1, opposite ones at -1")
    func extremes() throws {
        let rising = (0..<6).map { (Double($0), Double($0) * 2) }
        #expect(abs(try #require(JournalStatistics.correlation(rising)) - 1) < 0.0001)
        let falling = (0..<6).map { (Double($0), -Double($0)) }
        #expect(abs(try #require(JournalStatistics.correlation(falling)) + 1) < 0.0001)
    }

    @Test("Too few days or a flat series give no verdict")
    func edgeCases() {
        #expect(JournalStatistics.correlation([(1, 2), (2, 3)]) == nil)
        #expect(JournalStatistics.correlation(Array(repeating: (3.0, 1.0), count: 8)) == 0)
    }

    @Test("Strength thresholds")
    func strength() {
        #expect(JournalStatistics.strength(of: 0.82) == .strong)
        #expect(JournalStatistics.strength(of: 0.4) == .moderate)
        #expect(JournalStatistics.strength(of: -0.5) == .weak)
    }
}
