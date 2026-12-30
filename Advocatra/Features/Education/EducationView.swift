// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// "40 more hours in 2026", with the day, in the color of its urgency.
struct CEStandingLabel: View {
    let status: CEStatus
    let today: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label {
                Text(status.headline)
            } icon: {
                Image(systemName: icon).foregroundStyle(color)
            }
            if let next = status.next {
                if next.text == status.headline {
                    Text(DueText.text(next.due, today: today)).font(.footnote).foregroundStyle(color)
                } else {
                    Text("Next: \(next.text). \(DueText.text(next.due, today: today))").font(.footnote).foregroundStyle(Color.quiet)
                }
            }
        }
    }

    private var icon: String {
        switch status.standing {
        case .current: "checkmark.seal.fill"
        case .due: "clock.fill"
        case .behind: "exclamationmark.triangle.fill"
        }
    }

    private var color: Color {
        switch status.standing {
        case .current: .good
        case .due: .attention
        case .behind: .problem
        }
    }
}

/// Whether the practitioner's enrollment is safe, what is still to do and by when.
struct EducationView: View {
    let model: AppModel
    @State private var settingUp = false
    @State private var adding = false
    @State private var editing: CECourse?
    @State private var deleting: CECourse?

    var body: some View {
        Group {
            if let education = model.records.education {
                ListColumns {
                    standing(education)
                    cycle(education)
                } trailing: {
                    courses(education)
                    details(education)
                }
            } else {
                ContentUnavailableView {
                    Label("Stay enrolled", systemImage: "graduationcap")
                } description: {
                    Text("Enter the day you became an enrolled agent. Then you see how many hours you need, and by when.")
                } actions: {
                    Button("Get Started") { settingUp = true }.mainAction()
                }
            }
        }
        .myInfo(model)
        .navigationTitle("Continuing Education")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .education) }
            if model.records.education != nil {
                ToolbarItem(placement: .primaryAction) { Button("Add a Course", systemImage: "plus") { adding = true } }
            }
        }
        .sheet(isPresented: $settingUp) { EnrollmentForm(model: model, education: model.records.education) }
        .sheet(isPresented: $adding) { CourseForm(model: model, course: nil).presentationSizing(.page) }
        .sheet(item: $editing) { CourseForm(model: model, course: $0).presentationSizing(.page) }
    }

    @ViewBuilder private func standing(_ education: ContinuingEducation) -> some View {
        let status = education.status(today: model.today)
        Section {
            if status.standing == .current {
                Label("You are current", systemImage: "checkmark.seal.fill").foregroundStyle(Color.good).font(.headline)
            }
            ForEach(status.needs) { need in
                VStack(alignment: .leading, spacing: 6) {
                    Text(need.text)
                    Text(due(need)).font(.footnote).foregroundStyle(need.isOverdue(on: model.today) ? Color.problem : Color.quiet)
                    if let done = doneTitle(need.kind) {
                        Button(done) { model.save { $0.education?.markDone(need.kind) } }.buttonStyle(.bordered)
                    }
                }
            }
        } header: {
            Text("What you need")
        } footer: {
            if model.records.practice.remindersOn != true {
                Text("Reminders are off. Turn on Remind Me in Settings to be told in time.")
            }
        }
    }

    private func due(_ need: CENeed) -> String {
        need.isLost
            ? "If you took more, add the courses. If not, ask the IRS about a waiver: Circular 230, section 10.6(i)."
            : DueText.text(need.due, today: model.today)
    }

    private func doneTitle(_ kind: CENeed.Kind) -> String? {
        switch kind {
        case .enrollment: "I Have Filed It"
        case .ptin: "I Have Renewed It"
        case .shortYear, .shortCycle, .yearHours, .cycleHours: nil
        }
    }

    private func cycle(_ education: ContinuingEducation) -> some View {
        let year = Int(model.today.prefix(4)) ?? 0
        let cycle = education.cycle(containing: year, today: model.today)
        return Section {
            HoursBar(title: "Whole cycle", counted: cycle.hoursCounted, needed: cycle.hoursNeeded, ethicsMissing: cycle.ethicsMissing)
            ForEach(cycle.years) { year in
                HoursBar(
                    title: String(year.year), counted: year.hoursCounted, needed: year.hoursNeeded,
                    ethicsMissing: year.ethicsMissing)
            }
        } header: {
            Text("Cycle to \(DayText.text(cycle.lastDay))")
        } footer: {
            Text(
                education.renews(in: cycle.renewalYear)
                    ? "Renew with Form 8554 between \(DayText.text(cycle.renewalOpens)) and \(DayText.text(cycle.renewalCloses))."
                    : "You were enrolled during this renewal period, so your first renewal is in \(String(cycle.renewalYear + 3)).")
        }
    }

    private func courses(_ education: ContinuingEducation) -> some View {
        Section("Courses") {
            ForEach(education.newestCourses) { course in
                Button { editing = course } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        LabeledContent(course.title, value: course.hours == 1 ? "1 hour" : "\(course.hours) hours")
                        Text("\(DayText.text(course.day)) · \(course.subject.title)").font(.footnote).foregroundStyle(Color.quiet)
                        Label(
                            course.certificate == nil ? "No certificate" : "Certificate",
                            systemImage: course.certificate == nil ? "doc.badge.plus" : "checkmark.seal"
                        )
                        .font(.footnote).foregroundStyle(Color.quiet)
                        if !education.counts(course) {
                            ProblemText("Before you were enrolled, so it does not count").font(.footnote)
                        }
                    }
                }
                .foregroundStyle(.primary)
                .swipeActions {
                    // Not the destructive role: it would take the row away before the question is answered.
                    Button("Delete") { deleting = course }.tint(.red)
                }
            }
            Button("Add a Course", systemImage: "plus") { adding = true }
                .confirmationDialog(
                    "Delete this course?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                    titleVisibility: .visible, presenting: deleting
                ) { course in
                    Button("Delete Course", role: .destructive) { model.save { $0.education?.deleteCourse(course.id) } }
                } message: { course in
                    Text(
                        course.certificate == nil
                            ? "Its hours no longer count."
                            : "Its hours no longer count, and its certificate is deleted too. Backups made earlier still have it.")
                }
        }
    }

    @ViewBuilder private func details(_ education: ContinuingEducation) -> some View {
        Section {
            LabeledContent("Enrolled", value: DayText.text(education.enrolledOn))
            LabeledContent("SSN ends in", value: education.group.title)
            Button("Change") { settingUp = true }
        } header: {
            Text("Your enrollment")
        } footer: {
            SourceText("From 31 CFR 10.6 and IRS Publication 5186. Compare your hours with your PTIN account.")
        }
        if !education.renewalsFiled.isEmpty || !education.ptinYears.isEmpty {
            Section {
                ForEach(education.renewalsFiled.sorted(by: >), id: \.self) { year in
                    Text("Enrollment renewed from April \(String(year))").swipeActions {
                        Button("Undo", role: .destructive) { model.save { $0.education?.renewalsFiled.removeAll { $0 == year } } }
                    }
                }
                ForEach(education.ptinYears.sorted(by: >), id: \.self) { year in
                    Text("PTIN renewed for \(String(year))").swipeActions {
                        Button("Undo", role: .destructive) { model.save { $0.education?.ptinYears.removeAll { $0 == year } } }
                    }
                }
            } header: {
                Text("Renewed")
            } footer: {
                Text("Swipe to undo one.")
            }
        }
    }
}

