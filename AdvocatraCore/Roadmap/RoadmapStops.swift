// SPDX-License-Identifier: AGPL-3.0-only
//
// The stops, line by line. Sources: IRS Publication 5341 (Rev. 3-2025), its
// glossary, and the page of each notice at taxpayeradvocate.irs.gov (`page`).
// A number of days in a text is the one printed there. The letter in hand
// decides, and the app works out no date.
//
// Ids are stored in the records. Add stops, but never remove or rename an id.

extension Roadmap {
    // MARK: Return preparation and processing

    static let returnPreparation: [RoadmapStop] = [
        .init(
            "documents", "Gathering documents", .client, .preparation,
            map: ["Taxpayer Receives and Gathers Tax Information"], page: "receives-gathers-tax-info",
            "The client collects wage statements, 1099s and other records for the year.",
            ways: ["Everything is here": "preparing", "It will not be ready in time": "extension"]),
        .init(
            "extension", "Filing an extension", .me, .preparation, .decision,
            map: ["Can Taxpayer File Return by Deadline", "Taxpayer Files Extension for More Time", "Does Taxpayer Owe"],
            "An extension gives more time to file, not to pay. If the client owes, estimate the tax and pay with it.",
            ways: ["The client owes": "estimate", "Nothing is owed": "preparing"]),
        .init(
            "estimate", "Client pays the estimated tax", .client, .preparation,
            map: ["Taxpayer Estimates Tax Due and Submits Payment"],
            "The payment goes in with the extension.",
            ways: ["Paid": "preparing"]),
        .init(
            "preparing", "Preparing the return", .me, .preparation,
            map: [
                "Taxpayer Prepares Return", "Paid Return Preparer", "Commercial Tax Software", "Tax Software",
                "Tax Return Preparers", "Taxpayer Seeks Answers to Tax Questions", "IRS Forms and Publications",
            ], page: "taxpayer-prepares-return",
            "You prepare the return in your tax software.",
            ways: ["Ready for review": "review", "Something is unclear": "questions", "It will not be ready in time": "extension"]),
        .init(
            "questions", "Questions to the client", .client, .preparation,
            "Something is missing or unclear.",
            ways: ["Answered": "preparing"]),
        .init(
            "review", "Client reviews the return", .client, .preparation, .decision,
            "The client reads the return before signing.",
            ways: ["Approved": "signature", "Changes needed": "preparing"]),
        .init(
            "signature", "Signature or e-file authorization", .client, .preparation,
            "The client signs the paper return, or allows you to e-file.",
            ways: ["Signed": "ready"]),
        .init(
            "ready", "Ready to file", .me, .preparation, .decision,
            map: ["File Electronically or Paper"],
            "File it in your tax software, or print it for the mail. Advocatra files nothing.",
            ways: ["E-filed": "filed", "On paper": "mailed"]),
        .init(
            "filed", "E-filed, waiting for acceptance", .irs, .preparation, .decision,
            map: ["Taxpayer e-Files Return", "Return Passes Filters"], page: "efile-return",
            "The IRS checks an e-filed return and accepts or rejects it.",
            ways: ["Accepted": "processing", "Rejected": "rejected"]),
        .init(
            "rejected", "E-file rejected", .me, .preparation,
            map: ["Return Rejected", "Taxpayer Addresses e-File Errors and Refiles"], page: "efile-error-refiles",
            "Correct the error and send it again, or file on paper.",
            ways: ["Sent again": "filed", "On paper instead": "mailed"]),
        .init(
            "mailed", "Paper return mailed", .irs, .preparation,
            map: ["Taxpayer Files Return on Paper", "Taxpayer Mails Return"], page: "taxpayer-mails-return",
            "Keep the proof of mailing with the client's documents.",
            ways: ["The IRS has it": "processing"]),
        .init(
            "processing", "IRS is processing", .irs, .processing, .decision,
            map: ["Processing Station", "Balance Due Return", "Refund Claim", "ID Theft Filters", "No ID Theft Filters"],
            "The IRS runs the return through its identity theft filters and looks for errors, questionable credits, and wages "
                + "and withholding that do not match.",
            ways: [
                "No problem": "posted", "Identity must be verified": "identity", "Something is missing": "missing",
                "A math error": "matherror", "Credits are questioned": "credits",
                "Wages or withholding are questioned": "wages", "Another letter": "letter",
            ]),
        .init(
            "identity", "Identity must be verified", .client, .processing, .notice,
            letters: ["Letter 5071C", "CP5071", "CP5071F", "Letter 5747C", "Letter 5216C"],
            map: ["Identity Verified", "Return Processing Stopped, Notice Issued"], page: "letter-5071-c",
            "The IRS stops until the client proves who filed. Letter 5071C allows it online, and Letter 5747C asks for a visit.",
            ways: ["Verified": "processing", "Not verified, processing stopped": "done"]),
        .init(
            "missing", "IRS asks for something missing", .me, .processing, .notice, letters: ["Letter 12C"],
            map: ["Were Errors Found on Return"], page: "letter-12-c",
            "The return is incomplete. Processing goes on once the IRS has what it asks for.",
            ways: ["Sent": "processing"]),
        .init(
            "matherror", "Math error notice", .me, .processing, .notice, letters: ["CP11", "CP12", "CP23", "CP24"],
            map: [
                "IRS Corrects Errors and Posts Return", "IRS Issues Math Error Notice", "Math Error Notice",
                "Taxpayer Agrees With Adjustment",
            ], page: "notice-cp-11-balance-due",
            "The IRS changed the return. The map gives 60 days to ask that the change be taken back.",
            ways: ["The client agrees": "posted", "The client disagrees": "abatement"]),
        .init(
            "abatement", "Asked to take the change back", .irs, .processing, .decision,
            map: ["Taxpayer Requests Abatement Within 60 Days", "Adjustment Remains in Place", "Adjustment Abated"],
            "The change is taken back or stays. A return whose change is taken back can go to exam.",
            ways: ["The change stays, or is taken back": "posted", "The return goes to exam": "examination/letter"]),
        .init(
            "credits", "Refundable credits questioned", .me, .processing, .notice, letters: ["Letter 4800C"],
            map: ["Return Reviewed by IRS for Questionable Refundable Credits", "Did Questioned Credits Get Verified"],
            page: "letter-4800-c",
            "The IRS asks for proof of the credits. Its page says to contact it within 30 days of the notice.",
            ways: ["Verified": "posted", "Not verified": "creditsnotice"]),
        .init(
            "creditsnotice", "Notice of deficiency for the credits", .me, .processing, .notice, letters: ["Letter 3219C"],
            map: ["90-Day Notice of Deficiency"], page: "letter-3219-c",
            "The last day to petition the Tax Court is in the notice.",
            ways: ["No petition, the account is adjusted": "posted", "The client petitions the Tax Court": "tax-court/petition"]),
        .init(
            "wages", "Wages or withholding questioned", .irs, .processing, .notice, letters: ["CP05", "CP05A"],
            map: ["Were Wages and Withholding Verified"], page: "notice-cp05-a",
            "The refund waits while the IRS verifies income and withholding. CP05A asks for records.",
            ways: ["Verified": "posted", "Not verified": "disallowed"]),
        .init(
            "disallowed", "Refund claim disallowed", .me, .processing, .notice, letters: ["Letter 105C", "Letter 106C"],
            map: ["Notice of Claim Disallowance"], page: "notice-of-claim-disallowance",
            "The IRS denies the refund, in full (105C) or in part (106C).",
            ways: [
                "The client accepts it": "posted", "The client appeals": "appeals/refund",
                "The client goes to court": "tax-court/complaint",
            ]),
        .init(
            "letter", "Another letter from the IRS", .me, .processing, .notice,
            letters: ["CP01A", "CP21A", "CP21B", "CP22A", "CP60", "CP62"],
            "A notice about a change or a payment on the account, or an identity protection PIN (CP01A). Find it by its number in the list of all stops.",
            ways: [
                "Answered": "processing", "It is about an exam": "examination/letter",
                "It asks for payment": "collection/notice",
            ]),
        .init(
            "posted", "Return posted, tax assessed", .irs, .processing, .decision,
            map: ["IRS Posts Return", "Account Adjusted", "Assessment Station"],
            "The return is on the client's IRS account. From here it is a refund, a balance, nothing at all, or an exam.",
            ways: [
                "A refund": "refund", "A balance is due": "balance", "Neither": "done",
                "It is picked for an exam": "examination/letter",
            ]),
        .init(
            "refund", "Refund on its way", .irs, .processing, letters: ["CP49"],
            map: ["Refund Due to Taxpayer", "IRS Offsets for IRS Debts", "BFS Offsets for Non-Tax Debts"],
            page: "bureau-of-the-fiscal-service-bfs-offsets-for-non-tax-debts",
            "The refund can go to other tax debts first, and then to debts such as child support or student loans.",
            ways: ["Received, or used for a debt": "done"]),
        .init(
            "balance", "Balance due with the return", .client, .processing, .decision,
            map: ["Balance Due to IRS by Taxpayer", "Does Taxpayer Pay Balance Due"],
            "The client pays, or the IRS begins to collect.",
            ways: ["Paid": "done", "Not paid in full": "collection/notice"]),
        .init(
            "done", "Done", .nobody, .done, .end,
            map: ["Refund, If Any, Issued to Taxpayer", "No Refund or No Balance Due", "No Further Action"],
            "Nothing more to do. Close the matter."),
    ]

