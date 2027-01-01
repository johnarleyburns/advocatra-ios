# CLAUDE.md: Advocatra for iPhone (`johnarleyburns/advocatra-ios`)

<!-- SPDX-License-Identifier: AGPL-3.0-only -->

Client and case files for a solo tax practice, on the iPhone and iPad only: return preparation and IRS
representation.

## Source of truth

1. `docs/PLAN.md`: the owner's decisions and the order of work. Do the first unticked item.
2. This file.
3. `docs/architecture/TECHNICAL-DESIGN.md`: modules, storage, format rules.

If these disagree, stop and write it under "Open questions" in the plan. The web, Android and MCP repos
are not followed any more (owner, 2026-12-25). Do not change them from here.

## Product rules

- **Never file, transmit or e-file.** Forms are prepared; a person files them elsewhere.
- **Only `AssistantTransport.swift` may use the network** (owner, 2026-12-26). It reaches the assistant whose
  key the owner put in, only when he taps Send, and refuses every other address. `MatterBrief` decides what
  goes out, and the screen shows it word for word first. Notes and the log are left out unless he adds them.
- No other networking code, no sign-in, analytics, ads or third-party packages. `check-offline.sh` enforces it.
- **Free, with every feature** (owner, 2026-12-29). `TipJar.swift` alone uses StoreKit, and a tip unlocks nothing. `Maker.swift` is the owner's
  calling card as an enrolled agent: its words keep to 31 CFR 10.30(a)(1).
- Emails (owner, 2026-12-29): `EmailToSignView.swift` alone opens Mail, with a paper to sign. He reads the email and taps Send there. A form
  with a tax number goes only locked, and never comes back in a normal email. There is no server of ours, and there will be none (owner, 2026-12-30). A paper that waits for a signature does not count as signed.
- Texts (owner, 2026-12-30): `TextToClient.swift` alone opens Messages. `FormHandling` says for every form who signs, how, and where it goes, from the blank
  itself. A new form needs an entry there.
- **US companies only** (owner, 2026-12-30): the app never offers, links to or connects with a service that would take client files to a company outside the
  United States. Proton Mail and OpenCode were removed for that reason. The assistants are Claude, OpenAI and Gemini.
- Links (owner, 2026-12-28): what the app cites can be tapped. `LawSources` turns a citation into its official page, and
  `SourceLinks.swift` opens it in Safari's own view over the app, only on a tap. A citation it does not know gets no link. An address
  goes in after it was opened once. Nothing about a client goes into an address, but a docket number does when the owner taps it.
- **iOS encrypts the files, not us** (owner, 2026-12-27). Every file is written with complete protection, which is also the default in the entitlements (owner, 2027-01-01), and there is
  no encryption layer of our own. A backup is locked in the public `age`
  format with a recovery code that the app makes. It is required everywhere but in iCloud Drive, which encrypts what it
  holds (owner, 2026-12-29). `Backup.run` looks that up each time, and writes nothing if a needed code is missing. The WISP relies on it. Nobody has to remember it: iCloud Keychain
  (`BackupKeys`) and a printed copy keep it. Never delete or replace a stored code.
- **No lock-in** (owner, 2026-12-30): in iCloud Drive a backup is `ClientFolders`, a folder for each client with ordinary PDFs under their titles, each stored once.
  Names and titles are on disk only there. It never touches a file that it did not write. What is private goes only into the folder Private.
- **Sharing with the firm** (owner, 2027-01-01): he shares an iCloud folder with the tax professionals of his firm. There the backup is locked, and if he says that the folder
  is for his firm, `Advocatra for My Firm` holds readable client folders: nothing private, no study clients, no fees, no records file, no signature. People outside get a binder.
- Whatever goes in can come out: a feature that keeps a new kind of file adds it to the backup in the
  same PR, with a round-trip test.
- Never state a legal deadline or IRS rule in the app without a source in the code beside it. The owner
  enters deadlines; the app does not work them out. The one exception is his own enrollment as an agent (owner, 2026-12-27):
  `ContinuingEducation.swift` works out hours and dates from 31 CFR 10.6 and IRS Publication 5186.
- Duties of Circular 230 (owner, 2026-12-28): `Circular230.swift` says what the records show, `docs/CIRCULAR-230.md` goes through
  every section. Each check names its section. It may work out the 30 days of 10.29(b)(3) and the 36 months of 10.29(c), and no
  other legal date. It never says that somebody complies.
