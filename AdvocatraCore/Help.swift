// SPDX-License-Identifier: AGPL-3.0-only

/// The screen that a person asks about.
public enum HelpTopic: Sendable, Equatable {
    case home
    case client(String)
    case matter(String)
    case roadmap
    case form
    case settings
    case education
    case duties
    case policies
}

public struct HelpEntry: Sendable, Equatable, Identifiable {
    public let question: String
    public let answer: String
    public var id: String { question }

    init(_ question: String, _ answer: String) {
        self.question = question
        self.answer = answer
    }
}

/// What the ? button shows: the next step for what is on the screen, then how things are done.
public enum Help {
    public static func next(for topic: HelpTopic, in records: PracticeRecords) -> String? {
        switch topic {
        case .home:
            let clients = records.clients(matching: "")
            if clients.isEmpty { return "Add your first client with + at the top right." }
            if let client = clients.first(where: { records.matters(taxpayerId: $0.id).isEmpty }) {
                return "\(client.name) is not on the roadmap yet. Open the client and add a matter."
            }
            return records.openTasks().first.map { "Next is \"\($0.title)\". Tap it to open its matter." }
        case let .client(id):
            guard let client = records.taxpayer(id) else { return nil }
            if records.matters(taxpayerId: id).isEmpty {
                return "Tap New Matter. Say what you help \(client.name) with, for which tax years, and where it stands now."
            }
            return Onboarding.steps(for: id, in: records).first { !$0.isDone }.map { "Still missing: \($0.kind.rawValue.lowercased())." }
        case let .matter(id):
            guard let matter = records.matter(id), matter.status != .closed else { return nil }
            let guide = records.formGuide(matterId: id)
            let here = "This matter stands at \"\(Roadmap.current(of: matter).title)\"."
            if let need = guide.needs.first(where: { $0.state == .needed }) { return "\(here) \(need.paper.name) is needed next." }
            if guide.unanswered > 0 { return "\(here) Answer the questions under Forms to see which ones it needs." }
            return "\(here) When something happens, tap it under Roadmap."
        case .education:
            return records.education == nil ? "Enter the day you were enrolled and the group of your Social Security number." : nil
        case .roadmap, .form, .settings, .duties, .policies:
            return nil
        }
    }