    // MARK: Exam

    static let examination: [RoadmapStop] = [
        .init(
            "letter", "Exam letter received", .me, .exam, .notice,
            letters: ["Letter 566S", "Letter 2202", "Letter 2202-B", "Letter 2205-A", "CP75", "CP06"],
            map: ["Screening Station", "Letter Notifying Taxpayer of Audit"],
            page: "letter-notifying-taxpayer-of-audit-with-request-for-additional-information",
            "The return was picked for an exam. The letter lists what the IRS wants to see and how the exam is done.",
            ways: [
                "By mail": "mail", "In an IRS office": "office", "At the client's place": "field",
                "The letter has a report already": "combined", "It is about unreported income (CP2000)": "underreporter",
            ]),
        .init(
            "mail", "Exam by mail", .me, .exam, map: ["Correspondence Exam"],
            "The whole exam runs by letter.",
            ways: ["Collect the records": "gathering"]),
        .init(
            "office", "Exam in an IRS office", .me, .exam, map: ["Office Exam"],
            "The exam is at an IRS office, by appointment.",
            ways: ["Set the appointment": "appointment"]),
        .init(
            "field", "Exam at the client's place", .me, .exam, map: ["Field Exam"],
            "The examiner comes to the client's home or business.",
            ways: ["Set the appointment": "appointment"]),
        .init(
            "appointment", "Appointment set", .me, .exam, .notice, letters: ["Letter 3573"],
            map: ["Appointment Scheduled", "Appointment Confirmation"], page: "appointment-confirmation",
            "The letter confirms the time and place, and what to bring. Enter the date as a deadline.",
            ways: ["Collect the records": "gathering", "It is taking place": "meeting"]),
        .init(
            "combined", "First letter with a 30-day report", .me, .exam, .notice, letters: ["Letter 566B"],
            map: ["Initial Contact Combined With 30-Day Letter and Report"],
            page: "initial-contact-combined-with-30-day-letter-and-report",
            "The first letter already proposes changes. The client has 30 days to send records or ask for Appeals.",
            ways: [
                "The client has records": "gathering", "The client agrees": "agreed", "The client disagrees": "response",
                "No answer": "deficiency",
            ]),
        .init(
            "underreporter", "Unreported income letter", .me, .exam, .notice, letters: ["CP2000", "CP2501", "Letter 1802C"],
            page: "cp-2000",
            "Income, payments or credits do not match what others reported. Letter 1802C is the decision on your answer.",
            ways: [
                "The client agrees": "agreed", "You answer with records": "sent", "Still not settled": "deficiency",
            ]),
        .init(
            "gathering", "Gathering records", .client, .exam, map: ["Taxpayer Provides Documentation"],
            "The client finds the records that the letter asks for.",
            ways: ["Sent": "sent", "The meeting comes first": "meeting"]),
        .init(
            "meeting", "Interview or field visit", .irs, .exam,
            "You meet the examiner, with or without the client.",
            ways: ["The examiner is reviewing": "sent", "More records are needed": "gathering"]),
        .init(
            "sent", "Examiner reviews the records", .irs, .exam, .decision, letters: ["Letter 692", "Letter 1020(DO)"],
            map: ["Documentation Fully or Partially Accepted", "IRS Fully Accepts Taxpayer Documentation"],
            "The examiner accepts the records in full, in part or not at all.",
            ways: [
                "Changes are proposed": "proposed", "Everything is accepted": "nochange", "More records are needed": "gathering",
                "There is a meeting": "meeting",
            ]),
        .init(
            "nochange", "No-change letter", .me, .exam, .notice, letters: ["Letter 3402"], map: ["No Change in Tax"],
            "The exam ends without a change to the tax.",
            ways: ["Filed with the client's documents": "done"]),
        .init(
            "proposed", "Proposed changes (30-day letter)", .me, .exam, .notice, letters: ["Letter 525", "Letter 915"],
            map: ["Audit Report/Letter Giving Taxpayer 30 Days to Respond", "Taxpayer Agrees With Proposed Changes"],
            page: "audit-report-letter-giving-taxpayer-30-days-to-respond",
            "The report explains the proposed changes. The client has 30 days to agree, send more, or ask for Appeals.",
            ways: [
                "The client disagrees": "response", "The client agrees": "agreed", "Try fast track settlement": "fasttrack",
                "No answer": "deficiency",
            ]),
        .init(
            "fasttrack", "Fast track settlement", .irs, .exam, .decision, page: "fts",
            "A voluntary mediation while the case is still in exam.",
            ways: ["Settled": "agreed", "Not settled": "response"]),
        .init(
            "agreed", "Agreed, arranging payment", .client, .exam, map: ["Payment Options"],
            "The client signs the report and decides how to pay.",
            ways: ["Signed": "assessed"]),
        .init(
            "response", "Response or protest sent", .irs, .exam, .decision, map: ["Taxpayer Requests Appeals Conference"],
            "The IRS reconsiders, or sends the case to Appeals.",
            ways: [
                "The case goes to Appeals": "appeals/filed", "The IRS accepts it": "nochange",
                "A new report": "proposed", "A notice of deficiency": "deficiency",
            ]),
        .init(
            "deficiency", "Notice of deficiency (90-day letter)", .me, .exam, .notice,
            letters: ["Letter 3219", "Letter 531", "CP3219A"],
            map: ["90-Day Notice of Deficiency", "Taxpayer Timely Petitions Tax Court"], page: "90-day-notice-of-deficiency",
            "The client can petition the Tax Court before paying: 90 days, or 150 from outside the United States. The last day "
                + "is in the notice.",
            ways: ["No petition": "assessed", "The client petitions the Tax Court": "tax-court/petition"]),
        .init(
            "assessed", "Tax assessed", .me, .exam, .decision, map: ["Taxpayer Disagrees With Assessment"],
            "The tax is on the account. A client who still disagrees has other ways, depending on whether it is paid.",
            ways: [
                "Paid, and the client accepts it": "done", "Paid, and the client wants it back": "refundclaim",
                "Not paid, and the client disagrees": "reconsideration", "Not paid": "collection/notice",
                "It is the other spouse's doing": "innocent-spouse/facts",
            ]),
        .init(
            "reconsideration", "Audit reconsideration requested", .irs, .exam, .decision,
            map: ["Tax Is Not Paid", "Audit Reconsideration"],
            "The IRS looks at the audit again while the balance is unpaid.",
            ways: [
                "The tax is lowered": "done", "Nothing changes": "collection/notice",
                "Offer less because the tax is wrong": "collection/offerliability",
            ]),
        .init(
            "refundclaim", "Refund claim filed", .irs, .exam, .decision, map: ["Tax Is Paid", "Claim for Refund"],
            page: "taxpayer-requests-refund",
            "The client paid the tax and asks for it back.",
            ways: [
                "Allowed": "done", "Disallowed": "claimdenied", "6 months without an answer": "tax-court/complaint",
            ]),
        .init(
            "claimdenied", "Refund claim denied", .me, .exam, .notice, letters: ["Letter 105C", "Letter 106C"],
            page: "letter-105-c",
            "The letter is the legal notice that the refund is denied, in full or in part. "
                + "A suit has to be filed within 2 years of the day the notice of disallowance was mailed, and going to Appeals does not extend that "
                + "(26 U.S.C. 6532(a)). Enter it as a deadline. Only a signed Form 907 extends it.",
            ways: [
                "The client appeals": "appeals/refund", "The client goes to court": "tax-court/complaint",
                "The client accepts it": "done",
            ]),
        .init("done", "Closed", .nobody, .done, .end, "The exam is over. Close the matter."),
    ]

