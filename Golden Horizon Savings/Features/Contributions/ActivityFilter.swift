import Foundation

struct ActivityFilter {
    var kind: Entry.Kind?
    var period = Period.all
    var search = ""

    func apply(to records: [Record], today: Date) -> [Record] {
        let term = search.trimmed
        let first = period.firstMonth(today: today, earliest: records.last?.entry.date)
        return records.filter { record in
            let entry = record.entry
            guard entry.date >= first, kind == nil || kind == entry.kind else { return false }
            return term.isEmpty || entry.note.localizedStandardContains(term) || record.goal.title.localizedStandardContains(term)
        }
    }
}
