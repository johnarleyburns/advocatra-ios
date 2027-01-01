// SPDX-License-Identifier: AGPL-3.0-only
//
// Starter texts, in our own words, not reviewed by a lawyer. Read on 2026-12-28:
// - 16 CFR 314.3, 314.4 and 314.6 (FTC Safeguards Rule), and IRS Publication 5708 (Rev. 8-2024), whose outline the plan follows
// - 12 CFR 1016.4 and 15 U.S.C. 6803(d) (privacy notices)
// - 26 U.S.C. 6107(b), 26 CFR 1.6695-2(b)(4) and (d), 31 CFR 10.6, 10.29(c), 10.30(c) (records)
// - 26 U.S.C. 7216 and 26 CFR 301.7216-1 to -3 (use and disclosure), Circular 230
// - Texas Business and Commerce Code 521.053 (breach notices)

public enum PolicyKind: String, Codable, Sendable, CaseIterable {
    case wisp
    case breach
    case retention
    case privacy
    case conflicts
    case diligence
    case practice

    public var title: String {
        switch self {
        case .wisp: "Written Information Security Plan"
        case .breach: "Data Breach Response Plan"
        case .retention: "Record Retention and Disposal"
        case .privacy: "Privacy Notice for Clients"
        case .conflicts: "Conflicts of Interest"
        case .diligence: "Due Diligence"
        case .practice: "Practice Before the IRS"
        }
    }

    public var about: String {
        switch self {
        case .wisp: "The WISP. The law requires one of every paid tax preparer, whatever the size of the firm."
        case .breach: "Who does what, and who is told, when client information is lost or stolen. Part of the plan in the IRS template."
        case .retention: "How long records are kept, and how they are destroyed. Part of the plan in the IRS template."
        case .privacy: "What you collect, whom you share it with and how you protect it. Clients get this one."
        case .conflicts: "How you look for conflicts and what you do about one."
        case .diligence: "How you ask, check and write down. Procedures that are really followed can count in your favor over Form 8867."
        case .practice: "How the firm keeps the other rules of Circular 230."
        }
    }

    /// Where the rule comes from, or that it is only good practice.
    public var basis: String {
        switch self {
        case .wisp: "16 CFR 314.3(a)"
        case .breach: "IRS Publication 5708"
        case .retention: "16 CFR 314.4(c)(6)"
        case .privacy: "12 CFR 1016.4"
        case .conflicts, .practice: "Circular 230, 10.36"
        case .diligence: "26 CFR 1.6695-2(d)"
        }
    }

    /// Names devices, providers and gaps, which help a thief as well.
    public var isSensitive: Bool { self == .wisp || self == .breach }

    /// 15 U.S.C. 6803(d) frees certified public accountants who are bound to confidentiality by their state, and attorneys are
    /// not regulated as financial institutions here (ABA v. FTC, D.C. Cir. 2005). Both may still give one.
    public func isExpected(of designation: Designation) -> Bool { self != .privacy || designation == .enrolledAgent }

    static let stateLawQuestion = "Which state law on data breaches applies, and whom and by when must you tell?"

    /// A first answer to change, where there is a sensible one.
    public static func suggestion(for question: String, practice: PracticeProfile) -> String? {
        switch question {
        case stateLawQuestion:
            guard practice.address.contains("TX") || practice.address.contains("Texas") else { return nil }
            return "Texas Business and Commerce Code 521.053: the people affected without unreasonable delay and within 60 days after finding "
                + "that a breach occurred, and the Texas Attorney General within 30 days, on the form on its website, if 250 or more Texans "
                + "are affected."
        case peopleQuestion: return "Only \(practice.name). The firm has no employees or contractors with access."
        case yearsQuestion: return "7 years"
        case sizeQuestion: return "The firm keeps information on fewer than 5,000 people."
        case devicesQuestion: return "One iPhone and one iPad, both encrypted and locked with a passcode and Face ID."
        default: return nil
        }
    }

    private static let devicesQuestion = "Which devices hold client information, such as phones, computers and drives?"
    private static let peopleQuestion = "Who may see client information?"
    private static let providersQuestion = "Which companies store or handle client information for you, and for what? Tax software, email, cloud, assistant, shredding."
    private static let sizeQuestion = "Do you keep information on fewer than 5,000 people?"
    private static let yearsQuestion = "How long do you keep a client's file after the work has ended?"
    private static let paperQuestion = "Where are paper records and backups kept, and how are they locked?"

    private static let adoption = """
        # Adoption and review
        {{practitioner}} adopted this policy for {{firm}} on {{date}}. It is reviewed at least once a year, and whenever \
        the work, the devices, the people or the risks change. Earlier versions are kept.
        """