    // MARK: Collection

    static let collection: [RoadmapStop] = [
        .init(
            "notice", "Balance due notice", .me, .collection, .notice, letters: ["CP14", "CP14H", "CP14I", "CP22A", "CP23"],
            map: ["Notice of Tax Due and Demand for Payment", "Balance Paid"], page: "notice-cp14",
            "The first bill. The client pays, disagrees, or needs another way.",
            ways: [
                "The client cannot pay in full": "calling", "Paid in full": "paid", "The client disagrees": "disputed",
                "More notices come": "reminders",
            ]),
        .init(
            "disputed", "Client disagrees with the amount", .me, .collection, .decision,
            map: ["Taxpayer Disagrees With Assessed Amount"], page: "taxpayer-disagrees-with-assessment",
            "What is open depends on whether the tax is paid.",
            ways: [
                "Not paid: ask for audit reconsideration": "examination/reconsideration",
                "Paid: claim a refund": "examination/refundclaim",
                "Offer less because the tax is wrong": "offerliability",
                "It is the other spouse's doing": "innocent-spouse/facts", "It is a penalty": "penalties/notice",
                "The client accepts it after all": "calling",
            ]),
        .init(
            "reminders", "Collection notices", .me, .collection, .notice,
            letters: ["CP501", "CP503", "CP504", "CP504B", "CP71C"], map: ["IRS Sends Taxpayer Collection Notices"],
            page: "irs-sends-taxpayer-collection-notices",
            "Reminders that end with CP504. Without payment or a plan, the IRS decides who collects.",
            ways: ["Talk to the IRS": "calling", "Paid in full": "paid", "The case moves on": "sorted"]),
        .init(
            "calling", "Talking to the IRS about alternatives", .me, .collection,
            map: ["Taxpayer Calls IRS to Discuss Collection Alternatives"],
            page: "taxpayer-calls-irs-to-discuss-collection-alternatives",
            "You ask what the IRS will accept and what it needs to see.",
            ways: ["Collect the financial facts": "financials", "Choose an alternative": "proposal"]),
        .init(
            "sorted", "IRS decides who collects", .irs, .collection, .decision, map: ["Sorting Station"],
            page: "collection-sorting-station-irs-categorizes-taxpayers-case",
            "The case goes to the phone centers, a revenue officer, a queue, or the shelf.",
            ways: [
                "Phone centers (ACS)": "acs", "Revenue officer": "field", "Queue": "queue", "Shelved": "shelved",
            ]),
        .init(
            "acs", "With the phone centers (ACS)", .me, .collection, letters: ["Letter 5972C", "LT16"],
            map: ["Automated Collection System"], page: "lt-16",
            "The Automated Collection System sends notices and answers calls. LT16 can also be about returns not filed.",
            ways: [
                "Talk to the IRS": "calling", "A lien notice comes": "lien", "A levy notice comes": "levy",
                "A refund is taken": "offset",
            ]),
        .init(
            "field", "With a revenue officer", .me, .collection, map: ["Field Collection"],
            "A revenue officer works the case in person.",
            ways: [
                "Collect the financial facts": "financials", "A lien notice comes": "lien", "A levy notice comes": "levy",
            ]),
        .init(
            "queue", "Waiting to be assigned", .irs, .collection, map: ["Case Waiting for Assignment (Queue)"],
            "Nobody works the case yet.",
            ways: [
                "To the phone centers": "acs", "To a revenue officer": "field", "A refund is taken": "offset",
                "Shelved": "shelved",
            ]),
        .init(
            "shelved", "Not assigned (shelved)", .irs, .collection, map: ["Case Not Assigned (Shelved)"],
            "The IRS is not working the case, but can assign it at any time.",
            ways: ["To a private agency": "private", "Assigned again": "sorted", "A refund is taken": "offset"]),
        .init(
            "offset", "Refund applied to the debt", .me, .collection, .notice, letters: ["CP49", "CP16", "CP39"],
            map: ["Refund From Another Year Applied to Debt"], page: "refund-from-another-year-applied-to-debt",
            "The IRS kept a refund and used it for this debt.",
            ways: ["Something is still owed": "calling", "That pays it all": "paid"]),
        .init(
            "private", "With a private collection agency", .me, .collection, letters: ["CP40"],
            map: [
                "Private Debt Collection", "Full Payment", "Installment Agreement (Private)",
                "Case Returns to IRS or IRS Recalls Case",
            ], page: "private-debt-collection",
            "An agency under contract with the IRS has the case. It can take a payment plan, or the case goes back.",
            ways: ["Payment plan": "agreement", "Paid in full": "paid", "The case returns to the IRS": "sorted"]),
        .init(
            "lien", "Notice of federal tax lien", .me, .collection, .notice,
            letters: ["Letter 3172", "Letter 3171", "Letter 3886", "Letter 3177", "Form 668(Y)(c)"],
            map: [
                "Notice of Federal Tax Lien Filed", "Notice of Lien Filed and Right to CDP Hearing",
                "Taxpayer Requests CDP, Equivalent Hearing or CAP",
            ], page: "letter-3172",
            "The lien is in the public records. The map gives 30 days for a due process hearing and 1 year for an equivalent "
                + "hearing.",
            ways: [
                "Ask for a due process hearing": "cdp/request", "Ask for an equivalent hearing": "cdp/equivalent",
                "Use the Collection Appeals Program": "appeals/cap", "Ask for relief from the lien": "lienrelief",
                "No hearing": "actions",
            ]),
        .init(
            "levy", "Notice of intent to levy", .me, .collection, .notice, letters: ["Letter 1058", "LT11", "Letter 11", "CP90", "CP297", "CP297A", "CP77", "CP92", "CP242"],
            map: ["Notice of Intent to Levy and Right to CDP Hearing"], page: "notice-of-intent-to-levy",
            "The IRS is about to take income or property, or has just taken it. The map gives 30 days for a due process hearing and 1 year for an "
                + "equivalent hearing.",
            ways: [
                "Ask for a due process hearing": "cdp/request", "Ask for an equivalent hearing": "cdp/equivalent",
                "Use the Collection Appeals Program": "appeals/cap", "Choose an alternative": "proposal",
                "No hearing": "actions",
            ]),
        .init(
            "actions", "IRS is collecting", .me, .collection, .decision, map: ["Collection Station"],
            page: "collection-station-collection-actions",
            "The IRS can levy, seize or sue. An alternative is still open.",
            ways: [
                "Choose an alternative": "proposal", "Levy or seizure": "seizure", "The government sues": "suit",
            ]),
        .init(
            "seizure", "Levy or seizure of property", .me, .collection, map: ["Levy/Seizure of Assets"],
            page: "levy-seizure-of-assets",
            "Wages, bank accounts or other property are taken for the debt.",
            ways: [
                "Ask for relief from the levy": "levyrelief", "Choose an alternative": "proposal",
                "Use the Collection Appeals Program": "appeals/cap", "That pays it all": "paid",
            ]),
        .init(
            "suit", "Government lawsuit", .court, .litigation,
            map: [
                "Lien Enforcement", "Government Files Suit in Court", "Reduce Assessment to Judgment",
                "Foreclosure of Tax Lien", "Action to Enforce Levy",
            ], page: "collection-station-litigation-track",
            "To turn the debt into a judgment, which gives the IRS more time, to foreclose the lien, or to enforce a levy.",
            ways: ["Back to collection": "actions", "It is settled": "done"]),
        .init(
            "financials", "Gathering financial information", .client, .collection,
            "Income, expenses, property and debts, for the financial statement.",
            ways: ["Everything is here": "proposal"]),
        .init(
            "proposal", "Choosing an alternative", .me, .collection, .decision,
            map: ["Collection Alternatives Station", "Taxpayer Requests Collection Appeals Program"],
            page: "collection-alternatives-station",
            "Decide what to ask for and prepare the forms.",
            ways: [
                "Installment agreement": "installment", "Partial payment plan": "partial", "Offer in compromise": "offer",
                "Currently not collectible": "cnc", "Relief from a levy": "levyrelief", "Relief from a lien": "lienrelief",
                "Bankruptcy": "bankruptcy", "The client pays in full": "paid", "Another request": "submitted",
            ]),
        .init(
            "installment", "Installment agreement requested", .irs, .collection, .decision, map: ["Installment Agreement"],
            page: "installment-agreements",
            "Monthly payments until the debt is paid.",
            ways: ["Accepted": "agreement", "Refused": "appeals/cap", "Try something else": "proposal"]),
        .init(
            "partial", "Partial payment plan requested", .irs, .collection, .decision,
            map: ["Partial Pay Installment Agreement"], page: "partial-payment-installment-agreement",
            "Monthly payments that the client can afford, although they will not pay it all.",
            ways: ["Accepted": "agreement", "Refused": "appeals/cap", "Try something else": "proposal"]),
        .init(
            "cnc", "Currently not collectible", .irs, .collection, map: ["Currently Not Collectible"],
            page: "currently-not-collectible",
            "The tax is owed, but the client cannot pay now. The IRS can look at the finances again later.",
            ways: ["The client can pay again": "calling", "Nothing more for now": "done"]),
        .init(
            "offer", "Preparing an offer in compromise", .me, .collection, .decision, map: ["Offer in Compromise"],
            page: "offer-in-compromise",
            "Three grounds, each with its own proof.",
            ways: [
                "The client cannot pay it all": "offercollect", "The tax is wrong": "offerliability",
                "Collecting would be unfair": "offereta",
            ]),
        .init(
            "offercollect", "Offer sent: cannot pay it all", .irs, .collection, .decision,
            map: ["Doubt As to Collectability"], page: "offer-in-compromise",
            "Doubt as to collectibility. The IRS weighs the offer against income and property.",
            ways: ["Accepted": "agreement", "Rejected, the client appeals": "appeals/protest", "Try something else": "proposal"]),
        .init(
            "offerliability", "Offer sent: the tax is wrong", .irs, .collection, .decision,
            map: ["Doubt As to Liability", "Offer in Compromise (Doubt As to Liability)"], page: "offer-in-compromise",
            "Doubt as to liability. It is about the tax itself, not about what the client can pay.",
            ways: ["Accepted": "agreement", "Rejected, the client appeals": "appeals/protest", "Try something else": "proposal"]),
        .init(
            "offereta", "Offer sent: collecting would be unfair", .irs, .collection, .decision,
            map: ["Effective Tax Administration"], page: "offer-in-compromise",
            "Effective tax administration: equity, public policy or economic hardship.",
            ways: ["Accepted": "agreement", "Rejected, the client appeals": "appeals/protest", "Try something else": "proposal"]),
        .init(
            "levyrelief", "Choosing relief from a levy", .me, .collection, .decision, map: ["Levy Relief"], page: "levy-relief",
            "What to ask for depends on what is wrong with the levy.",
            ways: [
                "It causes hardship": "levyrelease", "It hit someone else's property": "levywrongful",
                "Money must come back": "levyreturn",
            ]),
        .init(
            "levyrelease", "Levy release requested", .irs, .collection, .decision,
            map: ["Levy Release (With Economic Hardship)"], page: "levy-release",
            "The levy keeps the client from meeting basic living expenses.",
            ways: ["Released": "calling", "Refused": "appeals/cap"]),
        .init(
            "levywrongful", "Wrongful levy claimed", .irs, .collection, .decision, map: ["Wrongful Levy"], page: "wrongful-levy",
            "The property belongs to someone who does not owe the tax.",
            ways: ["Released": "calling", "Refused": "appeals/cap"]),
        .init(
            "levyreturn", "Return of levied money requested", .irs, .collection, .decision, map: ["Return of Levy Proceeds"],
            page: "return-of-levy-proceeds",
            "You ask the IRS to give back what the levy took.",
            ways: ["Returned": "calling", "Refused": "appeals/cap"]),
        .init(
            "lienrelief", "Choosing relief from a lien", .me, .collection, .decision, map: ["Lien Relief"], page: "lien-relief",
            "Four different requests, each with its own form or proof.",
            ways: [
                "Take the public notice back": "lienwithdraw", "Free one property": "liendischarge",
                "Let another lender go first": "liensubordination", "The debt is settled": "lienrelease",
            ]),
        .init(
            "lienwithdraw", "Lien withdrawal requested", .irs, .collection, .decision,
            map: ["Withdrawal of Notice of Federal Tax Lien"], page: "withdrawal-of-nftl",
            "The public notice is taken back. The client may still owe the tax.",
            ways: ["Granted": "calling", "Refused": "appeals/cap"]),
        .init(
            "liendischarge", "Lien discharge requested", .irs, .collection, .decision, map: ["Lien Discharge"],
            page: "lien-discharge",
            "One property is freed, for example to sell it.",
            ways: ["Granted": "calling", "Refused": "appeals/cap"]),
        .init(
            "liensubordination", "Lien subordination requested", .irs, .collection, .decision, map: ["Lien Subordination"],
            page: "lien-subordination",
            "Another creditor moves ahead of the IRS, for example to refinance.",
            ways: ["Granted": "calling", "Refused": "appeals/cap"]),
        .init(
            "lienrelease", "Lien release requested", .irs, .collection, map: ["Lien Release"], page: "lien-release",
            "The debt is paid or no longer owed, so the lien ends.",
            ways: ["Released": "done"]),
        .init(
            "bankruptcy", "Bankruptcy", .court, .litigation,
            map: ["Bankruptcy (Insolvency)", "Taxpayer Files for Bankruptcy in Federal Court"], page: "collection-bankruptcy",
            "The client files in federal bankruptcy court. Bring in a bankruptcy lawyer.",
            ways: ["The case is over, tax is left": "calling", "Nothing is left": "done"]),
        .init(
            "submitted", "Another request submitted", .irs, .collection, .decision,
            "A request that has no stop of its own.",
            ways: ["Accepted": "agreement", "Refused": "appeals/cap", "Try something else": "proposal"]),
        .init(
            "agreement", "Agreement in place, client pays", .client, .collection, letters: ["CP521", "CP523"],
            page: "notice-cp521-monthly-installment-agreement-payment-reminder-sb-se-notice",
            "CP521 is the monthly reminder. CP523 warns that the IRS means to end the agreement.",
            ways: ["Everything is paid": "paid", "A payment was missed": "calling", "The IRS ends it": "appeals/cap"]),
        .init(
            "paid", "Paid in full", .me, .collection, .decision, map: ["Pay Tax Due in Full", "Taxpayer Requests Refund"],
            page: "balance-paid",
            "The debt is gone. The client can still ask for money back.",
            ways: [
                "Nothing more": "done", "There is a lien to release": "lienrelease",
                "The client wants it back": "examination/refundclaim",
            ]),
        .init(
            "done", "Resolved", .nobody, .done, .end, map: ["Case Closed"], page: "case-closed",
            "Paid, or in a status where the IRS asks for nothing now."),
    ]

