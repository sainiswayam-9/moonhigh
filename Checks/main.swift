import Foundation

let day = Date.now.day
var book = Book()
var routine = Todo(title: "Read", start: day.key, daily: true, minute: 600)
var call = Todo(title: "Call", start: day.offset(1).key, minute: 545, message: "phone")
book.save(routine)
book.save(call)
precondition(book.list(day) == [routine])
precondition(book.list(day.offset(1)) == [call, routine])
routine.toggle(day)
book.save(routine)
precondition(book.plans(now: day).first?.when == day.offset(1).at(545))
precondition(book.plans(now: day).first?.title == "Moonhigh")
book.privateAlerts = false
book.name = "Alex"
precondition(book.plans(now: day).first?.body == "Alex, phone")
routine.toggle(day)
routine.skipped.insert(day.offset(1).key)
book.save(routine)
precondition(book.plans(now: day).first?.when == day.at(600))
precondition(book.list(day.offset(1)) == [call])
precondition(book.unfinished(before: day.offset(2)) == [call])
call.toggle(day.offset(1))
book.save(call)
precondition(book.unfinished(before: day.offset(2)).isEmpty)
precondition(book.plans(now: day.at(601)).first?.when == day.offset(2).at(600))
book.todos.removeAll()
precondition(book.plans(now: day).isEmpty)
for kind in Kind.allCases {
    var entry = Entry(body: "Original", kind: kind, page: day.key)
    book.save(entry, now: day)
    entry.body = "Edited"
    book.save(entry, now: day.at(610))
    precondition(book.entries.last?.added == day && book.entries.last?.edited == day.at(610))
}
precondition(book.notes(day.offset(1), query: "").isEmpty)
precondition(book.notes(day.offset(1), query: "edited").count == 4)
precondition(book.notes(day, query: "meeting").count == 1)
let restored = try JSONDecoder().decode(Book.self, from: JSONEncoder().encode(book))
precondition(book == restored)
book.entries.removeAll()
precondition(book.notes(day, query: "").isEmpty)
print("Swift model checks passed")
