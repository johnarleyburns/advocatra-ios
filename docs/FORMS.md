<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Plan: every form a tax practice and its advocacy work need

Proposed 2026-12-26, for plan item 2.3. The revisions, page counts and fields below were read from the
PDFs on irs.gov that day.

**Goal:** 48 forms built in (2 are done, 46 are new), and a way to fill any other fillable PDF. Together
the 46 blanks add about 10 MB to the app.

**Unchanged:** the app never files, sends or goes online. It uses the official PDFs, prepares them, and the
owner uploads, faxes or mails them.

## 1. The engine comes first

Forms 2848 and 8821 were placed by hand, box by box. That does not scale: Form 433-A alone has 515 fields.
It is not needed either. All 46 PDFs carry the position of every field, and a spoken label for them, either
on the field or in the form's embedded template. So:

- [ ] F1 **Read any fillable PDF.** Fields, positions, limits and check boxes from the blank itself. A build
  script writes the labels into a small file for each form, and a person corrects them.
- [ ] F2 **One screen for all forms.** Questions grouped by the form's own parts, with the page beside them.
  Known facts are filled in: client, practice, matter, years. Everything can be changed.
- [ ] F3 **Drafts.** Saved encrypted in the vault and in the backup, with a round-trip test. A finished form is
  flattened and filed with the client's documents.
- [ ] F4 **Client facts that forms ask for** and the app lacks: spouse, date of birth, separate first and last
  names, address in parts. All optional, so old vaults open.
- [ ] F5 **Any other PDF.** Import a fillable PDF, such as a state form, and fill it on the same screen.
- [ ] F6 **Revision watch.** A weekly CI job compares the blanks with irs.gov and fails when one has changed. The
  app shows each form's revision date. A draft on an old revision says so.

Forms 2848 and 8821 keep their own screens.

## 2. The forms

Each set is one or more PRs. "Fields" is the number of boxes to fill or tick, a guide to the work.

### Set 1: collection and advocacy

| Form | What for | Revision | Pages | Fields |
| --- | --- | --- | --- | --- |
| 433-F | Collection Information Statement, short | Jul 2024 | 4 | 214 |
| 9465 | Payment plan request | Dec 2026 | 1 | 32 |
| 433-D | Installment agreement, with direct debit | Jul 2024 | 4 | 168 |
| 12153 | Collection due process or equivalent hearing | Jul 2022 | 4 | 79 |
| 9423 | Collection appeal | Feb 2020 | 2 | 22 |
| 911 | Taxpayer Advocate Service assistance | Jun 2026 | 4 | 57 |
| 843 | Refund claim and abatement of penalties or interest | Dec 2024 | 2 | 85 |

### Set 2: tax season

Wanted before March 15, 2027, when partnership and S corporation returns or extensions are due.

| Form | What for | Revision | Pages | Fields |
| --- | --- | --- | --- | --- |
| 4868 | Extension, individual | 2026 | 4 | 18 |
| 7004 | Extension, business | Dec 2025 | 1 | 26 |
| 8879 | E-file signature authorization | Dec 2026 | 2 | 20 |
| 8867 | Paid preparer's due diligence checklist | Nov 2026 | 2 | 61 |
| 8332 | Release of claim to a child's exemption | Dec 2025 | 2 | 11 |
| 8822 | Change of address, individual | Feb 2021 | 2 | 25 |
| 8822-B | Change of address or responsible party, business | Dec 2019 | 2 | 22 |
| 4506-T | Transcript request | Apr 2025 | 2 | 29 |
| 56 | Notice of fiduciary relationship | Jun 2026 | 2 | 72 |
| 1310 | Refund due a deceased taxpayer | Dec 2026 | 2 | 30 |

Tax software usually makes 4868, 7004, 8879 and 8867 as part of the return. They are here for paper and for
clients whose return is not in it yet.

### Set 3: full financial statements and offers

| Form | What for | Revision | Pages | Fields |
| --- | --- | --- | --- | --- |
| 433-A | Financial statement, individuals | Jun 2026 | 8 | 515 |
| 433-B | Financial statement, businesses | Jun 2026 | 6 | 447 |
| 433-A (OIC) | The same, for an offer | Apr 2026 | 8 | 425 |
| 433-B (OIC) | The same, for an offer | Apr 2026 | 6 | 267 |
| 656 | Offer in compromise | Apr 2026 | 8 | 115 |
| 656-L | Offer, doubt as to liability | Jul 2026 | 10 | 117 |
| 656-PPV | Offer payment voucher | Apr 2020 | 1 | 8 |
| 13711 | Appeal of a rejected offer | Dec 2017 | 2 | 40 |
| 2159 | Payroll deduction agreement | Jul 2024 | 6 | 205 |
| 13844 | Reduced user fee for a payment plan | Feb 2026 | 2 | 9 |