    // MARK: Appeals

    static let appeals: [RoadmapStop] = [
        .init(
            "protest", "Preparing the protest", .me, .appeals, map: ["Appeal Station"],
            "A small case request or a formal written protest. The last day is in the letter you answer.",
            ways: ["Sent": "filed"]),
        .init(
            "filed", "Protest filed", .irs, .appeals, letters: ["Letter 5157", "Letter 3324", "Letter 3820"],
            map: ["Taxpayer Protests 30-Day Letter"], page: "letter-5157",
            "Appeals confirms that it has the case. Letter 3820 is for an offer in compromise.",
            ways: ["An appeals officer has it": "assigned"]),
        .init(
            "assigned", "Appeals officer assigned", .me, .appeals, .notice,
            letters: ["Letter 965", "Letter 966", "Letter 5248"], page: "letter-965",
            "The letter sets the conference or asks you to set one.",
            ways: ["The conference is set": "conference"]),
        .init(
            "conference", "Conference", .me, .appeals, map: ["Face-to-Face or Telephone Conference"],
            "In person, by phone or by video.",
            ways: ["Held": "considering", "Another one follows": "assigned"]),
        .init(
            "considering", "Appeals is considering", .irs, .appeals, map: ["Hazards of Litigation"],
            page: "hazards-of-litigation",
            "Appeals weighs what could happen in court, for both sides.",
            ways: ["A settlement is offered": "offer", "A decision comes": "decision"]),
        .init(
            "offer", "Settlement offered", .client, .appeals, .decision,
            "The client decides whether to take it.",
            ways: [
                "The client accepts": "settled", "Accepted in part": "reserved", "More talks": "considering",
                "The client refuses": "deficiency",
            ]),
        .init(
            "decision", "Appeals decision received", .me, .appeals, .decision,
            "Four outcomes on the map.",
            ways: [
                "Appeals agrees with the client": "won", "The client agrees with Appeals": "settled",
                "No agreement, or only in part": "deficiency", "Settled with some issues kept open": "reserved",
            ]),
        .init(
            "won", "Appeals agrees with the client", .me, .appeals, .notice, letters: ["Letter 913", "Letter 2682", "Letter 1278"],
            map: ["Appeals Agrees With Taxpayer"], page: "appeals-agrees-with-taxpayer",
            "The closing letter. Letter 2682 allows a refund claim in full, and Letter 1278 takes penalties away.",
            ways: ["Filed with the client's documents": "done"]),
        .init(
            "settled", "Client agrees, tax assessed", .me, .appeals, .notice, letters: ["Letter 913"],
            map: ["Taxpayer Agrees With Appeals", "Tax Assessed"], page: "letter-913",
            "The settlement is approved and the tax goes on the account.",
            ways: ["Paid": "done", "Not paid": "collection/notice"]),
        .init(
            "reserved", "Settled, with some issues kept open", .me, .appeals, map: ["Settlement With Reservations"],
            "The tax is assessed. The client can still claim a refund on what was kept open.",
            ways: ["Nothing more": "done", "Claim a refund": "examination/refundclaim", "Not paid": "collection/notice"]),
        .init(
            "deficiency", "Notice of deficiency from Appeals", .me, .appeals, .notice, letters: ["Letter 894"],
            map: ["No Agreement or Partial Agreement", "90-Day Notice of Deficiency", "Taxpayer Timely Petitions"],
            page: "90-day-notice-of-deficiency",
            "For what stays open. The last day to petition the Tax Court is in the notice.",
            ways: ["The client petitions the Tax Court": "tax-court/petition", "No petition, the tax is assessed": "settled"]),
        .init(
            "refund", "Appealing a denied refund claim", .me, .appeals, map: ["Taxpayer Appeals Refund Claim Denial"],
            "You ask Appeals to look at the claim again. "
                + "A suit has to be filed within 2 years of the day the notice of disallowance was mailed, and going to Appeals does not extend that "
                + "(26 U.S.C. 6532(a)). Enter it as a deadline. Only a signed Form 907 extends it.",
            ways: ["Sent": "refundreview"]),
        .init(
            "refundreview", "Appeals considers the refund claim", .irs, .appeals, .decision,
            map: ["Appeals Considers Refund Claim"],
            "Appeals allows the claim or denies it in full or in part.",
            ways: ["Allowed": "won", "Denied, in full or in part": "refunddenied"]),
        .init(
            "refunddenied", "Appeals denies the refund claim", .me, .appeals, .notice, letters: ["Letter 1277"],
            map: ["Notice of Partial or Full Claim Disallowance", "Taxpayer Files Complaint in Court"], page: "letter-1277",
            "The client can go to federal court. "
                + "A suit has to be filed within 2 years of the day the notice of disallowance was mailed, and going to Appeals does not extend that "
                + "(26 U.S.C. 6532(a)). Enter it as a deadline. Only a signed Form 907 extends it.",
            ways: ["The client goes to court": "tax-court/complaint", "The client accepts it": "done"]),
        .init(
            "cap", "Collection appeal (CAP) requested", .irs, .appeals,
            letters: [
                "Letter 3171", "Letter 3886", "Letter 3177", "Letter 4052", "Letter 2272C", "Letter 5259", "Letter 2975",
                "CP523", "Letter 5603", "Letter 4205", "Letter 4027", "Letter 4711", "Letter 3975", "Letter 1058",
            ], map: ["Taxpayer Files CAP Request"], page: "collection-appeals-program-cap",
            "An appeal against a lien, a levy, or a refused or ended payment plan. The letters here are the ones it can follow.",
            ways: ["The conference is set": "capconference"]),
        .init(
            "capconference", "CAP conference", .me, .appeals, map: ["Appeals Conference"],
            "Appeals looks at the collection action, not at the tax itself.",
            ways: ["The decision comes": "capdecision"]),
        .init(
            "capdecision", "CAP decision", .me, .appeals, .notice, letters: ["Letter 5100"], map: ["Appeals Determination"],
            page: "letter-5100",
            "The client cannot take a CAP decision to the Tax Court.",
            ways: ["Back to collection": "collection/actions", "It is settled": "done"]),
        .init("done", "Closed", .nobody, .done, .end, "Appeals is finished. Close the matter."),
    ]

