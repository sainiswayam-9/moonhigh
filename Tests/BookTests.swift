import XCTest
import UserNotifications
@testable import Moonhigh

final class BookTests: XCTestCase {
    let day = Date.now.day
    func testDailyResetSkipAndDelete() {
        var b = Book()
        var t = Todo(title: "Review", start: day.key, daily: true, minute: 600)
        b.save(t)
        XCTAssertTrue(b.list(day.offset(-1)).isEmpty)
        XCTAssertEqual(b.list(day).count,1)
        t.toggle(day)
        b.save(t)
        XCTAssertEqual(b.plans(now: day).first?.when,day.offset(1).at(600))
        t.toggle(day)
        t.skipped.insert(day.offset(1).key)
        b.save(t)
        XCTAssertEqual(b.plans(now: day)[1].when,day.offset(2).at(600))
        b.todos.removeAll()
        XCTAssertTrue(b.plans(now: day).isEmpty)
    }
    func testUnfinished() {
        var b = Book()
        var old = Todo(title: "Follow up", start: day.offset(-1).key)
        b.save(old)
        b.save(Todo(title: "Routine", start: old.start, daily: true))
        XCTAssertEqual(b.unfinished(before: day),[old])
        old.toggle(day.offset(-1))
        b.save(old)
        XCTAssertTrue(b.unfinished(before: day).isEmpty)
    }
    func testJournalSearchAndTimestamps() {
        var b = Book()
        var e = Entry(body: "Read", kind: .learning)
        b.save(e,now: day)
        e.body = "Read Swift"
        b.save(e,now: day.at(600))
        XCTAssertEqual(b.entries.first?.added,day)
        XCTAssertEqual(b.entries.first?.edited,day.at(600))
        XCTAssertEqual(b.notes(day.offset(1),query:"swift").count,1)
        XCTAssertEqual(b.notes(day,query:"Learning").count,1)
        XCTAssertTrue(b.notes(day.offset(1),query:"").isEmpty)
    }
    @MainActor func testRequests() {
        var b = Book()
        var t = Todo(title: "Meeting", minute: 545, message: "open agenda")
        b.save(t)
        b.name = "Alex"
        let alert = Reminders.requests(b, now: day).first!
        XCTAssertEqual(alert.content.title,"Moonhigh")
        XCTAssertFalse(alert.content.body.contains("agenda"))
        XCTAssertEqual((alert.trigger as? UNCalendarNotificationTrigger)?.dateComponents.minute,5)
        b.privateAlerts = false
        t.minute = 630
        b.save(t)
        let changed = Reminders.requests(b,now:day).first!
        XCTAssertEqual(changed.identifier,alert.identifier)
        XCTAssertEqual(changed.content.body,"Alex, open agenda")
        XCTAssertTrue(Reminders.requests(b,now:day.at(631)).isEmpty)
        t.toggle(day)
        b.save(t)
        XCTAssertTrue(Reminders.requests(b,now:day).isEmpty)
        b.reflection = 1200
        XCTAssertEqual(Reminders.requests(b,now:day).first?.trigger?.repeats,true)
        b.reflection = nil
        XCTAssertTrue(Reminders.requests(b,now:day).isEmpty)
    }
    @MainActor func testDisk() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let lib = Library(file: url)
        try lib.write { $0.save(Entry(body: "Saved")); $0.save(Todo(title: "Call")) }
        XCTAssertEqual(lib.book,Library(file:url).book)
        try Data("bad".utf8).write(to:url)
        XCTAssertThrowsError(try Library(file:url).write { $0 = Book() })
        XCTAssertEqual(try Data(contentsOf:url),Data("bad".utf8))
    }
}
