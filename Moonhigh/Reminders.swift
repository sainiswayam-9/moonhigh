import SwiftUI
import UserNotifications
import AppIntents

struct AddToJournal: AppIntent {
    static var title: LocalizedStringResource = "Add to today's journal"
    static var authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    @Parameter(title: "Entry", requestValueDialog: "What would you like to write?")
    var text: String

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw $text.needsValueError("What should I write?") }
        try Library.shared.write { $0.save(Entry(body: value)) }
        return .result(dialog: "Saved to today's journal.")
    }
}

struct Shortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: AddToJournal(), phrases: [
            "Add to today's journal in \(.applicationName)",
            "Journal in \(.applicationName)",
            "Add this to today's journal in \(.applicationName)"
        ], shortTitle: "Add to Journal", systemImageName: "book.closed")
    }
}

final class Delivery: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if notification.request.identifier == "test" {
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .init("MoonhighTestDelivery"), object: nil)
            }
        }
        completionHandler([.banner,.list,.sound])
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let request = response.notification.request
        Task { @MainActor in
            Library.shared.journalRoute = request.identifier == "reflection"
            Library.shared.route = (request.trigger as? UNCalendarNotificationTrigger)?.dateComponents.date ?? response.notification.date
            completionHandler()
        }
    }
}

@MainActor final class Reminders: ObservableObject {
    let center = UNUserNotificationCenter.current()
    let delegate = Delivery()
    @Published var status = UNAuthorizationStatus.notDetermined
    @Published var feedback = ""
    @Published var schedule = ""
    private var busy = false
    private var revision = 0

    init() { center.delegate = delegate }

    func enable(test: Bool = false) async {
        do {
            let allowed = try await center.requestAuthorization(options: [.alert,.sound])
            await refresh()
            guard allowed else { feedback = "Allow notifications in Settings to receive reminders."; return }
            if test {
                let content = UNMutableNotificationContent()
                content.title = "Moonhigh"
                content.body = "Your test reminder arrived."
                content.sound = .default
                try await center.add(UNNotificationRequest(identifier: "test", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
                feedback = "Test scheduled for five seconds from now."
            } else { feedback = "Reminders enabled." }
        } catch { feedback = error.localizedDescription }
    }

    static func requests(_ book: Book, now: Date) -> [UNNotificationRequest] {
        var requests = book.plans(now: now).prefix(60).map { plan in
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = plan.body
            content.sound = .default
            let components = Calendar.current.dateComponents([.calendar,.year,.month,.day,.hour,.minute], from: plan.when)
            return UNNotificationRequest(identifier: plan.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
        }
        if let minute = book.reflection {
            let content = UNMutableNotificationContent()
            content.title = "Evening journal"
            content.body = (book.name.isEmpty ? "" : book.name + ", ") + "What’s worth remembering from today?"
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: minute/60, minute: minute%60), repeats: true)
            requests.append(UNNotificationRequest(identifier: "reflection", content: content, trigger: trigger))
        }
        return requests
    }

    // Serialize refreshes so rapid edits cannot leave an obsolete reminder behind.
    func refresh() async {
        revision += 1
        guard !busy else { return }
        busy = true
        defer { busy = false }
        while true {
            let version = revision
            status = await center.notificationSettings().authorizationStatus
            let book = Library.shared.book
            let allowed = [.authorized,.provisional,.ephemeral].contains(status)
            let wanted = allowed ? Self.requests(book, now: .now) : []
            let pending = await center.pendingNotificationRequests()
            let ids = Set(wanted.map(\.identifier))
            let obsolete = pending.map(\.identifier).filter { $0 != "test" && !ids.contains($0) }
            center.removePendingNotificationRequests(withIdentifiers: obsolete)
            var failures = 0
            for request in wanted {
                if version != revision { break }
                if let old = pending.first(where: { $0.identifier == request.identifier }),
                   old.content.title == request.content.title, old.content.body == request.content.body,
                   let oldTrigger = old.trigger as? UNCalendarNotificationTrigger,
                   let newTrigger = request.trigger as? UNCalendarNotificationTrigger,
                   oldTrigger.dateComponents == newTrigger.dateComponents { continue }
                do { try await center.add(request) } catch { failures += 1 }
            }
            if version == revision {
                schedule = failures > 0 ? "\(failures) reminders failed to schedule." :
                    allowed ? "\(wanted.count) pending • Up to 60 upcoming task alerts. Open Moonhigh regularly to refill." : "Notifications are off."
                break
            }
        }
    }
}