    // MARK: Collection due process

    static let cdp: [RoadmapStop] = [
        .init(
            "notice", "Notice of hearing rights received", .me, .collection, .notice,
            letters: ["Letter 3172", "Letter 1058", "LT11", "Letter 11", "CP90", "CP297", "CP297A", "CP77", "CP92", "CP242"], page: "collection-due-process-cdp",
            "A lien notice or a notice of intent to levy. The last day to ask for a hearing is in it.",
            ways: ["Ask for a hearing": "request", "The 30 days are over": "equivalent"]),
        .init(
            "request", "Preparing the hearing request", .me, .collection, letters: ["Form 12153"],
            map: ["Taxpayer Files CDP Request Within 30 Days"], page: "form-12153",
            "Within 30 days of the notice, so that the client can go to the Tax Court afterwards.",
            ways: ["Sent": "filed", "It is too late": "equivalent"]),
        .init(
            "filed", "Hearing requested", .irs, .appeals,
            letters: ["Letter 4837", "Letter 4380", "Letter 3846", "Letter 4381", "Letter 4993"], page: "letter-4837",
            "Appeals confirms the request. Letter 4381 says that it is disregarded, and Letter 4993 that it goes to another "
                + "office.",
            ways: ["Prepare for the hearing": "preparing", "The client gives up the hearing": "withdrawn"]),
        .init(
            "equivalent", "Equivalent hearing requested", .irs, .appeals,
            map: ["Taxpayer Files Equivalent Hearing Request Within 1 Year"], page: "equivalent-hearing-within-1-year",
            "Within 1 year of a levy notice, or 1 year and 5 business days after a lien was filed: see Form 12153. The client cannot take the decision to the Tax Court.",
            ways: ["The hearing is held": "equivalentheld"]),
        .init(
            "preparing", "Preparing for the hearing", .me, .appeals, letters: ["Letter 4388"],
            "Collection alternatives, financial statement and returns. Letter 4388 asks the client to withdraw.",
            ways: ["The hearing is held": "held", "The client gives up the hearing": "withdrawn"]),
        .init(
            "held", "Hearing held", .irs, .appeals, .decision, map: ["CDP: Appeals Considers"],
            "Appeals checks whether the IRS followed the law, the alternatives, spouse relief, and whether collection is more "
                + "intrusive than it must be.",
            ways: ["The determination comes": "determination", "Everything is agreed": "agreed"]),
        .init(
            "determination", "Determination received", .me, .appeals, .notice,
            letters: ["Letter 3193", "Letter 4389", "Letter 4390"],
            map: [
                "CDP Determination Letter", "CDP: Appeals Does Not Agree With Taxpayer",
                "Taxpayer Files Petition Within 30 Days of CDP Determination",
            ], page: "letter-3193",
            "The map gives 30 days to petition the Tax Court. The last day is in the letter.",
            ways: [
                "The client accepts it, collection goes on": "collection/actions",
                "The client petitions the Tax Court": "tax-court/petition", "Appeals agrees with the client": "agreed",
            ]),
        .init(
            "equivalentheld", "Equivalent hearing held", .irs, .appeals,
            "Appeals looks at the same questions as in a due process hearing.",
            ways: ["The decision comes": "equivalentdecision"]),
        .init(
            "equivalentdecision", "Equivalent hearing decision", .me, .appeals, .notice,
            letters: ["Letter 3210", "Letter 4439", "Letter 4440"], map: ["Equivalent Hearing Letter"], page: "letter-3210",
            "There is no court review of this decision.",
            ways: ["Appeals agrees with the client": "agreed", "Collection goes on": "collection/actions"]),
        .init(
            "agreed", "Agreed with Appeals", .me, .appeals, letters: ["Form 12257", "Letter 5145"],
            map: ["CDP: Appeals Agrees With Taxpayer"], page: "form-12257",
            "Form 12257 gives up the right to go to court because the case is agreed.",
            ways: ["Nothing more": "done", "The client pays under an agreement": "collection/agreement"]),
        .init(
            "withdrawn", "Request withdrawn", .me, .appeals, letters: ["Form 12256", "Letter 4383"], page: "letter-4383",
            "Form 12256 withdraws the request, and Letter 4383 confirms it.",
            ways: ["Nothing more": "done", "Collection goes on": "collection/actions"]),
        .init("done", "Closed", .nobody, .done, .end, "The hearing is over. Close the matter."),
    ]

