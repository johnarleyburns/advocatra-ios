<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Form guide: which forms a client needs, by roadmap stop

Asked for by the owner on 2026-12-26: forms tied to the taxpayer roadmap, "like an expert system".
**These rules are a draft for his professional review.** They have been in the app since 2026-12-26
(`AdvocatraCore/FormGuideRules.swift`), so that he can judge them in use. Not in the app yet: the four rules that
wait for a source, states other than Texas, and associates.

Changed while building: Form 9465 is suggested for persons only, because the form itself is for people (a business
no longer operating can be named on it). For a business that needs time, start 433-B or 433-D by hand.

## How it works

1. Each matter stands at a stop on its roadmap. The stop brings up its forms.
2. Where a form depends on a fact, the guide asks one yes-or-no question. The answer is saved with the matter
   and asked again only if he changes it. Until then the form is not listed, only the question.
3. Every suggestion says **why**, and links to its source, normally the form's own text.
4. Each form on a matter has a state: **needed, started, signed, sent, not needed**. The owner marks the last
   three himself, because the app sends nothing.
5. On the map of all clients, each client shows how many forms are still to finish.

The guide is a fixed list of rules, the same every time. It does no arithmetic and works out no deadline: a
limit is asked as a question ("Is it $25,000 or less for each year?"), and he enters dates from the letter.
It suggests; he decides. Any form can be added by hand at any stop.

## At any stop

| Question | Yes |
| --- | --- |
| Do you deal with the IRS for this client? | 2848. 8821 if only information is needed |
| Do you deal with the Texas Comptroller for this client? | Texas 01-137 |
| Is it another state? Not in the app yet | The state's form: `STATE-FORMS.md` |
| Has the client moved? | 8822. For a business, or a new responsible party: 8822-B |
| Is the client in hardship, or is the IRS not answering? | 911 |
| Do you act as executor, trustee or guardian, or does someone else? | 56 |
| Has someone else used the client's tax number? | 14039. For a business: 14039-B |

## Return preparation

| Stop | Question | Yes |
| --- | --- | --- |
| Gathering documents | Are earlier returns or wage records missing? | 4506-T |
| | Has an employer or payer not sent a W-2 or 1099-R, or sent a wrong one? | 4852 |
| | Does someone on the return need a tax number and cannot get an SSN? | W-7 |
| | Does a business lack an EIN? | SS-4 |
| | Does the parent without custody claim the child? | 8332 |
| Preparing the return | Does it claim EIC, child or other dependent credits, AOTC or head of household? | 8867 |
| | Will it miss the due date? | 4868. For a business: 7004 |
| | Is there a position to disclose? | 8275 |
| | Is a refund due to someone who has died? | 1310 |
| | Could a joint refund go to the spouse's own old debt? | 8379 |
| Signature | Is it e-filed? | 8879 |
| | Is it on paper although you must normally e-file? | 8948 |
| Ready to file, filed | Will the client be unable to pay in full? | 9465 |
| | Would paying on time be an undue hardship? | 1127 |
| Processing | Has the refund not arrived? | 3911 |

## Examination

| Stop | Question | Yes |
| --- | --- | --- |
| Gathering records | Are IRS transcripts needed? | 4506-T |
| Proposed changes, response | Does the client disagree, and is it $25,000 or less for each period? | 12203 |
| | Does the client disagree, and is it more, or a partnership, S corporation or exempt organization? | Formal protest letter |
| Notice of deficiency | Will the client petition? | Tax Court 2, 4 and 5 |
| Tax assessed | Does he dispute the result with new records? | 12661 |
| | Is the debt the other spouse's doing on a joint return? | 8857 |
| | Will he need time to pay? | 9465 |

## Collection

| Stop | Question | Yes |
| --- | --- | --- |
| Balance due notice | Can he pay over time? | 9465 |
| | Are there penalties or interest to remove? | 843, or a letter |
| Financial information | Does the automated collection office ask? | 433-F |
| | Does a revenue officer ask? | 433-A. For a business: 433-B |
| Intent to levy | Does the letter offer a hearing? | 12153 |
| | Is he appealing the action itself? | 9423 |
| Federal tax lien | Does the letter offer a hearing? | 12153 |
| | Should the public notice be withdrawn? | 12277 |
| | Is he selling property under the lien? | 14135 |
| | Must another lender come first? | 14134 |
| Preparing a proposal | Payment plan? | 9465, or 433-D when the IRS sends it |
| | Paid from wages? | 2159 |
| | Low income, an individual? | 13844 |
| | Offer, because he cannot pay in full? | 656 with 433-A (OIC), and 433-B (OIC) for a business |
| | Offer, because the tax itself is wrong? | 656-L |
| Proposal submitted | Is it an offer paid in 6 to 24 months? | 656-PPV with each payment |
| | Was an offer rejected? | 13711 |
| | Was a payment plan rejected, changed or ended? | 9423 |

## Appeals, hearings and penalties

| Line and stop | Question | Yes |
| --- | --- | --- |
| Appeals: preparing the protest | $25,000 or less for each period? | 12203. Otherwise a formal protest letter |
| Appeals: decision | Is there a notice that allows a petition? | Tax Court 2, 4 and 5 |
| Due process: preparing the request | Always | 12153 |
| Due process: preparing for the hearing | Is he asking for a payment plan or an offer? | 433-F or 433-A, or the offer forms |
| Due process: hearing requested | Is it settled, so he withdraws? | 12256 |
| Due process: determination | Will he petition? | Tax Court 2, 4 and 5 |
| Penalties: drafting | Always | 843, or a penalty abatement letter |
| Penalties: denied | Does the letter offer an appeal? | What the letter names |

## Innocent spouse, employment tax, information returns

| Line and stop | Question | Yes |
| --- | --- | --- |
| Innocent spouse: preparing | Always, when you act for the spouse who asks | 8857 |
| | Is there more to tell after the IRS letter? | 12507 |
| | Do you act for the other spouse? | 12508 |
| Innocent spouse: final | Will he petition? | Tax Court 2, 4 and 5 |
| Employment tax: gathering | Will the business need time to pay? | 433-B |
| Employment tax: proposed, protest | Is it a trust fund penalty (Letter 1153)? | Protest letter, with a copy of that letter |
| Employment tax: assessed | Is the penalty paid, and wrong? | 843 |
| Information returns: drafting | Is it a penalty? | A letter first, 843 if it was paid |

## Tax Court

Shown when an associate admitted to the Tax Court is on the matter. Otherwise the guide says that one is needed.

| Stop | Form |
| --- | --- |
| Preparing the petition | 2 petition, 4 taxpayer number statement, 5 place of trial |
| Petition filed, or later when an associate joins | 7 entry of appearance |
| Change of counsel | 8 substitution of counsel |

## Sources

The purpose of each IRS form was read in the PDF on irs.gov on 2026-12-26. The appeal routes, the $25,000 limit
and the trust fund protest are from irs.gov/appeals/preparing-a-request-for-appeals. The lines and stops
follow the Taxpayer Advocate Service's roadmap. Four rules rest on practice, not on a source yet, and need one
before they are coded: 433-F or 433-A by who asks; 12661 after assessment; 843 once a trust fund or
information return penalty is paid; an entry of appearance (7) when an associate joins later.

## Review by the owner

Strike what is wrong, add what is missing. Each approved rule becomes a test before it is coded.