    var starterText: String {
        switch self {
        case .wisp:
            """
            {{firm}}
            {{address}}

            # Purpose and scope
            This plan says how {{firm}} protects the personal and tax information of its clients, on paper and on devices: that it \
            stays secure and confidential, is protected from expected threats, and is not seen or used by anybody who should not. \
            It covers names, Social Security numbers, dates of birth, addresses, income, bank accounts, tax returns and everything else \
            that clients or the IRS provide.

            # Person responsible
            {{practitioner}} is the qualified individual who runs this plan, sees that it is followed and decides on changes.

            # Size of the firm
            [[\(Self.sizeQuestion)]]

            # Who has access
            [[\(Self.peopleQuestion)]]

            # Where client information is
            Devices: [[\(Self.devicesQuestion)]]
            Paper and backups: [[\(Self.paperQuestion)]]
            Client files are kept in Advocatra. iOS encrypts them, and they cannot be opened while the device is locked. {{app_lock}} \
            Every backup it makes is encrypted: iCloud encrypts those in iCloud Drive, and a recovery code that only the firm has locks all others.

            # Risks
            The firm considered at least these: a lost or stolen device; email that pretends to come from a client, the IRS or a software \
            company; stolen passwords; harmful software; papers left in sight or thrown away; a message to the wrong person; a failure at a \
            service provider; fire or water.
            Risks that matter most here, and why: [[Which risks are the greatest for your firm, and what do you do about them?]]

            # Safeguards
            + Every device that holds client information is encrypted and locks by itself.
            + System and app updates are installed promptly.
            + Every account that holds client information asks for a second factor when signing in.
            + Passwords are long, different for every account, and kept in a password manager.
            + Computers run current protection against harmful software.
            + The office wireless network has a strong password and is separate from guests. Public networks are not used for client work \
            without a protected connection.
            + Tax documents are sent only through a protected portal or in an encrypted file, never in plain email.
            + Unexpected requests for client data, money or changed bank details are checked by a call to a known number.
            + Paper is locked away when nobody is there.
            + Who opened or changed client files is checked from time to time, such as the signed-in devices of each account.
            + Before a new device, app or service is used for client information, its security is looked at first.
            + Backups are encrypted, kept apart from the device, and a restore has been tried.
            + The IRS account is checked for returns filed with the firm's PTIN and EFIN that the firm did not prepare.
            + Access ends the same day when somebody leaves, and old devices are erased before they are given away.

            # Service providers
            [[\(Self.providersQuestion)]]
            The firm chooses providers that can protect the information, has them agree to it by contract, and looks at them again \
            from time to time.

            # Training and testing
            Everybody with access learns about new threats at least once a year and follows this plan. The safeguards above are checked at \
            least once a year, and after every incident.

            # Incidents
            The firm follows its Data Breach Response Plan.

            # Keeping and destroying
            The firm follows its policy on record retention and disposal.

            \(Self.adoption)
            """
        case .breach:
            """
            {{firm}}

            # When this applies
            Client information was lost, stolen, seen or used by somebody who should not, or this seems likely. Signs are returns rejected \
            because one was already filed, clients who get IRS letters nobody expected, more returns under the PTIN or EFIN than were filed, or \
            a device that acts strangely or is gone.

            # Who decides
            {{practitioner}} leads the response and decides whom to tell. {{phone}}

            # What could be affected
            Devices: [[\(Self.devicesQuestion)]]
            Providers: [[\(Self.providersQuestion)]]

            # At once
            - Take the affected device or account off the network. Do not erase it.
            - Lock or erase a lost device from afar.
            - Change the passwords, from a device that is not affected.
            - Write down what happened, when it was found, by whom, and what information of which clients it concerns.

            # Whom to tell
            - The IRS Stakeholder Liaison for the area, who passes it on within the IRS. Find the contact on irs.gov.
            - The tax agency of every state for which returns were prepared.
            - The Federal Trade Commission, on its website, as soon as possible and no later than 30 days after discovery, if unencrypted \
            information of 500 or more people was acquired without permission.
            - State law: [[\(Self.stateLawQuestion)]]
            - The police, and the FBI at ic3.gov when it was a crime over the internet.
            - The insurer, the tax software company and others: [[Who else has to know, such as your insurer, software company or lawyer, and how are they reached?]]
            - The clients concerned, as the law requires. The firm tells them what happened, what it did and what they can do, such as an \
            Identity Protection PIN from the IRS.

            # Afterwards
            The firm finds the cause, removes it, restores from a backup, writes down what was decided and why, and changes its \
            security plan where it fell short.

            \(Self.adoption)
            """
        case .retention:
            """
            {{firm}}

            # What is kept, and for how long
            - Client files: [[\(Self.yearsQuestion)]]
            - At the least, the following is kept, even if the client file could go sooner:
            - A copy of each return prepared, or a list with the name, identification number, year and type: 3 years after the end of the \
            return period.
            - Form 8867, its worksheets, and the questions and answers behind it: 3 years.
            - Written consents to a conflict of interest: 36 months after the work has ended.
            - Copies of mailings and other direct advertising, with whom they went to: 36 months.
            - Continuing education records: 4 years after the renewal they count for.
            - Anything about an open examination, collection case, claim, dispute or court case: until it is over.

            # Why that long
            Client information is destroyed no later than two years after it was last used for a service to the client, unless the law or a \
            real need of the firm calls for more. The need here: [[Why do you need client files for that long?]]

            # Destroying
            + Paper is shredded, or destroyed by a company that confirms it in writing.
            + Files are deleted from the app, from computers, from the cloud and, when their time is over, with the backups that hold them.
            + Devices and drives are erased before they leave the firm.

            # The client's own records
            They are returned promptly when the client asks, also during a dispute about fees.

            \(Self.adoption)
            """
        case .privacy:
            """
            {{firm}}
            {{address}}
            {{phone}}

            # What this notice is about
            This is how {{firm}} treats your personal information. It applies while you are a client and after that.

            # What we collect
            What you give us or allow us to get for your tax matters: your name, address, Social Security number, family, income, bank \
            accounts, tax returns and letters from the IRS or a state.

            # Whom we share it with
            - The IRS and state tax agencies, when you ask us to act for you.
            - Companies that help us do the work, such as tax software, who may use it only for that. They are: [[Which kinds of companies receive client information, in words for clients?]]
            - Anybody the law requires, such as by a court order.
            - Anybody else only with your written consent.
            We do not sell your information, and we do not share it for advertising. Because of that, there is nothing you need to opt out of.

            # How we protect it
            Only people who need your information for your work can see it. We follow a written security plan, as federal law requires, \
            and review it at least once a year.

            # Questions
            Please ask {{practitioner}}: {{phone}}.

            In effect from {{date}}.
            """
        case .conflicts:
            """
            {{firm}}

            # Rule
            The firm does not represent a client before the IRS when that is directly against another client, or when there is a \
            significant risk that duties to another client, a former client or somebody else, or an interest of the practitioner, would \
            hold it back.

            # Before the work begins
            The names of the client, the spouse, owners and partners are compared with present and former clients. The result is \
            recorded with its date. This is done again when somebody joins the matter or when interests change, such as a separation.

            # Spouses, partners and companies
            Each is told that interests can come apart, such as over who owes the tax or who knew what.

            # When there is a conflict
            The firm goes on only if it reasonably believes that it can represent each client well, no law forbids it, and each client agrees \
            after being told what it means. Each one confirms this in writing no later than 30 days after agreeing. Otherwise the firm declines or \
            withdraws.

            # Records
            The written consents are kept for at least 36 months after the work has ended, and shown to the IRS on request.

            \(Self.adoption)
            """
        case .diligence:
            """
            {{firm}}

            # Rule
            The firm may rely in good faith on what a client says, but does not ignore what it knows. When something looks incorrect, \
            inconsistent or incomplete, it asks.

            # Every return
            - The client answers an intake list, and it is compared with last year and with the forms received.
            - What does not fit is raised as a concern, with the questions, the answers and the day.
            - No return is given for signature while such a question is open.
            - Penalties that are likely for a position are explained, and how disclosing it could avoid them.

            # Earned income credit, child and other dependent credits, American opportunity credit, head of household
            - Form 8867 is completed from what the client said or what the preparer otherwise knows.
            - The worksheet for each credit is completed and kept.
            - The preparer asks enough to know that the client qualifies and for how much, and writes down the questions and answers at that time.
            - The form, the worksheets, the notes and copies of papers relied on are kept for 3 years.

            # Business income, large expenses, cash and business credits
            The firm asks which records exist, and whether amounts are complete and plausible. It does not claim a credit \
            because somebody promoted it, without looking into the facts itself.

            # When the answers do not hold
            The firm does not sign a return that it knows to be wrong. It tells the client about errors in earlier returns, and what follows from them.

            # Checking
            Once a year, some finished returns are looked through for these steps: [[How many finished returns do you look through each year, and when?]]

            \(Self.adoption)
            """
        case .practice:
            """
            {{firm}}

            # Rule
            Whoever works for {{firm}} before the IRS knows Circular 230 and follows it. {{practitioner}}, {{title}}, is responsible for that.

            # The work
            - The terms of every engagement are put in writing before the work begins.
            - Before the firm speaks with the IRS for a client, the client authorizes it: online, by approving a request from Tax Pro Account, or \
            with a signed Form 2848 or 8821 that the firm uploads, mails or faxes.
            - Deadlines go on a list the day they are known. No matter is delayed without good reason.
            - The firm takes only work it is competent for, or first learns or consults what it needs.
            - Lawful requests of the IRS for records are answered promptly. What may be privileged is looked at first.
            - Clients are told promptly of an error or omission, and of its consequences.
            - Advice rests on facts that were looked into, and never on the chance that nobody audits it.

            # Money
            - Fees are agreed in writing and not unconscionable. A fee that depends on the result is only taken where Circular 230 allows it.
            - Fees do not go above the published ones for 30 days after they were published.
            - A client's refund never goes into an account of the firm, and the firm does not endorse a client's refund check.

            # Confidentiality
            Tax return information is used and disclosed only for the client's work, as the law allows, or with a written consent that names \
            who receives it and why.

            # Advertising
            It is true and promises no results. An enrolled agent is not called certified. Copies of mailings are kept for 36 months.

            # Standing
            The PTIN is renewed every year and continuing education is kept up. Nobody who is suspended or disbarred helps with the work.

            # Checking
            {{practitioner}} goes through a list of these duties once a year, writes down the day, and puts right what falls short.

            \(Self.adoption)
            """
        }
    }
}