    // MARK: Court

    static let taxCourt: [RoadmapStop] = [
        .init(
            "petition", "Preparing the petition", .me, .litigation, .notice,
            letters: ["Letter 3219", "Letter 3288", "Letter 3193", "Letter 894", "Letter 531"],
            map: ["Litigation Station", "90-Day Notice of Deficiency", "General Claims Taxpayer Can Bring"],
            page: "90-day-notice-of-deficiency",
            "A deficiency, spouse relief, a due process determination, interest abatement or administrative costs. The last day "
                + "is in the notice.",
            ways: ["Filed": "filed"]),
        .init(
            "filed", "Petition filed", .irs, .litigation, map: ["Taxpayer Files Tax Court Petition"],
            "The court gives the case a docket number, and the IRS answers.",
            ways: ["The IRS answers": "answer"]),
        .init(
            "answer", "Answer received", .me, .litigation, .decision, map: ["Previous IRS Appeal"],
            "If Appeals has not had the case before, it goes there first.",
            ways: ["Appeals has not had it": "appeals", "Appeals has had it": "preparation"]),
        .init(
            "appeals", "Settlement talks with Appeals or Counsel", .irs, .litigation, .decision, letters: ["Letter 970"],
            map: ["Appeals Consideration"], page: "letter-970-conference-invitation-docketed-case",
            "Letter 970 invites you to a conference on a docketed case.",
            ways: ["No settlement": "preparation", "Settled": "settled"]),
        .init(
            "settled", "Settled", .me, .litigation, .decision, map: ["Case Settled", "Taxpayer Owes Tax"],
            "The court enters the agreed decision.",
            ways: ["The client owes nothing": "done", "The client owes tax": "collection/notice"]),
        .init(
            "preparation", "Discovery and stipulations", .me, .litigation,
            "Both sides exchange papers and agree on the facts that are not in dispute.",
            ways: ["On a calendar": "calendar", "Settled": "settled"]),
        .init(
            "calendar", "On a trial calendar", .me, .litigation,
            "The court has set a session. Enter its dates as deadlines.",
            ways: ["Tried or submitted": "submitted", "Settled": "settled"]),
        .init(
            "submitted", "Tried or submitted", .court, .litigation,
            "The judge has the case.",
            ways: ["The decision comes": "decision"]),
        .init(
            "decision", "Tax Court decision", .me, .litigation, .decision,
            map: [
                "Tax Court Decision", "Taxpayer Owes Tax and Does Not Appeal",
                "Taxpayer Prevails and Government Does Not Appeal",
            ],
            "The glossary of the map says that a decision becomes final 90 days after it is entered, unless someone appeals.",
            ways: [
                "The client wins, no appeal": "done", "The client owes tax, no appeal": "collection/notice",
                "Someone appeals": "circuit",
            ]),
        .init(
            "complaint", "Preparing a refund suit", .me, .litigation, letters: ["Letter 105C", "Letter 106C"],
            map: ["Refund Claim Disallowed or 6 Months Since Filed", "Taxpayer Files Complaint in Court"],
            page: "notice-of-claim-disallowance",
            "In federal court, after the claim is denied or 6 months have passed. Bring in a lawyer admitted there. "
                + "A suit has to be filed within 2 years of the day the notice of disallowance was mailed, and going to Appeals does not extend that "
                + "(26 U.S.C. 6532(a)). Enter it as a deadline. Only a signed Form 907 extends it.",
            ways: ["Filed": "federal"]),
        .init(
            "federal", "In federal court", .court, .litigation,
            "The court hears the suit for a refund.",
            ways: ["The decision comes": "federaldecision"]),
        .init(
            "federaldecision", "Federal court decision", .me, .litigation, .decision, map: ["Federal Court Decision"],
            "Either side can appeal.",
            ways: [
                "The client wins, no appeal": "done", "The client owes tax, no appeal": "collection/notice",
                "Someone appeals": "circuit",
            ]),
        .init(
            "circuit", "In the court of appeals", .court, .litigation,
            map: ["Taxpayer or Government Appeals", "Federal Appeals Court"],
            "The United States Court of Appeals reviews the decision.",
            ways: ["The decision comes": "circuitdecision"]),
        .init(
            "circuitdecision", "Court of appeals decision", .me, .litigation, .decision, map: ["Federal Appeals Court Decision"],
            "The last review short of the Supreme Court.",
            ways: [
                "The client wins": "done", "The client owes tax": "collection/notice", "To the Supreme Court": "supreme",
            ]),
        .init(
            "supreme", "At the Supreme Court", .court, .litigation, .decision, map: ["United States Supreme Court"],
            "The end of the road in court.",
            ways: ["The client wins": "done", "The client owes tax": "collection/notice"]),
        .init("done", "Closed", .nobody, .done, .end, "The court case is over. Close the matter."),
    ]

