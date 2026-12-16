import Foundation
import SwiftUI

enum CSVExport {
    private static var url: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("Golden Horizon Savings.csv")
    }

    private static func field(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        let protect = value.trimmed.first.map { "=+-@".contains($0) } ?? false
        return "\"" + (protect ? "'" : "") + escaped + "\""
    }

    static func write(_ data: Portfolio) throws -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = .savings
        formatter.dateFormat = "yyyy-MM-dd"
        var lines = ["Type,Goal ID,Name,Currency,Category,Status,Created,Target,Saved,Monthly,Deadline,Description,Entry ID,Date,Amount,Note"]
        for goal in data.goals {
            let common = [goal.id.uuidString, field(goal.title), data.currency.rawValue]
            let status = goal.archived ? "Archived" : (goal.complete ? "Completed" : "Active")
            let details = [goal.category.rawValue, status, formatter.string(from: goal.created),
                           goal.target.description, goal.saved.description, goal.monthly.description,
                           goal.deadline.map(formatter.string(from:)) ?? "", field(goal.notes)]
            lines.append((["Goal"] + common + details + ["", "", "", ""]).joined(separator: ","))
            for entry in goal.entries.sorted(by: { $0.date < $1.date }) {
                let values = [entry.id.uuidString, formatter.string(from: entry.date), entry.signed.description, field(entry.note)]
                let prefix = [entry.kind.rawValue] + common + Array(repeating: "", count: details.count)
                lines.append((prefix + values).joined(separator: ","))
            }
        }
        let csv = "\u{FEFF}" + lines.joined(separator: "\r\n")
        try Data(csv.utf8).write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }

    static func clear() { try? FileManager.default.removeItem(at: url) }
}

struct ExportSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
