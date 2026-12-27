// SPDX-License-Identifier: AGPL-3.0-only
//
// Reminders made on this phone by this phone: nothing is pushed from a server.
// What they say and when is decided in `DeadlineReminders`.
import AdvocatraCore
import SwiftUI
import UserNotifications

@MainActor
enum Reminders {
    static let hour = 9

    /// Puts the reminders on the phone in place of the ones there now. The calls
    /// are queued by iOS in this order, so a later change always wins.
    static func schedule(
        _ records: PracticeRecords, lastBackup: String?, isBackedUp: Bool, today: String, now: Date = Date()
    ) {
        #if DEBUG
        if Demo.isOn { return }
        #endif
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        guard records.practice.remindersOn == true else { return }
        let passed = Calendar.current.component(.hour, from: now) >= hour
        guard let first = passed ? CaseDay.adding(1, to: today) : today else { return }
        for reminder in DeadlineReminders.plan(for: records, from: first) {
            add("Deadlines", reminder.text, on: reminder.day, id: reminder.day, to: center)
        }
        for reminder in records.education?.reminders(today: today, from: first) ?? [] {
            add("Continuing education", reminder.text, on: reminder.day, id: "education " + reminder.day, to: center)
        }
        if !isBackedUp,
            let day = BackupReminder.day(lastBackup: lastBackup, clientCount: records.taxpayers.count, from: first)
        {
            add("Backup", BackupReminder.notification, on: day, id: "backup", to: center)
        }
    }

    private static func add(
        _ title: String, _ text: String, on day: String, id: String, to center: UNUserNotificationCenter
    ) {
        guard let date = CaseDay.date(from: day, calendar: .current) else { return }
        var parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        parts.hour = hour
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = text
        content.sound = .default
        center.add(
            UNNotificationRequest(
                identifier: id, content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)),
            withCompletionHandler: nil)
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func areBlocked() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }
}

struct RemindersSection: View {
    let model: AppModel
    @State private var blocked = false
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Section {
            Toggle("Remind Me", isOn: isOn)
            if blocked, isOn.wrappedValue {
                Text("Notifications for Advocatra are turned off on this phone.").foregroundStyle(.red)
                Button("Open iOS Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text(
                "At 9 in the morning, 7 days before a deadline, the day before and on the day. A reminder says how many are "
                    + "due, never which client. Another one comes when there is no backup for a week, "
                    + "and before your continuing education or renewal is due.")
        }
        .task(id: scenePhase) {
            // Back from iOS Settings, where they may have been turned on.
            let was = blocked
            blocked = await Reminders.areBlocked()
            if was, !blocked, isOn.wrappedValue { await model.allowReminders() }
        }
    }

    private var isOn: Binding<Bool> {
        Binding(
            get: { model.records.practice.remindersOn == true },
            set: { on in
                guard model.save({ $0.practice.remindersOn = on }), on else { return }
                Task { blocked = !(await model.allowReminders()) }
            })
    }
}