    // MARK: Kinds that the IRS map has no line for

    static let penalties: [RoadmapStop] = [
        .init(
            "notice", "Penalty notice received", .me, .other, .notice,
            "The IRS charged a penalty. The notice says which one."),
        .init(
            "facts", "Gathering facts from the client", .client, .other,
            "What happened, when, and what the client did about it."),
        .init("drafting", "Drafting the request", .me, .other, "Form 843 or a letter, with the proof."),
        .init(
            "sent", "Relief requested", .irs, .other, .decision,
            "The IRS removes the penalty, or not.",
            ways: ["Granted": "done", "Denied": "denied"]),
        .init(
            "denied", "Denied, considering an appeal", .me, .other, .decision,
            "The letter says how to appeal and by when.",
            ways: ["The client appeals": "appealed", "Paid": "done", "Not paid": "collection/notice"]),
        .init(
            "appealed", "In Appeals", .irs, .appeals, .decision, letters: ["Letter 1277", "Letter 1278"], page: "letter-1277",
            "Letter 1278 removes the penalty in full. Letter 1277 denies it, or removes only a part.",
            ways: ["Removed": "done", "Not removed, or only a part": "collection/notice"]),
        .init("done", "Closed", .nobody, .done, .end, "Close the matter."),
    ]

    static let innocentSpouse: [RoadmapStop] = [
        .init(
            "facts", "Gathering facts from the client", .client, .other, map: ["Innocent Spouse Claim"], page: "innocent-spouse",
            "What the client knew, signed and gained from the joint return."),
        .init("drafting", "Preparing the request", .me, .other, "Form 8857, with the client's story and proof."),
        .init(
            "filed", "Request filed", .irs, .other,
            "The IRS reviews the request."),
        .init(
            "preliminary", "Preliminary determination", .me, .other, .decision,
            "The letter says how to disagree and by when.",
            ways: ["The client accepts it": "final", "Someone appeals": "appeals"]),
        .init(
            "appeals", "In Appeals", .irs, .appeals, "Appeals decides again.",
            ways: ["The decision comes": "final"]),
        .init(
            "final", "Final determination", .me, .other, .notice, letters: ["Letter 3288"], page: "letter-3288",
            "Letter 3288 is the final decision of Appeals. The last day to petition the Tax Court is in the letter.",
            ways: [
                "Relief is granted": "done", "The client petitions the Tax Court": "tax-court/petition",
                "Denied, tax is owed": "collection/notice",
            ]),
        .init("done", "Closed", .nobody, .done, .end, "Close the matter."),
    ]