private struct HoursBar: View {
    let title: String
    let counted: Int
    let needed: Int
    let ethicsMissing: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(title, value: "\(counted) of \(needed) hours")
            ProgressView(value: Double(min(counted, needed)), total: Double(max(needed, 1)))
                .tint(counted >= needed && ethicsMissing == 0 ? Color.good : .accentColor)
                .accessibilityHidden(true)
            if ethicsMissing > 0 {
                Text("\(ethicsMissing) of ethics missing").font(.footnote).foregroundStyle(Color.quiet)
            }
        }
    }
}

private struct EnrollmentForm: View {
    let model: AppModel
    let education: ContinuingEducation?
    @State private var date: Date
    @State private var group: EnrollmentGroup?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, education: ContinuingEducation?) {
        self.model = model
        self.education = education
        _date = State(
            initialValue: CaseDay.date(from: education?.enrolledOn ?? model.today, calendar: .current) ?? Date())
        _group = State(initialValue: education?.group)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Enrolled on", selection: $date, in: ...latest, displayedComponents: .date)
                } footer: {
                    Text("The day the IRS first enrolled you. It is with your enrollment card or letter.")
                }
                Section {
                    Picker("SSN ends in", selection: $group) {
                        Text("Choose").tag(EnrollmentGroup?.none)
                        ForEach(EnrollmentGroup.allCases, id: \.self) { Text($0.title).tag(EnrollmentGroup?.some($0)) }
                    }
                } footer: {
                    Text("This sets your three years. Only the group is kept, not your number.")
                }
            }
            .myInfo(model)
            .navigationTitle("Your Enrollment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(group == nil) }
            }
        }
    }

    private var latest: Date { CaseDay.date(from: model.today, calendar: .current) ?? Date() }

    private func save() {
        guard let group else { return }
        let day = CaseDay.string(from: date, calendar: .current)
        let saved = model.save { records in
            var changed = records.education ?? ContinuingEducation(enrolledOn: day, group: group)
            changed.enrolledOn = day
            changed.group = group
            records.education = changed
        }
        if saved { dismiss() }
    }
}

