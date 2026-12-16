import Foundation

struct PortfolioFile {
    var url: URL?

    private func location() throws -> URL {
        if let url { return url }
        return try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: true)
            .appendingPathComponent("Savings.json")
    }

    func read() throws -> Portfolio {
        do {
            let data = try Data(contentsOf: location())
            let portfolio = try JSONDecoder().decode(Portfolio.self, from: data)
            try portfolio.validate()
            return portfolio
        } catch CocoaError.fileReadNoSuchFile {
            let portfolio = Portfolio()
            try write(portfolio)
            return portfolio
        }
    }

    func write(_ portfolio: Portfolio) throws {
        try portfolio.validate()
        let data = try JSONEncoder().encode(portfolio)
        try data.write(to: location(), options: [.atomic, .completeFileProtection])
    }
}