- Firm policies (owner, 2026-12-28): `PolicyTexts.swift` holds the starter texts with their sources. A policy never claims a safeguard the
  owner has not marked as in place; adopted versions are PDFs that stay as they were.
- What is private never reaches an outsider: binder for others, activity report, assistant. Ask for `isKeptPrivate`.
- The roadmap follows IRS Publication 5341 stop by stop (owner, 2026-12-27): `docs/ROADMAP.md`. Stop ids are stored in
  records, so add stops but never remove or rename an id.
- A study client is invented, for practice. It never reaches the practice roadmap, the deadline list, reminders or
  billing: ask for `clients(matching:)`, not `taxpayers`, for anything about the whole practice.
- Official IRS PDFs are used unchanged, and only the entries are drawn on them.
- Forms take entries only. The app never adds up or works out an amount (owner, 2026-12-26).

- Signatures (owner, 2026-12-31): the practitioner's own is kept in `PracticeProfile.signature` and goes on a paper only when he taps to sign
  that one. A client's is never kept. `BeforeSending` sees to it that a letter does not go to the client before he has signed.

## Stack

- Swift 6 mode, complete strict concurrency, no warnings. Xcode 27, iOS 27.0 or later.
- SwiftUI with system components. `@Observable` only.
- iPad (owner, 2026-12-26): clients beside what is open, `ListColumns` for long lists, entries beside the form.
  A sheet with more than a few fields, or a paper in it, gets `.presentationSizing(.page)`.
- Design (owner, 2026-12-29): Apple's guidelines. System text styles only, nothing under 11 points. Liquid Glass comes from the
  system's bars and controls, never from us in content. Our own colors are in `Palette`, where tests measure their contrast.
- Everybody can use it (owner, 2026-12-29): `docs/ACCESSIBILITY.md`. No meaning by color alone, `ProblemText` for errors, a name for
  every control, and every page works at the largest text. `scripts/audit-accessibility.sh` runs Apple's audit on every screen.
- XcodeGen: edit `project.yml`, never the Xcode project.
- The demo practice is Debug-only and invented; screenshots, store text and site: `marketing/README.md`.
- Bundle id `guru.parso.advocatra`, team `3264Y8YUGV`.

`AdvocatraCore` builds on Linux and never imports SwiftUI, UIKit, Security, CryptoKit or PDFKit. A
decision that matters belongs there, where it is tested.

## Commands

| Command | Purpose |
| --- | --- |
| `swift test -Xswiftc -warnings-as-errors` | All tests (Linux runs `AdvocatraCore` only) |
| `bash scripts/check-swift6.sh` (and `-observable`, `-spdx`, `-seams`, `-offline`, `-licenses`) | Guards |
| `bash scripts/check-workflows.sh` | actionlint |

Do not run a simulator unless the owner asks.

## Test-first, always

- Write the failing test, see it fail for the right reason, then the smallest change.
- No sleeping or wall clock in tests; pass `now`. `AdvocatraCore` never calls `Date()` or `UUID()`.
- What cannot be tested automatically gets a short "On your phone, check:" list in the PR.

## Data and privacy

- Money is `Int` cents, never `Double`, `Float` or `Decimal`.
- A published fee may not rise for 30 days after it was last published (31 CFR 10.30(b)(2), `PublishedFees`).
- Work is billed once. An invoice is voided, never edited or deleted, and its number is not used again.
- Names, SSNs, EINs and file titles never appear in a log, an error message or a file name on disk.
- From the format of 2026-12-27 on, older records and backups must open for ever. Never change a fixture to make a test pass.
  `LastingFormatTests` holds a whole file with every field: a PR that adds a field adds a new sample beside it.
- Never commit real client data, keys, tokens or certificates. Fixtures are invented.

## Git and delivery

- One task, one branch, one PR, squash merge. Never push to `main`. No tags.
- **Merging the owner's PR uploads a TestFlight build** (`testflight.yml`).
- PR body: the test that failed first, checks run, anything not covered.

## Hard limits for agents

1. Never touch secrets, environments, signing, App Store Connect or rulesets unless the owner asks.
2. Never add a dependency without asking. Never copy GPL code.
3. Never guess a missing decision. Stop and ask.
4. SPDX header on every authored file. Licence is AGPL-3.0-only; outside PRs need the CLA.
