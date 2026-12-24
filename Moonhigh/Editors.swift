import SwiftUI
import UserNotifications

struct TaskEditor: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var alerts: Reminders
    @Environment(\.dismiss) var dismiss
    @State var task: Todo
    let date: Date
    @State private var confirm = false
    var original: Todo? { library.book.todos.first { $0.id == task.id } }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Task name", text: $task.title)
                    if original == nil { Toggle("Repeat every day", isOn: $task.daily) }
                    else if task.daily { Text("Edits apply to the entire routine.").font(.footnote) }
                } header: { Text(date.formatted(date: .long, time: .omitted)) }
                Section {
                    Toggle("Remind me", isOn: Binding(get: { task.minute != nil }, set: { task.minute = $0 ? (date.day == Date.now.day ? min(1439, Date.now.minute + 30) : 540) : nil }))
                    if let minute = task.minute {
                        DatePicker("Time", selection: Binding(get: { date.at(minute) }, set: { task.minute = $0.minute }), displayedComponents: .hourAndMinute)
                        TextField("Custom reminder message", text: $task.message, axis: .vertical)
                        if library.book.privateAlerts { Text("Private previews are on. Turn them off in Moonhigh settings to show the task and message.").font(.footnote) }
                        if date.at(minute) <= .now { Text(task.daily ? "Today's reminder time has passed. The next eligible day will be used." : "This time has passed. No alert will be sent.").foregroundStyle(.orange) }
                        if alerts.status == .denied { Text("Notifications are disabled in iPhone Settings.").foregroundStyle(.orange) }
                    }
                }
                if let saved = original {
                    Section {
                        if saved.daily {
                            Button("Skip this day") {
                                var copy = saved
                                copy.skipped.insert(date.key)
                                if library.change({ $0.save(copy) }) { dismiss() }
                            }
                        }
                        Button(saved.daily ? "Delete routine" : "Delete task", role: .destructive) { confirm = true }
                    }
                }
                if let error = library.problem { Text(error).foregroundStyle(.orange) }
            }
            .navigationTitle(original == nil ? "New task" : "Edit task").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        task.title = task.title.trimmingCharacters(in: .whitespacesAndNewlines)
                        if library.change({ $0.save(task) }) {
                            if task.minute != nil && alerts.status == .notDetermined { Task { await alerts.enable() } }
                            dismiss()
                        }
                    }.disabled(task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .confirmationDialog(original?.daily == true ? "Delete this routine and its history?" : "Delete this task?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if library.change({ $0.todos.removeAll { $0.id == task.id } }) { dismiss() }
                }
            }
        }
    }
}

struct NoteEditor: View {
    @EnvironmentObject var library: Library
    @Environment(\.dismiss) var dismiss
    @State var entry: Entry
    @State private var confirm = false
    var existing: Bool { library.book.entries.contains { $0.id == entry.id } }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $entry.kind) {
                        ForEach(Kind.allCases, id: \.self) { kind in Label(kind.rawValue, systemImage: kind.symbol).tag(kind) }
                    }
                    TextEditor(text: $entry.body).frame(minHeight: 220).accessibilityLabel("Entry text")
                } header: { Text("Journal • \(entry.page)") }
                if existing {
                    Section {
                        Text("Added \(entry.added.formatted())")
                        if let edited = entry.edited { Text("Edited \(edited.formatted())") }
                        Button("Delete entry", role: .destructive) { confirm = true }
                    }
                }
                if let error = library.problem { Text(error).foregroundStyle(.orange) }
            }.scrollDismissesKeyboard(.interactively)
            .navigationTitle(existing ? "Edit entry" : "New entry").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if library.change({ $0.save(entry) }) { dismiss() }
                    }.disabled(entry.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }.interactiveDismissDisabled(!entry.body.isEmpty && library.book.entries.first(where: { $0.id == entry.id })?.body != entry.body)
            .confirmationDialog("Delete this journal entry?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if library.change({ $0.entries.removeAll { $0.id == entry.id } }) { dismiss() }
                }
            }
        }
    }
}

struct Preferences: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var alerts: Reminders
    @Environment(\.dismiss) var dismiss
    @Environment(\.openURL) var openURL
    var body: some View {
        NavigationStack {
            Form {
                Section("Personal reminders") {
                    TextField("Your name or nickname", text: Binding(get: { library.book.name }, set: { value in library.change { $0.name = value } }))
                    Toggle("Private previews", isOn: Binding(get: { library.book.privateAlerts }, set: { value in library.change { $0.privateAlerts = value } }))
                    Text("Private previews hide the task and message. Your nickname may still appear.").font(.footnote)
                    Toggle("Daily journal prompt", isOn: Binding(get: { library.book.reflection != nil }, set: { value in
                        library.change { $0.reflection = value ? 1260 : nil }
                        if value && alerts.status == .notDetermined { Task { await alerts.enable() } }
                    }))
                    if let time = library.book.reflection {
                        DatePicker("Journal time", selection: Binding(get: { Date.now.at(time) }, set: { date in library.change { $0.reflection = date.minute } }), displayedComponents: .hourAndMinute)
                    }
                }
                Section("Notifications") {
                    Text(alerts.schedule)
                    if alerts.status == .denied {
                        Button("Open iPhone Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                    } else {
                        Button("Send test in 5 seconds") { Task { await alerts.enable(test: true) } }
                    }
                    if !alerts.feedback.isEmpty { Text(alerts.feedback).font(.footnote) }
                }
                Section("Siri") {
                    Text("“Siri, journal in Moonhigh.”")
                    Text("Dictate your entry when asked. Siri saves it to today’s page. You may need to unlock your phone.").font(.footnote)
                }
                if let error = library.problem { Text(error).foregroundStyle(.orange) }
            }.navigationTitle("Settings")
                .onReceive(NotificationCenter.default.publisher(for: .init("MoonhighTestDelivery"))) { _ in
                    alerts.feedback = "Test received by Moonhigh."
                }
                .toolbar { Button("Done") { dismiss() } }
        }
    }
}
