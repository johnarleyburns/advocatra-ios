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
- Invoices, time and payments can wait. Their types and tests stay in `AdvocatraCore`.

"Prepares forms" is read as: practice and representation forms, one official IRS PDF at a time, with
nothing calculated. A Form 1040 with computed tax is not in this plan.

## 1. Ready for January 5

- [x] 1.1 Remove the cloud code. A CI guard keeps networking code out.
- [ ] 1.2 Clients, matters with a roadmap, and deadlines. The app locks when it leaves the screen.
- [ ] 1.3 Scan or import documents, each encrypted in the vault. One encrypted backup file with
  everything in it, and restore on a new phone.
- [ ] 1.4 Engagement letter from the owner's template, signed on the phone.
- [ ] 1.5 Forms 2848 and 8821 on the official IRS PDFs, signed on the phone or printed for ink.
- [ ] 1.6 Rehearsal by the owner on his phone with an invented client: onboard, back up, delete the
  app, restore, compare. **No real client data before this has passed.**

Feature stop on January 2. January 3 and 4 are for the rehearsal and fixes only.

## 2. Next

- [ ] 2.1 Reminders for deadlines, with no client name on the lock screen.
- [ ] 2.2 Correspondence and call log for each matter, with an exportable activity report.
- [ ] 2.3 More forms, in the order the practice needs them. Candidates: 4868, 9465, 433-F, 12153, 911,
  843, 656 with 433-A (OIC).
- [ ] 2.4 Engagements, time, invoices and payments.
- [ ] 2.5 Automatic backups into a chosen folder, as in Saldima.
- [ ] 2.6 App Store release.

## Owner's items

- Put the wording of the real engagement letter into Settings. The built-in text is a starting point
  and has not been reviewed by a lawyer.
- The earlier design asked for an independent security review before real client data. That has not
  happened. Decide whether to go ahead on January 5 without it.
- Tax professionals need a written information security plan (IRS Publications 4557 and 5708). This
  phone and its backups belong in it.

## Open questions

- Which rule sets the 30-day fee guarantee? "IRS Publication 23" could not be verified. It matters when
  2.4 starts.