First a **financial picture** for each client: income, expenses, accounts, property, debts. It is typed
once and fills 433-F, 433-A, 433-B and the two OIC versions.

### Set 4: appeals, spouses and liens

| Form | What for | Revision | Pages | Fields |
| --- | --- | --- | --- | --- |
| 12203 | Appeals review, small case | Aug 2022 | 2 | 31 |
| 12661 | Disputed issue verification | Oct 2015 | 1 | 15 |
| 8857 | Innocent spouse relief | Jun 2021 | 6 | 208 |
| 12507 | Innocent spouse statement | Dec 1999 | 1 | 30 |
| 12508 | Questionnaire for the other spouse | Jun 2021 | 3 | 73 |
| 8379 | Injured spouse allocation | Dec 2026 | 2 | 71 |
| 12256 | Withdrawal of a hearing request | May 2020 | 1 | 18 |
| 12277 | Withdrawal of a filed lien notice | Oct 2011 | 2 | 22 |
| 14134 | Subordination of a lien | Oct 2024 | 3 | 84 |
| 14135 | Discharge of property from a lien | Nov 2024 | 3 | 89 |

### Set 5: identity and special cases

| Form | What for | Revision | Pages | Fields |
| --- | --- | --- | --- | --- |
| 14039 | Identity theft affidavit | Feb 2026 | 2 | 72 |
| 14039-B | Business identity theft affidavit | May 2021 | 2 | 48 |
| SS-4 | Employer identification number | Dec 2026 | 2 | 91 |
| W-7 | Individual taxpayer identification number | Dec 2024 | 1 | 69 |
| 3911 | Missing refund | Oct 2022 | 2 | 49 |
| 8275 | Disclosure statement | Oct 2024 | 2 | 95 |
| 8948 | Why a return was not e-filed | Sep 2018 | 2 | 27 |
| 4852 | Substitute for a W-2 or 1099-R | Sep 2020 | 2 | 34 |
| 1127 | More time to pay, undue hardship | Dec 2024 | 4 | 19 |

### Set 6: Tax Court, only if the owner is admitted there

Petition (Form 2), taxpayer number statement (4), place of trial (5), entry of appearance (7), substitution
of counsel (8). The petition kit and entry of appearance on ustaxcourt.gov are fillable too.

### Set 7: letters, which are not forms

Drawn like the engagement letter, from templates the owner can change: formal protest, penalty abatement
request, attachment to a hearing request, consent to disclose or use return information (section 7216),
and a fax cover sheet. Every template needs his review before use.

## 3. Signatures

Ink is the default for the new forms: print, sign, scan back in. A form gets on-screen signing only when an
IRS source allows it, named in the code. The Internal Revenue Manual (10.10.1, August 2024) lists the forms
that may be signed electronically. Of ours it names 1127, 3911 and the 8879 series. For the rest, an IRS
employee may accept a signature image in some direct dealings, but that is no general rule.

The 8879 needs more care: e-signing it remotely has identity rules of its own. Here it is signed in person.

## 4. Left out, and why

- **Returns with computed tax**, such as 1040-X, 941-X, 1120-X, 1045, 1139 and 706. They belong in tax software.
- **Forms the IRS fills in and sends**, such as 4549, 870, 872 and 4180. They are not at the usual public
  address. Scan the one received.
- **Seven dynamic PDFs**: 433-H, 12509, 13683, 14457, 14653, 14654 and 14764. The file holds only "please
  wait" until Adobe Reader builds the page, so iOS cannot show them. In place of 433-H, use 433-F with 9465.
- **State forms**, until the owner names his states. F5 covers those that are fillable.

## 5. Each form is done when

- a filled sample with invented data has been looked at, page by page;
- a test shows that every filled field lands in its own box, and that text that does not fit is reported,
  never cut off;
- missing required entries are named before the form is finished;
- the source and revision date are in the code, and the draft survives backup and restore.

## 6. Order and dates

1. Until January 5: only the rehearsal and fixes. Work on F1 to F3 may go on in a branch, and is not merged
   before the client is onboarded.
2. January: the engine, then set 1.
3. By the end of February: set 2.
4. After that: sets 3, 4, 5, 7, and 6 if wanted. A client who needs a form moves its set forward.

## 7. For the owner to decide

1. **May the app add up a form's own totals**, such as "Add lines 5 and 6" on Form 9465? The plan says
   "nothing calculated". Proposed: yes to sums that the form spells out, no to tax, offer amounts or IRS
   allowances.
2. **Is he admitted to the Tax Court?** If not, set 6 goes.
3. **Which states** does he practice in?
