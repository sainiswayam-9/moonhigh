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

import QuickLook
extension BookTests {
    func testWeather() throws {
        let sample = #"{"current":{"temperature_2m":17.5,"time":1700000000,"is_day":0,"weather_code":0}}"#
        let report = try JSONDecoder().decode(Forecast.self,from:Data(sample.utf8))
        XCTAssertEqual(report.current.icon,"moon.stars.fill")
        XCTAssertEqual(report.current.temperature_2m,17.5)
        var rain = report.current
        rain.weather_code = 61
        XCTAssertEqual(rain.description,"Rain")
    }
    @MainActor func testMediaAndMigration() throws {
        let dir = URL.temporaryDirectory.appending(path:UUID().uuidString)
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        defer { try? FileManager.default.removeItem(at:dir) }
        let url = dir.appending(path:"book.json")
        try Data(#"{"todos":[],"entries":[],"name":"Tester","privateAlerts":true}"#.utf8).write(to:url)
        let lib = Library(file:url)
        let folder = Folder(name:"Work")
        var memo = Memo(folder:folder.id,title:"Review",body:"Next steps")
        let samples = [("a.png","iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAIAAAD8GO2jAAAACXBIWXMAAAAAAAAAAQCEeRdzAAAAIGNIUk0AAHomAACAhAAA+gAAAIDoAAB1MAAA6mAAADqYAAAXcJy6UTwAAAUySURBVHictVZpbFRVFO5f29nezLzZlzczneW9N2sXmjJtsQsdugi1YkSqlQKJIYRIDAYJlZaA2B/gElHCljaRVNNqYw01Ukg1EjtBBS0tLbTQmLSJSvzhEjUa9fm9d9tpO50pFSQ5eXnb/b5zvnPuuSfjgSzjfbWM5f1nypSZsmTmLJlFMjMe8fJ/IACWTGGVK+0KmIqZM6UdL/EJP9wlQabMLFfYFErAOZSUk1K7KHW2WuOG4QaGl/iEH/BbZnqa1AQyuRUrlSoHcDUaj1brg9FaVqPxqtUeGG7wBp/wg1KiwZJlEphkcFzFqCgngaZpTqfj1ZSXorx22wqOLfd5H7RZ8/T6AE2zhEYlRsNg4eLEJBPMoKtdWq0X64Gio/20ll9TufWVw33n+qbiF3++fOmP9pOfsb4yvS6g1/lJfFgyy5GeQFRGxVAiuui40RACtCe75NUjfaNDwsSYMHpVuHVd6H5nJC9nrUEfMptyLJY8qz0P6mEJRTgWajVHgERBSgQr+c4ZjWH4HvDHenvGATr8lXD1inDjmtD99ojPU24y5NqtBSZDhItUlD22WUtxWIKFolZKZn7O5whQDEgXBIUy8B0OOh0re7pG4TigYdeGhPjFX6KFG22WlS7HKidTrFeF6nfu3n/+fZriIRcWYjlA5POEykjUO5iJOHq9H7FrNVzbi+/Cd4IOGx8V9j7fYbcUsZ6YN3u1y1ZSXNN4/JsrXX9PP97cgmh0ND8j1LwgMmZzC/WJ+5zJGIb0FeWbRr6eUQaG+8uX/iwtaXI7y3zuylB47VMtbW/9ON7111Tnr5PvCd/u6uzwr4hpNWJRASqRCUJgwraU1PehKkzGCAiOHR2YGJ1zH+n96OxUkH+I81ZJFvPzNfXb93T8MNb9z/SOE8fcbInZnEOKClAAJCWbIaXXhK2PzYlvBkNQrwtGwjVfxH+H1wmCsWGht+dmiK+DBfl1vK+a9VQy+qIth44c/vJjm7nAqBOLCstnVbJL/UoiEBMgVmc2Sa9GzT7Z0Dw+z32S4YH+24X5DZHAI5FAPTg4X5XXVVFY2lC37TmLPt9qyQeBWNk0CygAkjZFCCx4RpMRCYxhNeXbv+9MoniIIRmwDetfCPH1uaFHQ/46nkUQMZ6r9gerHbYoIRDzR7OAkggsqQlQP0dfO5cUAdkEp4/Hg9zDOcH1YULgjYHD7Sx1MkUgQPIM+iDKZDEBkchNJNJq+Ddfv7CYABEg1bt2nvC6Yn62lvdVAZ0QOOxRHR2wmHPRptAHkyWaTbK4CeACcvDSwe4kiRLFCpqW5s5wYJ3DVuy0r2JsxSYDfM8tim5oPzVYU/W0QuFITjIpU+VsmSIHW5oOpCQgcUCr/g+nD7Z2bW1qa2xoffaZN9pPxfF+8NOfGKaAotzKpDJduNFYbMicRWWaZNAKGoIJBldwnRwX9uw+KZMxMxtNYU3fKnR+qHToQNetG2kJkuz6sDBw/vvs7CjcT90qkpodTfMed8nZ3sl0Qi2IZkjMTW3NNrmcSdvsktq1juYQRE649oOeCcSBXZYOHeLg+sTGvUBPtOuslO06ceBIx5lP4vC5nNHWfWc+H/ztpiQ0pIezMFAS9ft6J2OrNxP0Oxw4KY9MrZbFURwJVe/Y/nLH6fhA/3cgg31y4TYeNzW2WC25CrkjgS5f+shMd+hr1F6lEq2QwxEUDMRgTkchZgs4Lk0Y/+XQX2JskQYIr1gnlJtMLnc3tiwxeLnnDV6uexq8EnbH0XEJ6GURJBJzv4bfe7d/ARyl6/DHv1PHAAAAAElFTkSuQmCC"),
("a.mp4","AAAAIGZ0eXBpc29tAAACAGlzb21pc28yYXZjMW1wNDEAAAAIZnJlZQAABQdtZGF0AAACrgYF//+q3EXpvebZSLeWLNgg2SPu73gyNjQgLSBjb3JlIDE2NCByMzEwOCAzMWUxOWY5IC0gSC4yNjQvTVBFRy00IEFWQyBjb2RlYyAtIENvcHlsZWZ0IDIwMDMtMjAyMyAtIGh0dHA6Ly93d3cudmlkZW9sYW4ub3JnL3gyNjQuaHRtbCAtIG9wdGlvbnM6IGNhYmFjPTEgcmVmPTMgZGVibG9jaz0xOjA6MCBhbmFseXNlPTB4MzoweDExMyBtZT1oZXggc3VibWU9NyBwc3k9MSBwc3lfcmQ9MS4wMDowLjAwIG1peGVkX3JlZj0xIG1lX3JhbmdlPTE2IGNocm9tYV9tZT0xIHRyZWxsaXM9MSA4eDhkY3Q9MSBjcW09MCBkZWFkem9uZT0yMSwxMSBmYXN0X3Bza2lwPTEgY2hyb21hX3FwX29mZnNldD0tMiB0aHJlYWRzPTIgbG9va2FoZWFkX3RocmVhZHM9MSBzbGljZWRfdGhyZWFkcz0wIG5yPTAgZGVjaW1hdGU9MSBpbnRlcmxhY2VkPTAgYmx1cmF5X2NvbXBhdD0wIGNvbnN0cmFpbmVkX2ludHJhPTAgYmZyYW1lcz0zIGJfcHlyYW1pZD0yIGJfYWRhcHQ9MSBiX2JpYXM9MCBkaXJlY3Q9MSB3ZWlnaHRiPTEgb3Blbl9nb3A9MCB3ZWlnaHRwPTIga2V5aW50PTI1MCBrZXlpbnRfbWluPTI1IHNjZW5lY3V0PTQwIGludHJhX3JlZnJlc2g9MCByY19sb29rYWhlYWQ9NDAgcmM9Y3JmIG1idHJlZT0xIGNyZj0yMy4wIHFjb21wPTAuNjAgcXBtaW49MCBxcG1heD02OSBxcHN0ZXA9NCBpcF9yYXRpbz0xLjQwIGFxPTE6MS4wMACAAAAB0WWIhABv+PstrIvhKgUvnIofl5rDscVi6hR3eRNRgY7VLITVA98I/Sl9vFy8MmLow/K3HX8t6H4uywX1SHnVfNDBZCvlN/KDc3lnmtxwx7kms4GEJvvsjdXPJvMzmfqocGHzIJzdUap/P2MJ5a2GPOyKYKcL8b2dUmA+dM0FVb6damt01hbAwc/mGaaebj3gMC06WtJvWNie+qxi+9qNXUt7DJWXGZqRANPW6+cHTapiDMCuCKzgnXV06vm4GpvN8yCu2q9WoXD9SzNPwhevgqRHrk1G4Ybdzts25NNSF+/bUVeoELGZfqIZgojmhQ9TvwlTuwZ+lvYX2sXbmdhg2IZd4s9oRVSULo9KxKCf5VCAweNpZ6RJsc5OmRfxr9BordgdP/yoY+KjskNWRf4CRPpDoAVToWMasscOHg+ow3USmTnJ0KdpThyZrquvYKYmjHU/mLsNdqRQvcXrQSKQYRXodp90tO/Z0EYaLgzE5/cfuzGnGXm+q1+NzgZwlO0XKHWf9MT14Ax4sFf1MhdDM++4Byr+gO1TrOsreMTmqmy3MH4qmG0rxf8ptsRVXwleqf35h4dJgjXVaSQCrvKwJbs5kyXdlc4JCxZjLH1fz9YAjwAAAAxBmiRsRP/zPLac5MAAAAAHQZ5CeL8sIQAAAAcBnmF0VzggAAAABwGeY2pXOCEAAAAOQZpoSahBaJlMC/8AMiEAAAAJQZ6GRREt/ywhAAAABwGepXRXOCEAAAAHAZ6nalc4IAAAAA5BmqlJqEFsmUwK/wDPgAAAA6Ntb292AAAAbG12aGQAAAAAAAAAAAAAAAAAAAPoAAABkAABAAABAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAACznRyYWsAAABcdGtoZAAAAAMAAAAAAAAAAAAAAAEAAAAAAAABkAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAEAAAAAAQAAAAEAAAAAAACRlZHRzAAAAHGVsc3QAAAAAAAAAAQAAAZAAAAQAAAEAAAAAAkZtZGlhAAAAIG1kaGQAAAAAAAAAAAAAAAAAADIAAAAUAFXEAAAAAAAtaGRscgAAAAAAAAAAdmlkZQAAAAAAAAAAAAAAAFZpZGVvSGFuZGxlcgAAAAHxbWluZgAAABR2bWhkAAAAAQAAAAAAAAAAAAAAJGRpbmYAAAAcZHJlZgAAAAAAAAABAAAADHVybCAAAAABAAABsXN0YmwAAACxc3RzZAAAAAAAAAABAAAAoWF2YzEAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAQABAAEgAAABIAAAAAAAAAAEVTGF2YzYxLjE5LjEwMSBsaWJ4MjY0AAAAAAAAAAAAAAAY//8AAAA3YXZjQwFkAAr/4QAaZ2QACqzZRCaagIEBIAAAAwAgAAAGQeJEssABAAZo6+PLIsD9+PgAAAAAFGJ0cnQAAAAAAABj7AAAAAAAAAAYc3R0cwAAAAAAAAABAAAACgAAAgAAAAAUc3RzcwAAAAAAAAABAAAAAQAAAGBjdHRzAAAAAAAAAAoAAAABAAAEAAAAAAEAAAoAAAAAAQAABAAAAAABAAAAAAAAAAEAAAIAAAAAAQAACgAAAAABAAAEAAAAAAEAAAAAAAAAAQAAAgAAAAABAAAEAAAAABxzdHNjAAAAAAAAAAEAAAABAAAACgAAAAEAAAA8c3RzegAAAAAAAAAAAAAACgAABIcAAAAQAAAACwAAAAsAAAALAAAAEgAAAA0AAAALAAAACwAAABIAAAAUc3RjbwAAAAAAAAABAAAAMAAAAGF1ZHRhAAAAWW1ldGEAAAAAAAAAIWhkbHIAAAAAAAAAAG1kaXJhcHBsAAAAAAAAAAAAAAAALGlsc3QAAAAkqXRvbwAAABxkYXRhAAAAAQAAAABMYXZmNjEuNy4xMDM="),
("a.m4a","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")]
        for (name,encoded) in samples {
            let src = dir.appending(path:name)
            try XCTUnwrap(Data(base64Encoded:encoded)).write(to:src)
            memo.files.append(try lib.attach(src,name:name))
            try FileManager.default.removeItem(at:src)
        }
        try lib.amend { $0.folders.append(folder); $0.save(memo) }
        let restored = Library(file:url)
        XCTAssertEqual(restored.book.name,"Tester")
        XCTAssertEqual(restored.shelf.matching(folder.id,"MP4").first?.files,memo.files)
        try restored.amend { $0.removeFolder(folder.id) }
        XCTAssertNil(restored.shelf.notes.first?.folder)
        restored.discard(memo.files)
        for (file,sample) in zip(memo.files,samples) {
            let path = restored.mediaURL(file)
            XCTAssertEqual(try Data(contentsOf:path).base64EncodedString(),sample.1)
            XCTAssertTrue(QLPreviewController.canPreview(path as NSURL),sample.0)
        }
        try restored.amend { $0.notes.removeAll() }
        restored.discard(memo.files)
        for f in memo.files { XCTAssertFalse(FileManager.default.fileExists(atPath:restored.mediaURL(f).path)) }
    }
}
