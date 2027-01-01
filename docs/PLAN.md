<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Plan: a tax practice on the iPhone

Decided by the owner on 2026-12-25:

- **iPhone only.** No sign-in, no cloud sync, no server of ours. The web, Android and MCP repos are no
  longer followed, and the data format belongs to this repo from now on.
- The owner's own tax practice is the first customer. **A real client is onboarded on January 5, 2027.**
- Two kinds of client: **tax return preparation** and **IRS representation**.
- **Advocatra never files or sends anything.** Returns are prepared and e-filed in other software. This
  app tracks each client and where each matter stands on the taxpayer roadmap, and prepares forms that
  the owner then e-files elsewhere, uploads or mails himself.
- Needed on January 5: a signed engagement letter, scanned documents, and Form 2848 or 8821.
- Some clients are **pro bono**, others pay **by the hour** or a **fixed fee** for a set of services from a
  catalog. He prefers cash, Zelle and the like to cards.

Decided by the owner on 2026-12-26, after trying it on his phone:

- The roadmap shows from the first client on, a matter can start at the stop where it already stands, and
  each client has a **source** from a list he manages.
- A **? button** on the main screens says what to do next there.
- **Backups by themselves, of everything, kept for 7 years**, with a reminder.
- **An assistant for matters**, as in Saldima: his own key, off until he connects one.
- The app stays on the **iPad** and should use its space.

Decided by the owner on 2026-12-27:

- **No vault of our own.** Files are ordinary files that iOS encrypts, as in Saldima, with no passphrase or
  recovery code. Face ID or the passcode opens the app, and that can be turned off.
- A backup is a ZIP file, locked in the `age` format with a recovery code unless its folder is in iCloud Drive, which is encrypted
  already (2026-12-29). There the lock is a choice. pCloud and others count as outside, because iOS does not name the service. The code is in iCloud Keychain and on paper.
  This replaces the password of one's own of 2026-12-26 to 28. No vault on the device: iOS encrypts the files.
- Nothing from before has to open, because the app is not released.
- **The roadmap has the detail of the IRS publication** (5341): every stop, fork and letter. Audit:
  [`ROADMAP.md`](ROADMAP.md).

"Prepares forms" is read as: practice and representation forms, one official IRS PDF at a time, with
nothing calculated. A Form 1040 with computed tax is not in this plan.

## 1. Ready for January 5

- [x] 1.1 Remove the cloud code. A CI guard keeps networking code out.
- [x] 1.2 Clients, matters with a roadmap, and deadlines. The app locks when it leaves the screen.
- [x] 1.3 Scan or import documents, kept as PDFs. One backup file with
  everything in it, and restore on a new phone.
- [x] 1.4 Engagement letter from the owner's template, signed on the phone.
- [x] 1.5 Forms 2848 and 8821 on the official IRS PDFs, signed on the phone or printed for ink.
- [x] 1.6 Service catalog, fee agreements (fixed, hourly, pro bono), time, invoices, payments, and a
  payments file for Saldima. See "Billing and Saldima" below.
- [x] 1.7 The taxpayer roadmap as a map: all clients at once, and each client's whole way.
- [ ] 1.8 Rehearsal by the owner on his phone with an invented client: onboard, back up, delete the
  app, restore, compare. **No real client data before this has passed.**

Feature stop on January 2. January 3 and 4 are for the rehearsal and fixes only.

## 2. Next

- [x] 2.1 Reminders for deadlines at 9 in the morning: 7 days before, the day before and on the day. They
  give a number, never a client or a task. Off until the owner turns them on in Settings.
- [x] 2.2 Log of calls, letters and meetings for each matter, and an activity report as a PDF. The report
  leaves out the matter's notes and the tax number.
- [ ] 2.3 All forms for the practice and for advocacy, federal, state and Tax Court, with a guide that says which
  forms each client needs. Plan: [`FORMS.md`](FORMS.md), [`FORM-GUIDE.md`](FORM-GUIDE.md),
  [`STATE-FORMS.md`](STATE-FORMS.md).
- [ ] 2.4 Billing, next steps: client retainers, the bank's own Zelle QR picture on invoices, a
  statement of account.