struct CourseForm: View {
    let model: AppModel
    let course: CECourse?
    @State private var title: String
    @State private var provider: String
    @State private var program: String
    @State private var date: Date
    @State private var subject: CESubject
    @State private var hours: Int
    @State private var certificate: String?
    /// Not on disk until the course is saved.
    @State private var newCertificate: Data?
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, course: CECourse?) {
        self.model = model
        self.course = course
        _title = State(initialValue: course?.title ?? "")
        _provider = State(initialValue: course?.provider ?? "")
        _program = State(initialValue: course?.programNumber ?? "")
        _date = State(initialValue: CaseDay.date(from: course?.day ?? model.today, calendar: .current) ?? Date())
        _subject = State(initialValue: course?.subject ?? .taxLaw)
        _hours = State(initialValue: course?.hours ?? 1)
        _certificate = State(initialValue: course?.certificate)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Course", text: $title)
                    Picker("Subject", selection: $subject) {
                        ForEach(CESubject.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    Stepper(hours == 1 ? "1 hour" : "\(hours) hours", value: $hours, in: 1...72)
                    DatePicker("Completed", selection: $date, in: ...latest, displayedComponents: .date)
                } footer: {
                    Text("Full hours, as on the certificate. A course with ethics and tax law goes in as two.")
                }
                Section {
                    TextField("Provider", text: $provider)
                    TextField("Program number", text: $program).autocorrectionDisabled().textInputAutocapitalization(.characters)
                } footer: {
                    Text("The IRS must have approved the provider.")
                }
                Section {
                    if hasCertificate {
                        NavigationLink {
                            CertificateView(pdf: newCertificate ?? certificate.flatMap { model.pdf(ref: $0) }, name: title)
                        } label: {
                            Label("Certificate", systemImage: "checkmark.seal")
                        }
                    }
                    AddPDFMenu(title: hasCertificate ? "Replace the Certificate" : "Add the Certificate") { pdf, _ in
                        problem = pdf == nil ? AddPDFMenu.problem : nil
                        if let pdf { newCertificate = pdf }
                    }
                    if hasCertificate {
                        Button("Remove the Certificate", role: .destructive) {
                            newCertificate = nil
                            certificate = nil
                        }
                    }
                } footer: {
                    // 31 CFR 10.6(h)(1).
                    Text("Keep it for four years after your renewal. It goes into your backups.")
                }
                if let problem { ProblemText(problem) }
            }
            .interactiveDismissDisabled(newCertificate != nil)
            .myInfo(model)
            .navigationTitle(course == nil ? "Add a Course" : "Edit Course")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(title.trimmed.isEmpty) }
            }
        }
    }

    private var hasCertificate: Bool { newCertificate != nil || certificate != nil }
    private var latest: Date { CaseDay.date(from: model.today, calendar: .current) ?? Date() }

    private func save() {
        let edited = CECourse(
            id: course?.id ?? model.newId(), title: title.trimmed, provider: provider.trimmed.nilIfEmpty,
            programNumber: program.trimmed.nilIfEmpty, day: CaseDay.string(from: date, calendar: .current), subject: subject,
            hours: hours, certificate: certificate)
        if model.save(edited, certificate: newCertificate) {
            dismiss()
        } else {
            // The front page's alert cannot show over this sheet.
            problem = model.saveError
            model.saveError = nil
        }
    }
}

private struct CertificateView: View {
    let pdf: Data?
    let name: String

    var body: some View {
        Group {
            if let pdf {
                PDFPreview(data: pdf).ignoresSafeArea(edges: .bottom)
            } else {
                ContentUnavailableView(
                    "This certificate could not be opened", systemImage: "doc.badge.exclamationmark",
                    description: Text("Its file is missing or was changed. A backup may still have it."))
            }
        }
        .navigationTitle("Certificate")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let pdf {
                ToolbarItem(placement: .primaryAction) {
                    SharePDFButton(pdf: pdf, name: name.trimmed.isEmpty ? "Certificate" : "\(name.trimmed), certificate")
                }
            }
        }
    }
}
