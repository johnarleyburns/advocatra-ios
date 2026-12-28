<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Circular 230 and Advocatra

Asked for by the owner on 2026-12-28: go through Treasury Department Circular No. 230, and let the app carry as much of it as it can.

**Read:** the circular as the IRS publishes it (Rev. 6-2014, <https://www.irs.gov/pub/irs-pdf/pcir230.pdf>), subparts A to C, and the list of
changes in the eCFR (31 CFR part 10): 10.25, 10.27, 10.34 and 10.50 in 2017 and 2019, 10.25 and 10.68 in 2020, nothing since. The larger
amendments proposed on December 26, 2024 (REG-116610-20, 89 FR 104915) are not in the eCFR. If they become final, this file and
`Circular230.swift` have to be gone through again: they would change contingent fees and add technological competence, among others.
Also read: 26 CFR 1.6695-2 (due diligence for Form 8867) and 26 U.S.C. 7525 (privilege).

**This is not legal advice, and an empty list in the app does not mean that every rule is kept.** The owner, as a practitioner, should check
the summaries here.

- **Sees**: the app finds it in the records by itself and lists it under Circular 230.
- **Asks**: only the practitioner can judge. The app gives the steps, keeps the dates and does not let go before it is settled.
- **Yearly**: leaves no trace in the records, so it is in the yearly check.

## Subpart A: who may practice

| Section | In short | In the app |
| --- | --- | --- |
| 10.6 | Enrolled agents renew every three years, with continuing education | **Sees.** Continuing Education; what is due or missed also shows here |
| 10.8(a) | Whoever prepares returns for pay has a current PTIN | **Sees** when none is entered, and the yearly renewal |

## Subpart B: duties

| Section | In short | In the app |
| --- | --- | --- |
| 10.20(a) | Submit promptly what the IRS lawfully asks for, unless privileged; say who else may have it | **Asks:** concern "The IRS asks for records", with the client binder one tap away. Private entries stay out |
| 10.21 | Tell the client promptly of an error, omission or noncompliance, and of the consequences | **Asks:** concern "Error or omission". Cannot be settled before both are done |
| 10.22 | Due diligence in papers and in what is said to the IRS and to clients | **Asks:** concerns, with questions and answers. Relying on others: yearly |
| 10.23 | No unreasonable delay | **Sees** overdue tasks, and a matter that waits on you with nothing recorded for 30 days. The 30 days are ours |
| 10.24 | No help from or to suspended or disbarred persons | **Yearly** |
| 10.25 | Limits for former government employees | **Yearly** |
| 10.26 | No notary work in one's own matters | **Yearly** |
| 10.27 | No unconscionable fee; contingent fees only in some cases | **Sees** the words percent, % or contingent in a fee agreement. The app has no contingent fee |
| 10.28 | Return the client's records promptly, also in a dispute about fees | **Asks:** concern "Client wants records back" |
| 10.29 | No conflict of interest without informed consent, in writing within 30 days, kept 36 months | **Sees** a missing check, and acting for both spouses. The check lists other clients with the same number, name, spouse, address, phone, email, or a mention in the notes. **Asks:** concern "Conflict of interest". Consent starts a task due in 30 days. Deleting the client warns about the 36 months |
| 10.30(a) | True advertising; an enrolled agent is not "certified" | **Sees** the word in the firm name, the letter and the services. The rest: yearly |
| 10.30(b) | Fees not above the published ones for 30 days | **Sees.** Services and Fees holds price rises back |
| 10.30(c) | Keep copies of mailings for 36 months, with whom they went to | **Yearly** |
| 10.31 | Do not negotiate a client's refund check, or take it into one's own account | **Yearly** |
| 10.33 | Best practices: clear terms, facts first, tell the client what the conclusions mean | **Sees** a missing engagement letter. Not a duty that is sanctioned (10.52(a)(1)) |
| 10.34(a), (b) | No position without a reasonable basis, nothing frivolous, nothing for delay | Cannot be judged by an app. Raise a concern |
| 10.34(c) | Tell the client of penalties that are likely, and how disclosure may avoid them | **Sees** a return at review, signature or ready to file without a note about it |
| 10.34(d) | One may rely on the client, but has to ask when something looks incorrect, inconsistent or incomplete | **Asks:** concern "Something to clear up", with usual questions by topic. **Sees** a return about to be filed with one still open |
| 10.35 | Competence | **Yearly** |
| 10.36 | Whoever leads a firm sees to it that there are procedures and that they are followed | **Yearly.** The list itself is such a procedure |
| 10.37 | Written advice rests on reasonable facts, never on the chance that there is no audit | **Yearly** |

## Subpart C: what is sanctioned

| Section | In short | In the app |
| --- | --- | --- |
| 10.51(a)(4) | False or misleading information to the IRS | Concerns; the binder says that it is a selection and names what could not be opened |
| 10.51(a)(6) | One's own returns not filed | **Yearly** |
| 10.51(a)(15) | Disclosing return information without authority (also 26 U.S.C. 7216) | **Yearly.** Nothing leaves the app by itself; the assistant shows its text first |
| 10.51(a)(17) | Preparing returns without a valid PTIN | See 10.8(a) |

10.51 has more, such as convictions, bribes and threats, which an app has no part in. Subparts D and E are about proceedings.

## Beside the circular: Form 8867

26 CFR 1.6695-2(b): for the earned income credit, the child tax credit and other dependents, the American opportunity credit, and head of
household, a paid preparer completes Form 8867, works out the credit on paper, asks when something looks wrong, **writes down the
questions and answers at the time**, and keeps it all for three years. A concern about one of these asks for Form 8867.

## Letters

Each concern has a first draft of its letter (`ConcernLetter.swift`): questions to the client, notice of an error (10.21), request for records
(10.20), return of records with a receipt (10.28), and consent to a conflict (10.29(b)). What only the owner can say is a gap to fill, and
nothing is signed while one is left. The concern's own words are never put into a letter. **No lawyer has reviewed them.** A step is marked by
the owner, because a letter on file does not show that the client got it.

## Written policies

The owner asked for policies on file, the security plan (WISP) above all, to show to an examiner. Sources are in `PolicyTexts.swift`.

| Policy | Required? |
| --- | --- |
| Written Information Security Plan | **Yes**, for every firm: 16 CFR 314.3(a). Outline of IRS Publication 5708 (Rev. 8-2024). Form W-12, line 11, asks about it |
| Data breach response | In writing only from 5,000 people on (314.4(h), 314.6). The IRS template has it for all |
| Record retention and disposal | Disposal and a periodic review are required: 314.4(c)(6) |
| Privacy notice for clients | **Yes** for enrolled agents: 12 CFR 1016.4. Not for CPAs under 15 U.S.C. 6803(d), nor attorneys |
| Conflicts, due diligence, practice before the IRS | Good practice for a firm of one. 10.36 asks firms for adequate procedures; 26 CFR 1.6695-2(d) counts them in the preparer's favor |

- Texts are ours, not copied, and **no lawyer has reviewed them**. The owner may change every word or add his own PDF.
- Nothing is adopted with an open question. A safeguard that is not marked as in place is listed as "Not in place yet" in the PDF.
- **Sees** what is missing, what is not in place, and what was not looked at for a year. Once there is a privacy notice, each client without it.
- Not there: acknowledgements by staff, a list of devices as records of their own, breach laws of states other than Texas.

## Not done yet

- An assistant's view of a position. It would be advice on the law, from a machine, about a duty of the owner.
- A search for conflicts in papers. Names are compared in the client list, spouses and notes, not inside PDFs.