- [x] 2.5 First steps: roadmap from the first client on, starting stop, tax years, client sources, ? help.
- [x] 2.6 Backups by themselves into a chosen folder, kept for 7 years, with a reminder.
- [ ] 2.6b Open an old backup to read it beside the current records, without restoring it.
- [x] 2.7 iPad: clients beside their matters, and entries beside the form.
- [x] 2.7b iPad: roomy sheets, invoice and form pages in full, and the sideways layout captured too.
- [x] 2.7c iPad mini: upright, each page has the whole screen. Store and website pictures of 2026-12-28.
- [x] 2.8 Assistant for matters with the owner's own key.
- [x] 2.8b Roadmap in the detail of Publication 5341, with ways on and search by letter number.
- [x] 2.8c Study clients: invented, to practice on, and never mixed with the practice.
- [x] 2.8d Continuing education of an enrolled agent: hours by year and cycle, what is due, and reminders.
- [x] 2.8e Keep the certificate of a course as a PDF beside it.
- [x] 2.8f My Info: the practitioner's own numbers in the top bar of every page and form, ready to copy.
- [x] 2.8g Client binder: calls, emails, notes, questions and papers of a client, and one PDF of them for the IRS or the owner.
- [x] 2.8l Engagement letter for all 50 states, DC and the territories: see [`ENGAGEMENT-LETTER.md`](ENGAGEMENT-LETTER.md).
- [x] 2.8k Letters for concerns, and a conflict check against all clients: see `docs/CIRCULAR-230.md`
- [x] 2.8j Forms, publications, law and cases open from where they are named (owner, 2026-12-28): `AdvocatraCore/Lookup`. The tables
  (IRS products, manual sections, letters, cases) are of 2026-12-28 and have to be read again each year
- [x] 2.8i Written policies of the firm, the security plan (WISP) first (owner, 2026-12-28): see `docs/CIRCULAR-230.md`
- [x] 2.8h Concerns and Circular 230: see `docs/CIRCULAR-230.md`.
- [x] 2.9 Demo practice, App Store screenshots and text, and the website. See `marketing/README.md`.
- [x] 2.9b Free with every feature, a tip jar that unlocks nothing, and who makes the app (owner, 2026-12-29).
- [x] 2.9c Email a letter or form to the client to sign, and file the signed copy when it comes back (owner, 2026-12-29).
- [x] 2.9d Client authorization as a step before the work: a Tax Pro Account request, or a signed form. A reminder to get a CAF number that can be
  dismissed (owner, 2026-12-30). No server: signed forms come back through services that exist.
- [x] 2.9e Proton Mail, added and removed again on 2026-12-30: nothing goes to a company outside the United States (owner).
- [x] 2.9f Backups in iCloud Drive as folders for each client, readable without the app, every document once (owner, 2026-12-30). Before, each day was a
  whole copy, up to about 100 of them.
- [x] 2.9g Texting: ask for documents, send a form or letter to sign, and for each form who signs, how, and where it goes. A record of an identity check.
  Advanced Data Protection for the folders in iCloud (owner, 2026-12-30, after advice from Fable).
- [x] 2.9k Independent audit of security and tax texts. Sharing client folders with the firm through a shared iCloud folder (owner, 2027-01-01).
- [ ] 2.10 App Store release: publish the listing and submit, with the tip attached to the version.

## Owner's items

- Put the wording of the real engagement letter into Settings. The built-in text is a starting point
  and has not been reviewed by a lawyer.
- The earlier design asked for an independent security review before real client data. That has not
  happened. Decide whether to go ahead on January 5 without it.
- Tax professionals need a written information security plan (IRS Publications 4557 and 5708). This
  phone and its backups belong in it.

## Billing and Saldima

- **Advocatra owns clients, hours and invoices. Saldima owns the books.** The practice is on the cash
  basis (owner, 2026-12-25), so an invoice is not income and only money received crosses over.
- Zelle, checks and transfers already reach Saldima through the bank refresh. Exporting them too would
  count income twice, so the file holds cash only unless he chooses otherwise.
- The file is a CSV with `Date, Description, Amount, Category, Reference`. Saldima's importer reads it
  today (tested against its code on 2026-12-25). `Reference` is a lasting id for each payment.
- It names the client and the invoice number, never the work.
- Time is added from the matter itself, by hand or with a timer (owner, 2026-12-31). One timer at a time; it is not rounded.

Standards looked at, and why not now: GnuCash's own invoice CSV (22 columns) needs customers and accounts
to exist already and is an accrual import. LEDES 1998B is what corporate clients ask law firms for. UBL,
used by the US exchange network DBNAlliance, is for companies that receive invoices by machine.

Next, in Saldima: skip a payment whose `ADV-` reference is in the book already, so that a file can be
imported twice without harm, and match a Zelle deposit to its open invoice. That is the point at which it
becomes a sync, and it still needs no server.

## Open questions

- Does the owner want clients to sign a consent under 26 CFR 301.7216-3 before their matter goes to an
  assistant? The app takes identifiers out and shows the rule. It does not decide whether it applies.
- None else. The 30-day fee rule is Circular 230, 31 CFR 10.30(b)(2): no more than the published rate for at
  least 30 calendar days after the *last* date of publication. The old "IRS Publication 23" was wrong.
