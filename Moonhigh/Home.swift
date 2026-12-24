import SwiftUI
import UserNotifications

let lilac = Color(red: 0.79, green: 0.76, blue: 1)
let mint = Color(red: 0.53, green: 0.92, blue: 0.8)

@main @MainActor struct MoonhighApp: App {
    @StateObject var library = Library.shared
    @StateObject var alerts = Reminders()
    var body: some Scene {
        WindowGroup {
            Home().environmentObject(library).environmentObject(alerts)
                .preferredColorScheme(.dark).tint(lilac)
        }
    }
}

extension View {
    func glass() -> some View {
        padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.09)))
    }
}
enum Panel: Identifiable {
    case task(Todo), note(Entry), settings
    var id: String {
        switch self {
        case .task(let t): return t.id.uuidString
        case .note(let e): return e.id.uuidString
        case .settings: return "settings"
        }
    }
}
struct Home: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var alerts: Reminders
    @Environment(\.scenePhase) var phase
    @State private var date = Date.now.day
    @State private var today = Date.now.day
    @State private var section = 0
    var journal: Bool { section == 1 }
    @State private var query = ""
    @State private var panel: Panel?
    var tasks: [Todo] { library.book.list(date) }
    var done: Int { tasks.filter { $0.checked.contains(date.key) }.count }
    var notes: [Entry] { library.book.notes(date, query: query) }

    var body: some View {
        ZStack {
            Color(red: 0.045, green: 0.048, blue: 0.08).ignoresSafeArea()
            RadialGradient(colors: [Color.indigo.opacity(0.35), .clear], center: .topTrailing, startRadius: 0, endRadius: 425).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    Picker("Section", selection: $section) {
                        Text("Tasks").tag(0)
                        Text("Journal").tag(1)
                        Text("Notes").tag(2)
                    }.pickerStyle(.segmented)
                    if section == 2 { Notebook() } else if journal { pages } else { checklist }
                }.padding(18)
            }.scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                Button {
                    if section == 2 {
                        NotificationCenter.default.post(name: .init("NewMemo"), object: nil)
                        return
                    }
                    panel = journal ? .note(Entry(page: date.key)) : .task(Todo(start: date.key))
                } label: {
                    Label(section == 2 ? "New note" : journal ? "New entry" : "Add task", systemImage: "plus")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(lilac, in: Capsule()).foregroundStyle(.black)
                }.padding(.horizontal, 22).padding(.vertical, 8)
            }
        }
        .sheet(item: $panel) { item in
            Group {
                switch item {
                case .settings: Preferences()
                case .task(let t): TaskEditor(task: t, date: date)
                case .note(let e): NoteEditor(entry: e)
                }
            }.presentationBackground(.regularMaterial).presentationDragIndicator(.visible)
        }
        .task { update(); await alerts.refresh() }
        .onChange(of: phase) { if phase == .active { update(); Task { await alerts.refresh() } } }
        .onChange(of: library.book) { Task { await alerts.refresh() } }
        .onChange(of: library.route) { update() }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in update(); Task { await alerts.refresh() } }
        .alert("Storage error", isPresented: Binding(get: { library.problem != nil && panel == nil }, set: { if !$0 { library.problem = nil } })) {
            Button("OK") {}
        } message: { Text(library.problem ?? "") }
    }
    func update() {
        if date == today { date = Date.now.day }
        today = Date.now.day
        if let route = library.route {
            date = route.day
            section = library.journalRoute ? 1 : 0
            query = ""
            library.route = nil
        }
    }
    var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Moonhigh", systemImage: "moon.stars.fill").font(.headline).foregroundStyle(lilac)
                Spacer()
                if date != today { Button("Today") { date = today; query = "" } }
                Button { panel = .settings } label: {
                    Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44).background(.thinMaterial, in: Circle())
                }.accessibilityLabel("Settings")
            }
            HStack {
                VStack(alignment: .leading) {
                Text(date == today ? "Today" : date.formatted(.dateTime.weekday(.wide))).font(.largeTitle.bold())
                DatePicker("Choose date", selection: $date, displayedComponents: .date).labelsHidden()
                    .onChange(of: date) { query = "" }
            }
                Spacer()
                Moon()
            }
            WeatherRow()
            if section != 2 {
            HStack(spacing: 4) {
                ForEach(-3...3, id: \.self) { index in
                    let d = date.offset(index)
                    Button { date = d; query = "" } label: {
                        VStack(spacing: 7) {
                            Text(d.formatted(.dateTime.weekday(.narrow))).font(.caption)
                            Text(d.formatted(.dateTime.day())).font(.headline)
                            Circle().fill(index == 0 ? Color.black : mint).frame(width: 4, height: 4)
                                .opacity(library.book.list(d).isEmpty && !library.book.entries.contains(where: { $0.page == d.key }) ? 0 : 1)
                        }.frame(maxWidth: .infinity).padding(.vertical, 10)
                            .foregroundStyle(index == 0 ? Color.black : Color.white)
                            .background(index == 0 ? lilac : .white.opacity(0.05), in: Capsule())
                    }.accessibilityLabel(d.formatted(date: .complete, time: .omitted)).accessibilityIdentifier("day\(index)")
                }
            }
        }
    }
    }
    @ViewBuilder var checklist: some View {
        if tasks.contains(where: { $0.minute != nil }) && alerts.status != .authorized {
            Button("Check notification permissions") { panel = .settings }
        }
        if alerts.schedule.contains("failed") { Text(alerts.schedule).foregroundStyle(.orange) }
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(.white.opacity(0.1), lineWidth: 6)
                Circle().trim(from: 0, to: CGFloat(done)/CGFloat(max(1,tasks.count)))
                    .stroke(mint, style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                Image(systemName: done > 0 && done == tasks.count ? "checkmark" : "moon.fill").foregroundStyle(mint)
            }.frame(width: 58, height: 58)
            VStack(alignment: .leading, spacing: 4) {
                Text(tasks.isEmpty ? "A clear day" : "\(done) of \(tasks.count) complete").font(.title3.bold())
                Text(tasks.isEmpty ? "Add a to-do or a daily routine." : done == tasks.count ? "Everything checked off." : "Tap a task to edit it.").font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
        }.glass()
        if date == today && !library.book.unfinished(before: date).isEmpty {
            DisclosureGroup("Still open • \(library.book.unfinished(before: date).count)") {
                ForEach(library.book.unfinished(before: date)) { old in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(old.title)
                            Text(old.start).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Move to today") {
                            var task = old
                            task.start = date.key
                            library.change { $0.save(task) }
                        }.font(.subheadline)
                    }.padding(.vertical, 8)
                }
            }.glass()
        }
        ForEach([false,true], id: \.self) { daily in
            let group = tasks.filter { $0.daily == daily }
            if !group.isEmpty {
                Text(daily ? "Daily routine" : "To-do").font(.headline)
                ForEach(group) { task in
                    let checked = task.checked.contains(date.key)
                    HStack(spacing: 8) {
                        Button {
                            var changed = task
                            changed.toggle(date)
                            library.change { $0.save(changed) }
                        } label: {
                            Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                .font(.title2).foregroundStyle(checked ? mint : lilac).frame(width: 44, height: 44)
                        }.accessibilityLabel((checked ? "Undo " : "Complete ") + task.title)
                        Button { panel = .task(task) } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(task.title).strikethrough(checked).foregroundStyle(checked ? Color.secondary : .white)
                                    .multilineTextAlignment(.leading)
                                if let m = task.minute {
                                    Label(date.at(m).formatted(date: .omitted, time: .shortened), systemImage: "bell")
                                        .font(.caption).foregroundStyle(!checked && date.at(m) < Date.now ? Color.orange : lilac)
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }.accessibilityLabel(task.title)
                    }.glass()
                }
            }
        }
    }
    @ViewBuilder var pages: some View {
        HStack {
            Image(systemName: "magnifyingglass")
            TextField("Search all entries", text: $query)
            if !query.isEmpty { Button("Clear") { query = "" } }
        }.glass()
        if notes.isEmpty {
            ContentUnavailableView(query.isEmpty ? "A blank page" : "No matches", systemImage: "book.closed", description: Text(query.isEmpty ? "Capture a thought, a meeting or a song." : "Try another word."))
        }
        ForEach(notes) { entry in
            Button { panel = .note(entry) } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label(entry.kind.rawValue, systemImage: entry.kind.symbol).foregroundStyle(lilac)
                        Spacer()
                        Text(entry.added.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.secondary)
                    }.font(.caption)
                    Text(entry.body).foregroundStyle(.white).lineLimit(6).multilineTextAlignment(.leading)
                    if entry.page != entry.added.key { Text("Journal day • \(entry.page)").font(.caption) }
                }.frame(maxWidth: .infinity, alignment: .leading).glass()
            }.accessibilityLabel(entry.body)
        }
    }
}
