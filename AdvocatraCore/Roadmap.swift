// SPDX-License-Identifier: AGPL-3.0-only

/// Who has to act next.
public enum WaitingOn: String, Sendable, Equatable {
    case me = "You"
    case client = "Client"
    case irs = "IRS"
    case court = "Tax Court"
    case nobody = "Nobody"
}

/// One stop on a matter's roadmap. The id is stored in the records and never
/// changes; the title may.
public struct RoadmapStop: Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let waitingOn: WaitingOn

    init(_ id: String, _ title: String, _ waitingOn: WaitingOn) {
        self.id = id
        self.title = title
        self.waitingOn = waitingOn
    }
}

/// Where a matter can stand, in the usual order. The lines follow the Taxpayer
/// Advocate Service's Taxpayer Roadmap (IRS Publication 5341: preparation,
/// processing, exam, appeals, litigation, collection), cut down to the stops at
/// which a practitioner does something or waits for someone.
///
/// It is a tracker, not advice. A matter may skip stops or go back, and no stop
/// carries a deadline: the practitioner enters those from the letter in hand.
public enum Roadmap {
    public static func current(of matter: Matter) -> RoadmapStop {
        let stops = stops(for: matter.category)
        return stops.first { $0.id == matter.roadmapStop } ?? stops[0]
    }

    public static func stops(for category: MatterCategory) -> [RoadmapStop] {
        switch category {
        case .returnPreparation:
            [
                .init("documents", "Gathering documents", .client),
                .init("preparing", "Preparing the return", .me),
                .init("questions", "Questions to the client", .client),
                .init("review", "Client reviews the return", .client),
                .init("signature", "Signature or e-file authorization", .client),
                .init("ready", "Ready to file in tax software or by mail", .me),
                .init("filed", "Filed, waiting for acceptance", .irs),
                .init("processing", "IRS is processing", .irs),
                .init("letter", "IRS sent a letter", .me),
                .init("done", "Done", .nobody),
            ]
        case .examination:
            [
                .init("letter", "Exam letter received", .me),
                .init("gathering", "Gathering records", .client),
                .init("sent", "Records sent to the examiner", .irs),
                .init("meeting", "Interview or field visit", .irs),
                .init("proposed", "Proposed changes received", .me),
                .init("response", "Response or protest sent", .irs),
                .init("deficiency", "Notice of deficiency received", .me),
                .init("assessed", "Tax assessed", .irs),
                .init("done", "Closed", .nobody),
            ]
        case .appeals:
            [
                .init("protest", "Preparing the protest", .me),
                .init("filed", "Protest filed", .irs),
                .init("assigned", "Appeals officer assigned", .me),
                .init("conference", "Conference", .me),
                .init("considering", "Appeals is considering", .irs),
                .init("offer", "Settlement offered", .client),
                .init("decision", "Appeals decision received", .me),
                .init("done", "Closed", .nobody),
            ]
        case .collection:
            [
                .init("notice", "Balance due notice", .me),
                .init("financials", "Gathering financial information", .client),
                .init("levy", "Notice of intent to levy", .me),
                .init("lien", "Notice of federal tax lien", .me),
                .init("proposal", "Preparing a proposal", .me),
                .init("submitted", "Proposal submitted", .irs),
                .init("agreement", "Agreement in place, client pays", .client),
                .init("done", "Resolved", .nobody),
            ]
        case .cdp:
            [
                .init("notice", "Notice of hearing rights received", .me),
                .init("request", "Preparing the hearing request", .me),
                .init("filed", "Hearing requested", .irs),
                .init("preparing", "Preparing for the hearing", .me),
                .init("held", "Hearing held", .irs),
                .init("determination", "Determination received", .me),
                .init("done", "Closed", .nobody),
            ]
        case .penalties:
            [
                .init("notice", "Penalty notice received", .me),
                .init("facts", "Gathering facts from the client", .client),
                .init("drafting", "Drafting the request", .me),
                .init("sent", "Relief requested", .irs),
                .init("denied", "Denied, considering an appeal", .me),
                .init("done", "Closed", .nobody),
            ]
        case .innocentSpouse:
            [
                .init("facts", "Gathering facts from the client", .client),
                .init("drafting", "Preparing the request", .me),
                .init("filed", "Request filed", .irs),
                .init("preliminary", "Preliminary determination", .me),
                .init("appeals", "In Appeals", .irs),
                .init("final", "Final determination", .me),
                .init("done", "Closed", .nobody),
            ]
        case .employmentTax:
            [
                .init("contact", "IRS contact received", .me),
                .init("gathering", "Gathering payroll records", .client),
                .init("interview", "Interview", .me),
                .init("review", "IRS is reviewing", .irs),
                .init("proposed", "Proposed assessment received", .me),
                .init("protest", "Protest sent", .irs),
                .init("assessed", "Assessed", .me),
                .init("done", "Closed", .nobody),
            ]
        case .informationReporting:
            [
                .init("notice", "Notice received", .me),
                .init("gathering", "Gathering records", .client),
                .init("drafting", "Drafting the response", .me),
                .init("sent", "Response sent", .irs),
                .init("decision", "IRS decision received", .me),
                .init("done", "Closed", .nobody),
            ]
        case .taxCourt:
            [
                .init("petition", "Preparing the petition", .me),
                .init("filed", "Petition filed", .irs),
                .init("answer", "Answer received", .me),
                .init("appeals", "Settlement talks with Appeals or Counsel", .irs),
                .init("preparation", "Discovery and stipulations", .me),
                .init("calendar", "On a trial calendar", .me),
                .init("submitted", "Tried or submitted", .court),
                .init("decision", "Decision entered", .me),
                .init("done", "Closed", .nobody),
            ]
        case .other:
            [
                .init("opened", "Opened", .me),
                .init("client", "Waiting on the client", .client),
                .init("working", "Working on it", .me),
                .init("irs", "Waiting on the IRS", .irs),
                .init("done", "Done", .nobody),
            ]
        }
    }
}