    public static func entries(for topic: HelpTopic) -> [HelpEntry] {
        switch topic {
        case .home:
            [
                .init(
                    "Where is the roadmap?",
                    "Under Roadmap at the top of this screen, for all clients at once. Each client's own is on the client's page. "
                        + "A client appears on it once you add a matter."),
                .init("What is a matter?", "One job for a client: a return, an audit, a balance the IRS collects. A client can have several."),
                .init("How do I find a client?", "Use the search field. Type a name, a kind of matter, or the source that sent them."),
                .init(
                    "Can I practice on an invented client?",
                    "Yes. Tap + and turn on Study Client. It has its own matters, roadmap and forms, and stays out of your deadlines, "
                        + "the practice roadmap and billing."),
                .init(
                    "Where are my PTIN and CAF number?",
                    "Tap the card at the top of any page or form. Tap a line to copy it. You enter them once, under Edit."),
                .init("What comes under Next?", "Your deadlines and tasks from every matter, the soonest first."),
            ]
        case .client:
            [
                .init(
                    "How do I enter tax years?",
                    "On the matter. Tap New Matter and type them under Tax years, such as 2023, 2021-2023 or 2019, 2022."),
                .init(
                    "One matter or several?",
                    "One for all years that move together, such as one collection case for 2019 to 2022. "
                        + "One for each when they stand in different places, such as an audit of 2023 and a new return."),
                .init(
                    "They are in collection already. How do I say so?",
                    "Add a matter of the kind Collection, then choose the stop under Where it is now, such as Notice of federal tax lien."),
                .init(
                    "How may I talk with the IRS about them?",
                    "Tap Client authorization for the IRS. A person approves your request from Tax Pro Account in their own IRS account, so no paper "
                        + "is needed. A business, or a client without such an account, signs Form 2848. Write down here when it is done."),
                .init(
                    "How do they send me documents?",
                    "Tap Ask for Documents by Text. Messages are encrypted when they are blue, or show a lock with an Android phone. Share what comes back from "
                        + "Messages to Advocatra, then delete it there."),
                .init(
                    "How do I get a form signed, and where does it go?",
                    "Fill in the form, open its page and tap Sign and Send. It says who signs this form, how the IRS wants the signature, and the address or fax number."),
                .init("How do I note who sent them?", "Tap Edit and choose a source. Your list of sources is in Settings."),
                .init(
                    "Something looks wrong. What do I do?",
                    "Tap Raise a Concern. Choose what it is about to get the usual questions, write down the answers, and how it was settled."),
                .init(
                    "The IRS asks for my records. What now?",
                    "Tap Show or Export the Binder. It puts the calls, notes and papers you choose into one PDF. What you marked "
                        + "as private stays out. Read it before you send it."),
                .init(
                    "How do I file an email?",
                    "In Mail, tap Reply, then Print, then the share button, and choose Advocatra. Or tap Log a Call, Email or Note and "
                        + "paste its text."),
                .init("How do I get their signature?", "Under Letters and forms. They sign on this device, or you text or email it from the same page. You sign first: draw your signature once, or add it in Settings under Your Practice, and after that one tap signs and dates it. What you sent waits under Documents: open it there to file the signed copy, or share the copy to Advocatra."),
                .init(
                    "Does the engagement letter fit my client's state?",
                    "Yes. The law of the state in your address governs it, and it names the tax agency of the client's state. If you wrote a "
                        + "letter of your own in Settings, that one is used as it is. Have an attorney read yours once."),
            ]
        case .matter:
            [
                .init("How do I move it along?", "Under Roadmap, tap what happened. All Stops and Letters lists every stop, also to go back."),
                .init("A letter came. Where does it belong?", "Tap All Stops and Letters and type its number, such as CP504, LT11 or 3172."),
                .init("The case goes to Appeals, Tax Court or Collection.", "Tap that way under Roadmap. It opens a new matter for the same years, and closes this one if you like."),
                .init("How do I change the tax years?", "Tap Edit at the top."),
                .init("Which forms do I need?", "Answer the questions under Forms. Each yes adds the form, with the reason."),
                .init("How do I note a call to the IRS?", "Under Client binder, tap Log a Call, Email or Note. The activity report and the binder are made from these."),
                .init("Can an assistant help?", "Tap Ask an Assistant. It needs your own key from Claude, OpenAI or Gemini. You see exactly what is sent first."),
                .init("How do I track my time?", "Under Time, tap Start Timer, or Add Time to write it yourself. It goes on the fee agreement, and from there on an invoice if the agreement is by the hour. The timer runs on when the app is closed."),
                .init("How do I set a deadline?", "Add it under Deadlines and tasks, with the date from the letter. Advocatra does not work out dates."),
            ]
        case .roadmap:
            [
                .init("What am I looking at?", "Every open matter at its stop. A color is a kind of matter. Tap one to open it."),
                .init("Where do the stops come from?", "From the Taxpayer Roadmap of the Taxpayer Advocate Service, IRS Publication 5341. Show every stop to see all of it."),
                .init("What do You, Client and IRS do?", "They show only the matters that wait for that person."),
                .init("A client is missing.", "Clients without an open matter are listed at the end. Open the client and add a matter."),
            ]
        case .form:
            [
                .init("What is filled in already?", "Names, numbers, addresses and years from the client, the matter and your details. Check them, and change what is wrong."),
                .init("Does it add up my numbers?", "No. Type every total yourself."),
                .init("How do I finish it?", "Tap Form to see the page. Share or print it, or save it to the client's documents. Sign on paper."),
                .init("How do both spouses get on it?", "Add the spouse to the client and mark the matter as joint, before you start the form."),
            ]
        case .education:
            [
                .init(
                    "What does an enrolled agent need?",
                    "72 hours in each cycle of three years, 6 of them ethics. At least 16 every year, 2 of them ethics. "
                        + "In the first cycle it is 2 hours for each month enrolled."),
                .init(
                    "Which hours count?",
                    "Full hours of 50 minutes, from a provider the IRS has approved, completed by December 31 of the year. "
                        + "Extra ethics does not replace tax law. Teaching gives at most 6 hours a year."),
                .init(
                    "Do I report my hours to the IRS?",
                    "Your provider does, when you give it your PTIN. Compare this list with your PTIN account now and then."),
                .init(
                    "What do I keep?",
                    "The certificate, outline, dates, hours, provider and program number, for four years after the renewal. "
                        + "Tap a course to keep its certificate here. It goes into your backups."),
                .init("I missed hours. What now?", "Circular 230, section 10.6(i), says when the IRS waives them and how to ask."),
                .init("Do study clients count?", "No. They are for practice. Only courses from approved providers count."),
            ]
        case .duties:
            [
                .init(
                    "What is this list?",
                    "What your records say about the duties of tax professionals before the IRS, in Treasury Department Circular 230. Tap a line to "
                        + "do something about it, and it goes away."),
                .init(
                    "What is a concern?",
                    "Something that looks wrong or is missing, an error you found, a request of the IRS, records a client wants back, or a conflict. "
                        + "Raise it on the client or the matter. It stays here until you write down how it was settled."),
                .init(
                    "Do I have to write the letter myself?",
                    "Open the concern and tap the letter. The draft has the client, the matter and your open questions in it. Fill the gaps, sign, "
                        + "and share it. Then mark the step as done."),
                .init(
                    "Why write it down?",
                    "It shows that you asked and what you were told. For the earned income credit, the child credit, the American opportunity "
                        + "credit and head of household, preparers must write that down at the time."),
                .init(
                    "Does the IRS see my concerns?",
                    "Not unless you decide so. They are private at first, and stay out of a binder for the IRS until you turn that off."),
                .init("Is everything fine when the list is empty?", "Not for certain. Some rules leave no trace here. The yearly check goes through those."),
            ]
        case .policies:
            [
                .init(
                    "Which one do I need first?",
                    "The Written Information Security Plan, or WISP. Federal law requires one of every paid tax preparer, and the PTIN renewal asks "
                        + "whether you know that."),
                .init(
                    "How do I make one?",
                    "Open it, answer the questions and mark the safeguards you really have. Read the whole text, then tap Adopt. Advocatra keeps "
                        + "it as a PDF with the date."),
                .init(
                    "What if a safeguard is not in place?",
                    "Leave it off. The policy then says that it is not in place yet, and it stays on your Circular 230 list. Never adopt a policy "
                        + "that says you do what you do not do."),
                .init("I already have my own.", "Open that policy and tap Add Your Own PDF."),
                .init(
                    "An IRS examiner asks for my policies.",
                    "Tap the share button on the policy. The security plan names your devices, providers and gaps, so give it only to those who may "
                        + "ask for it. Clients get the privacy notice."),
                .init("Where do the rules come from?", "Tap any section, form or publication to read it at its official page."),
                .init("Are these texts legal advice?", "No, and no lawyer has reviewed them. They are a start. Change what does not fit your firm."),
            ]
        case .settings:
            [
                .init("What should I set up first?", "Your Details: your name, CAF number and address go on letters and forms."),
                .init("What if I lose this phone?", "A backup brings everything back on a new one, and your recovery code opens it if iCloud Keychain does not. Without a backup it is gone."),
                .init("How are backups made?", "Under Backup, choose a folder once. In iCloud Drive you need no password. Anywhere else a recovery code locks the backups. From then on a backup is made when something has changed."),
                .init(
                    "Can I read my files without Advocatra?",
                    "Yes. In iCloud Drive a backup is a folder for each client, and in it one for each matter, with ordinary PDFs and a text file with the record. Open "
                        + "it in the Files app or on a computer. Do not share that folder: it holds everything, also what is private."),
                .init(
                    "How do I share files with my firm?",
                    "Choose a folder in iCloud Drive that you share with them, under Backup. Advocatra asks whether it is for your firm. They get readable "
                        + "client folders without what is private, and your full backup beside them is locked. For anybody outside your firm, make a binder."),
                .init(
                    "What is the recovery code for?",
                    "It locks backups that are not in iCloud Drive, so that nobody else can read one. In iCloud Drive, which is encrypted, it is a choice. iCloud Keychain keeps it for you. The printed code is for the day when "
                        + "you cannot get into your Apple Account. If you lose both, nobody can open your backups."),
                .init("Who can read my clients' data?", "Whoever can unlock this device. iOS encrypts the files, and other apps cannot read them. Backups are encrypted by iCloud Drive, and locked with your recovery code anywhere else."),
            ]
        }
    }
}
