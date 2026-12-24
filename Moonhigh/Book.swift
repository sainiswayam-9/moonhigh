import Foundation
import Combine
struct Folder: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
}
struct Media: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var path: String { id.uuidString + "." + (name as NSString).pathExtension }
}
struct Memo: Identifiable, Codable, Equatable {
    var id = UUID()
    var folder: UUID?
    var title = ""
    var body = ""
    var files = [Media]()
    var created = Date.now
    var updated = Date.now
    var label: String { title.isEmpty ? (body.isEmpty ? files.first?.name ?? "Untitled" : String(body.prefix(48))) : title }
}
struct Shelf: Codable,Equatable {
    var folders = [Folder]()
    var notes = [Memo]()
    mutating func removeFolder(_ id: UUID) {
        folders.removeAll { $0.id == id }
        for i in notes.indices where notes[i].folder == id { notes[i].folder = nil }
    }
    mutating func save(_ note: Memo) {
        notes.removeAll { $0.id == note.id }
        notes.insert(note,at:0)
    }
    func matching(_ folder: UUID?,_ query:String) -> [Memo] {
        notes.filter { n in
            (folder == nil || n.folder == folder) && (query.isEmpty || ([n.title,n.body]+n.files.map(\.name)).contains { $0.localizedCaseInsensitiveContains(query) })
        }
    }
}

extension Date {
    var day: Date { Calendar.current.startOfDay(for: self) }
    func offset(_ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: day)! }
    var key: String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year,.month,.day], from: self)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    var minute: Int { Calendar.current.component(.hour, from: self)*60 + Calendar.current.component(.minute, from: self) }
    func at(_ minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes/60, minute: minutes%60, second: 0, of: self)!
    }
}

struct Todo: Codable, Identifiable, Equatable {
    var id = UUID()
    var title = ""
    var start = Date.now.key
    var daily = false
    var minute: Int?
    var message = ""
    var checked = Set<String>()
    var skipped = Set<String>()
    func occurs(_ date: Date) -> Bool {
        (start == date.key || (daily && start < date.key)) && !skipped.contains(date.key)
    }
    mutating func toggle(_ date: Date) {
        if checked.remove(date.key) == nil { checked.insert(date.key) }
    }
}
enum Kind: String, CaseIterable, Codable {
    case note = "Note", meeting = "Meeting", learning = "Learning", song = "Song"
    var symbol: String {
        switch self {
        case .note: return "pencil.line"
        case .meeting: return "person.2"
        case .learning: return "lightbulb"
        case .song: return "music.note"
        }
    }
}

struct Entry: Identifiable, Codable, Equatable {
    var id = UUID()
    var body = ""
    var kind = Kind.note
    var page = Date.now.key
    var added = Date.now
    var edited: Date?
}

struct AlertPlan: Equatable {
    let id: String
    let when: Date
    let title: String
    let body: String
}

struct Book: Codable, Equatable {
    var notebook: Shelf?
    var todos = [Todo]()
    var entries = [Entry]()
    var name = ""
    var privateAlerts = true
    var reflection: Int?
    func list(_ date: Date) -> [Todo] {
        todos.filter { $0.occurs(date) }.sorted { ($0.minute ?? 1440) < ($1.minute ?? 1440) }
    }
    func unfinished(before date: Date) -> [Todo] {
        todos.filter { !$0.daily && $0.start < date.key && !$0.checked.contains($0.start) }
            .sorted { $0.start > $1.start }
    }
    func notes(_ date: Date, query: String) -> [Entry] {
        entries.filter {
            query.isEmpty ? $0.page == date.key :
            ($0.body.localizedCaseInsensitiveContains(query) || $0.kind.rawValue.localizedCaseInsensitiveContains(query))
        }.sorted { $0.added > $1.added }
    }
    mutating func save(_ task: Todo) {
        if let i = todos.firstIndex(where: { $0.id == task.id }) { todos[i] = task }
        else { todos.append(task) }
    }
    mutating func save(_ entry: Entry, now: Date = .now) {
        var e = entry
        if let i = entries.firstIndex(where: { $0.id == e.id }) {
            e.added = entries[i].added
            e.edited = now
            entries[i] = e
        } else {
            e.added = now
            entries.append(e)
        }
    }
    func plans(now: Date) -> [AlertPlan] {
        var result = [AlertPlan]()
        let greeting = name.isEmpty ? "" : "\(name), "
        for task in todos {
            guard let minute = task.minute else { continue }
            let firstDay: Date
            if task.start > now.key {
                let parts = task.start.split(separator: "-").compactMap { Int($0) }
                guard parts.count == 3, let start = Calendar(identifier: .gregorian).date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { continue }
                firstDay = start
            } else { firstDay = now }
            for n in 0..<(task.daily ? 60 : 1) {
                let day = firstDay.offset(n)
                guard task.occurs(day), !task.checked.contains(day.key), day.at(minute) > now else { continue }
                let title = privateAlerts ? "Moonhigh" : task.title
                let detail = privateAlerts || task.message.isEmpty ? "time for a task on your list." : task.message
                result.append(AlertPlan(id: task.id.uuidString + "/" + day.key, when: day.at(minute), title: title, body: greeting.isEmpty ? detail.prefix(1).uppercased() + String(detail.dropFirst()) : greeting + detail))
            }
        }
        return result.sorted { $0.when < $1.when }
    }
}

@MainActor final class Library: ObservableObject {
    static let shared = Library()
    @Published private(set) var book = Book()
    @Published var problem: String?
    @Published var route: Date?
    @Published var journalRoute = false
    let url: URL
    private var unreadable = false
    init(file: URL? = nil) {
        let testing = ProcessInfo.processInfo.arguments.contains("-sandboxUI")
        url = file ?? URL.documentsDirectory.appending(path: testing ? "ui-tests.json" : "moonhigh.json")
        if testing && ProcessInfo.processInfo.arguments.contains("-fresh") && file == nil {
            try? FileManager.default.removeItem(at: url)
        }
        if FileManager.default.fileExists(atPath: url.path) {
            do { book = try JSONDecoder().decode(Book.self, from: Data(contentsOf: url)) }
            catch {
                unreadable = true
                problem = "Unable to read your saved data. The original file is protected from changes. Unlock and reopen Moonhigh."
            }
        }
    }
    func write(_ change: (inout Book) -> Void) throws {
        guard !unreadable else { throw CocoaError(.fileReadCorruptFile) }
        var copy = book
        change(&copy)
        try JSONEncoder().encode(copy).write(to: url, options: [.atomic, .completeFileProtection])
        book = copy
    }
    @discardableResult func change(_ change: (inout Book) -> Void) -> Bool {
        do { try write(change); return true }
        catch { problem = "Changes could not be saved. \(error.localizedDescription)"; return false }
    }
}