    static let employmentTax: [RoadmapStop] = [
        .init("contact", "IRS contact received", .me, .other, .notice, "A letter or a visit about payroll taxes."),
        .init("gathering", "Gathering payroll records", .client, .other, "Returns, deposits, bank records and who signed."),
        .init("interview", "Interview", .me, .other, "The IRS asks who decided which bills were paid."),
        .init("review", "IRS is reviewing", .irs, .other, "The IRS decides whom to hold responsible."),
        .init(
            "proposed", "Proposed assessment received", .me, .other, .notice, letters: ["Letter 1153"],
            "Letter 1153 proposes the trust fund recovery penalty. The time to protest is in it.",
            ways: ["The client protests": "protest", "The client accepts it": "assessed"]),
        .init(
            "protest", "Protest sent", .irs, .other, .decision, "Appeals decides.",
            ways: ["Assessed": "assessed", "Dropped": "done"]),
        .init(
            "assessed", "Assessed", .me, .other, .decision, "The penalty is on the account.",
            ways: ["Paid": "done", "Not paid": "collection/notice"]),
        .init("done", "Closed", .nobody, .done, .end, "Close the matter."),
    ]

    static let informationReporting: [RoadmapStop] = [
        .init(
            "notice", "Notice received", .me, .other, .notice,
            "The IRS writes about W-2s, 1099s or other forms that the client files about others."),
        .init("gathering", "Gathering records", .client, .other, "Copies of what was filed, and proof of when."),
        .init("drafting", "Drafting the response", .me, .other, "Explain what happened and correct what was wrong."),
        .init("sent", "Response sent", .irs, .other, "The IRS decides."),
        .init(
            "decision", "IRS decision received", .me, .other, .decision, "The letter says what is owed, if anything.",
            ways: ["Nothing more": "done", "The client appeals": "appeals/protest", "Tax or penalty is owed": "collection/notice"]),
        .init("done", "Closed", .nobody, .done, .end, "Close the matter."),
    ]

    static let other: [RoadmapStop] = [
        .init(
            "opened", "Opened", .me, .other, "For work that fits no other kind.",
            ways: ["You work on it": "working", "The client must act": "client"]),
        .init("client", "Waiting on the client", .client, .other, "Something is missing.", ways: ["It is here": "working"]),
        .init(
            "working", "Working on it", .me, .other, "Your turn.",
            ways: ["Sent to the IRS": "irs", "The client must act": "client", "Finished": "done"]),
        .init(
            "irs", "Waiting on the IRS", .irs, .other, "The IRS has it.",
            ways: ["Finished": "done", "Back to you": "working"]),
        .init("done", "Done", .nobody, .done, .end, "Close the matter."),
    ]
}
