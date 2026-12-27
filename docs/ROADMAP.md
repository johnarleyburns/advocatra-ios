<!-- SPDX-License-Identifier: AGPL-3.0-only -->
# Taxpayer roadmap: audit against the IRS map

Asked for by the owner on 2026-12-27: the same level of detail as the IRS publication.

**Sources**, read on 2026-12-27:

- [Publication 5341, The Taxpayer Roadmap](https://www.irs.gov/pub/irs-pdf/p5341.pdf) (Rev. 3-2025): the map and its glossary
- [The online map](https://www.taxpayeradvocate.irs.gov/get-help/roadmap/), with a page for each notice

`Publication5341Tests` holds every stop and letter of the printed map, read off by hand, and the letters that the online
map adds. It fails when one has no place in the app. `RoadmapTests` checks that every way leads somewhere and that no stop
is cut off.

## What was missing before

- Stops: 83 in all kinds of matter, now 164. Collection had 8, and now has every alternative, every kind of offer, every
  kind of levy and lien relief, the sorting station, the private agencies and government suits.
- No stop had ways on. The list ran straight down, although the IRS map forks at almost every stop.
- No letter numbers.
- Nothing led from one line to the next, such as from a notice of deficiency to the Tax Court.
- "Behind" meant "higher in the list". It now means the stops the matter was really moved through.

## Left out on purpose

IRS.gov, the tax law phone line, the assistance centers, Free File, and VITA/TCE. They are where a taxpayer without a
practitioner goes for help.

## Differences from the map

- Stops of our own, for work that the map does not show: questions to the client, client review, signature, gathering
  financial information, discovery, the trial calendar, and the kinds "Penalties", "Innocent spouse", "Employment tax",
  "Information reporting" and "Other".
- "Appeals decision received" and "Another request submitted" stay because matters already saved can stand there.
- The numbers of days are the ones printed on the map or on the IRS page. The app works out no date.
- Some ways are ours where the map stops or is silent, such as from a refused lien discharge to the Collection Appeals
  Program. **For the owner's professional review**, like the form guide.

## Every stop

The third column has the letters, and the fourth what the IRS map calls the stop.

### Return preparation

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Gathering documents | Client |  | Taxpayer Receives and Gathers Tax Information | Everything is here → Preparing the return; It will not be ready in time → Filing an extension |
| Filing an extension | You |  | Can Taxpayer File Return by Deadline; Taxpayer Files Extension for More Time; Does Taxpayer Owe | The client owes → Client pays the estimated tax; Nothing is owed → Preparing the return |
| Client pays the estimated tax | Client |  | Taxpayer Estimates Tax Due and Submits Payment | Paid → Preparing the return |
| Preparing the return | You |  | Taxpayer Prepares Return; Paid Return Preparer; Commercial Tax Software; Tax Software; Tax Return Preparers; Taxpayer Seeks Answers to Tax Questions; IRS Forms and Publications | Ready for review → Client reviews the return; Something is unclear → Questions to the client; It will not be ready in time → Filing an extension |
| Questions to the client | Client |  |  | Answered → Preparing the return |
| Client reviews the return | Client |  |  | Approved → Signature or e-file authorization; Changes needed → Preparing the return |
| Signature or e-file authorization | Client |  |  | Signed → Ready to file |
| Ready to file | You |  | File Electronically or Paper | E-filed → E-filed, waiting for acceptance; On paper → Paper return mailed |
| E-filed, waiting for acceptance | IRS |  | Taxpayer e-Files Return; Return Passes Filters | Accepted → IRS is processing; Rejected → E-file rejected |
| E-file rejected | You |  | Return Rejected; Taxpayer Addresses e-File Errors and Refiles | Sent again → E-filed, waiting for acceptance; On paper instead → Paper return mailed |
| Paper return mailed | IRS |  | Taxpayer Files Return on Paper; Taxpayer Mails Return | The IRS has it → IRS is processing |
| IRS is processing | IRS |  | Processing Station; Balance Due Return; Refund Claim; ID Theft Filters; No ID Theft Filters | No problem → Return posted, tax assessed; Identity must be verified → Identity must be verified; Something is missing → IRS asks for something missing; A math error → Math error notice; Credits are questioned → Refundable credits questioned; Wages or withholding are questioned → Wages or withholding questioned; Another letter → Another letter from the IRS |
| Identity must be verified | Client | Letter 5071C, CP5071, CP5071F, Letter 5747C, Letter 5216C | Identity Verified; Return Processing Stopped, Notice Issued | Verified → IRS is processing; Not verified, processing stopped → Done |
| IRS asks for something missing | You | Letter 12C | Were Errors Found on Return | Sent → IRS is processing |
| Math error notice | You | CP11, CP12, CP23, CP24 | IRS Corrects Errors and Posts Return; IRS Issues Math Error Notice; Math Error Notice; Taxpayer Agrees With Adjustment | The client agrees → Return posted, tax assessed; The client disagrees → Asked to take the change back |
| Asked to take the change back | IRS |  | Taxpayer Requests Abatement Within 60 Days; Adjustment Remains in Place; Adjustment Abated | The change stays, or is taken back → Return posted, tax assessed; The return goes to exam → Examination: Exam letter received |
| Refundable credits questioned | You | Letter 4800C | Return Reviewed by IRS for Questionable Refundable Credits; Did Questioned Credits Get Verified | Verified → Return posted, tax assessed; Not verified → Notice of deficiency for the credits |
| Notice of deficiency for the credits | You | Letter 3219C | 90-Day Notice of Deficiency | No petition, the account is adjusted → Return posted, tax assessed; The client petitions the Tax Court → Tax Court: Preparing the petition |
| Wages or withholding questioned | IRS | CP05, CP05A | Were Wages and Withholding Verified | Verified → Return posted, tax assessed; Not verified → Refund claim disallowed |
| Refund claim disallowed | You | Letter 105C, Letter 106C | Notice of Claim Disallowance | The client accepts it → Return posted, tax assessed; The client appeals → Appeals: Appealing a denied refund claim; The client goes to court → Tax Court: Preparing a refund suit |
| Another letter from the IRS | You | CP01A, CP21A, CP21B, CP22A, CP60, CP62 |  | Answered → IRS is processing; It is about an exam → Examination: Exam letter received; It asks for payment → Collection: Balance due notice |
| Return posted, tax assessed | IRS |  | IRS Posts Return; Account Adjusted; Assessment Station | A refund → Refund on its way; A balance is due → Balance due with the return; Neither → Done; It is picked for an exam → Examination: Exam letter received |
| Refund on its way | IRS | CP49 | Refund Due to Taxpayer; IRS Offsets for IRS Debts; BFS Offsets for Non-Tax Debts | Received, or used for a debt → Done |
| Balance due with the return | Client |  | Balance Due to IRS by Taxpayer; Does Taxpayer Pay Balance Due | Paid → Done; Not paid in full → Collection: Balance due notice |
| Done | Nobody |  | Refund, If Any, Issued to Taxpayer; No Refund or No Balance Due; No Further Action |  |

### Examination

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Exam letter received | You | Letter 566S, Letter 2202, Letter 2202-B, Letter 2205-A, CP75, CP06 | Screening Station; Letter Notifying Taxpayer of Audit | By mail → Exam by mail; In an IRS office → Exam in an IRS office; At the client's place → Exam at the client's place; The letter has a report already → First letter with a 30-day report; It is about unreported income (CP2000) → Unreported income letter |
| Exam by mail | You |  | Correspondence Exam | Collect the records → Gathering records |
| Exam in an IRS office | You |  | Office Exam | Set the appointment → Appointment set |
| Exam at the client's place | You |  | Field Exam | Set the appointment → Appointment set |
| Appointment set | You | Letter 3573 | Appointment Scheduled; Appointment Confirmation | Collect the records → Gathering records; It is taking place → Interview or field visit |
| First letter with a 30-day report | You | Letter 566B | Initial Contact Combined With 30-Day Letter and Report | The client has records → Gathering records; The client agrees → Agreed, arranging payment; The client disagrees → Response or protest sent; No answer → Notice of deficiency (90-day letter) |
| Unreported income letter | You | CP2000, CP2501, Letter 1802C |  | The client agrees → Agreed, arranging payment; You answer with records → Examiner reviews the records; Still not settled → Notice of deficiency (90-day letter) |
| Gathering records | Client |  | Taxpayer Provides Documentation | Sent → Examiner reviews the records; The meeting comes first → Interview or field visit |
| Interview or field visit | IRS |  |  | The examiner is reviewing → Examiner reviews the records; More records are needed → Gathering records |
| Examiner reviews the records | IRS | Letter 692, Letter 1020(DO) | Documentation Fully or Partially Accepted; IRS Fully Accepts Taxpayer Documentation | Changes are proposed → Proposed changes (30-day letter); Everything is accepted → No-change letter; More records are needed → Gathering records; There is a meeting → Interview or field visit |
| No-change letter | You | Letter 3402 | No Change in Tax | Filed with the client's documents → Closed |
| Proposed changes (30-day letter) | You | Letter 525, Letter 915 | Audit Report/Letter Giving Taxpayer 30 Days to Respond; Taxpayer Agrees With Proposed Changes | The client disagrees → Response or protest sent; The client agrees → Agreed, arranging payment; Try fast track settlement → Fast track settlement; No answer → Notice of deficiency (90-day letter) |
| Fast track settlement | IRS |  |  | Settled → Agreed, arranging payment; Not settled → Response or protest sent |
| Agreed, arranging payment | Client |  | Payment Options | Signed → Tax assessed |
| Response or protest sent | IRS |  | Taxpayer Requests Appeals Conference | The case goes to Appeals → Appeals: Protest filed; The IRS accepts it → No-change letter; A new report → Proposed changes (30-day letter); A notice of deficiency → Notice of deficiency (90-day letter) |
| Notice of deficiency (90-day letter) | You | Letter 3219, Letter 531, CP3219A | 90-Day Notice of Deficiency; Taxpayer Timely Petitions Tax Court | No petition → Tax assessed; The client petitions the Tax Court → Tax Court: Preparing the petition |
| Tax assessed | You |  | Taxpayer Disagrees With Assessment | Paid, and the client accepts it → Closed; Paid, and the client wants it back → Refund claim filed; Not paid, and the client disagrees → Audit reconsideration requested; Not paid → Collection: Balance due notice; It is the other spouse's doing → Innocent spouse: Gathering facts from the client |
| Audit reconsideration requested | IRS |  | Tax Is Not Paid; Audit Reconsideration | The tax is lowered → Closed; Nothing changes → Collection: Balance due notice; Offer less because the tax is wrong → Collection: Offer sent: the tax is wrong |
| Refund claim filed | IRS |  | Tax Is Paid; Claim for Refund | Allowed → Closed; Disallowed → Refund claim denied; 6 months without an answer → Tax Court: Preparing a refund suit |
| Refund claim denied | You | Letter 105C, Letter 106C |  | The client appeals → Appeals: Appealing a denied refund claim; The client goes to court → Tax Court: Preparing a refund suit; The client accepts it → Closed |
| Closed | Nobody |  |  |  |

### Collection

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Balance due notice | You | CP14, CP14H, CP14I, CP22A, CP23 | Notice of Tax Due and Demand for Payment; Balance Paid | The client cannot pay in full → Talking to the IRS about alternatives; Paid in full → Paid in full; The client disagrees → Client disagrees with the amount; More notices come → Collection notices |
| Client disagrees with the amount | You |  | Taxpayer Disagrees With Assessed Amount | Not paid: ask for audit reconsideration → Examination: Audit reconsideration requested; Paid: claim a refund → Examination: Refund claim filed; Offer less because the tax is wrong → Offer sent: the tax is wrong; It is the other spouse's doing → Innocent spouse: Gathering facts from the client; It is a penalty → Penalties: Penalty notice received; The client accepts it after all → Talking to the IRS about alternatives |
| Collection notices | You | CP501, CP503, CP504, CP504B, CP71C | IRS Sends Taxpayer Collection Notices | Talk to the IRS → Talking to the IRS about alternatives; Paid in full → Paid in full; The case moves on → IRS decides who collects |
| Talking to the IRS about alternatives | You |  | Taxpayer Calls IRS to Discuss Collection Alternatives | Collect the financial facts → Gathering financial information; Choose an alternative → Choosing an alternative |
| IRS decides who collects | IRS |  | Sorting Station | Phone centers (ACS) → With the phone centers (ACS); Revenue officer → With a revenue officer; Queue → Waiting to be assigned; Shelved → Not assigned (shelved) |
| With the phone centers (ACS) | You | Letter 5972C, LT16 | Automated Collection System | Talk to the IRS → Talking to the IRS about alternatives; A lien notice comes → Notice of federal tax lien; A levy notice comes → Notice of intent to levy; A refund is taken → Refund applied to the debt |
| With a revenue officer | You |  | Field Collection | Collect the financial facts → Gathering financial information; A lien notice comes → Notice of federal tax lien; A levy notice comes → Notice of intent to levy |
| Waiting to be assigned | IRS |  | Case Waiting for Assignment (Queue) | To the phone centers → With the phone centers (ACS); To a revenue officer → With a revenue officer; A refund is taken → Refund applied to the debt; Shelved → Not assigned (shelved) |
| Not assigned (shelved) | IRS |  | Case Not Assigned (Shelved) | To a private agency → With a private collection agency; Assigned again → IRS decides who collects; A refund is taken → Refund applied to the debt |
| Refund applied to the debt | You | CP49, CP16, CP39 | Refund From Another Year Applied to Debt | Something is still owed → Talking to the IRS about alternatives; That pays it all → Paid in full |
| With a private collection agency | You | CP40 | Private Debt Collection; Full Payment; Installment Agreement (Private); Case Returns to IRS or IRS Recalls Case | Payment plan → Agreement in place, client pays; Paid in full → Paid in full; The case returns to the IRS → IRS decides who collects |
| Notice of federal tax lien | You | Letter 3172, Letter 3171, Letter 3886, Letter 3177, Form 668(Y)(c) | Notice of Federal Tax Lien Filed; Notice of Lien Filed and Right to CDP Hearing; Taxpayer Requests CDP, Equivalent Hearing or CAP | Ask for a due process hearing → Collection due process: Preparing the hearing request; Ask for an equivalent hearing → Collection due process: Equivalent hearing requested; Use the Collection Appeals Program → Appeals: Collection appeal (CAP) requested; Ask for relief from the lien → Choosing relief from a lien; No hearing → IRS is collecting |
| Notice of intent to levy | You | Letter 1058, LT11, Letter 11 | Notice of Intent to Levy and Right to CDP Hearing | Ask for a due process hearing → Collection due process: Preparing the hearing request; Ask for an equivalent hearing → Collection due process: Equivalent hearing requested; Use the Collection Appeals Program → Appeals: Collection appeal (CAP) requested; Choose an alternative → Choosing an alternative; No hearing → IRS is collecting |
| IRS is collecting | You |  | Collection Station | Choose an alternative → Choosing an alternative; Levy or seizure → Levy or seizure of property; The government sues → Government lawsuit |
| Levy or seizure of property | You |  | Levy/Seizure of Assets | Ask for relief from the levy → Choosing relief from a levy; Choose an alternative → Choosing an alternative; Use the Collection Appeals Program → Appeals: Collection appeal (CAP) requested; That pays it all → Paid in full |
| Government lawsuit | Court |  | Lien Enforcement; Government Files Suit in Court; Reduce Assessment to Judgment; Foreclosure of Tax Lien; Action to Enforce Levy | Back to collection → IRS is collecting; It is settled → Resolved |
| Gathering financial information | Client |  |  | Everything is here → Choosing an alternative |
| Choosing an alternative | You |  | Collection Alternatives Station; Taxpayer Requests Collection Appeals Program | Installment agreement → Installment agreement requested; Partial payment plan → Partial payment plan requested; Offer in compromise → Preparing an offer in compromise; Currently not collectible → Currently not collectible; Relief from a levy → Choosing relief from a levy; Relief from a lien → Choosing relief from a lien; Bankruptcy → Bankruptcy; The client pays in full → Paid in full; Another request → Another request submitted |
| Installment agreement requested | IRS |  | Installment Agreement | Accepted → Agreement in place, client pays; Refused → Appeals: Collection appeal (CAP) requested; Try something else → Choosing an alternative |
| Partial payment plan requested | IRS |  | Partial Pay Installment Agreement | Accepted → Agreement in place, client pays; Refused → Appeals: Collection appeal (CAP) requested; Try something else → Choosing an alternative |
| Currently not collectible | IRS |  | Currently Not Collectible | The client can pay again → Talking to the IRS about alternatives; Nothing more for now → Resolved |
| Preparing an offer in compromise | You |  | Offer in Compromise | The client cannot pay it all → Offer sent: cannot pay it all; The tax is wrong → Offer sent: the tax is wrong; Collecting would be unfair → Offer sent: collecting would be unfair |
| Offer sent: cannot pay it all | IRS |  | Doubt As to Collectability | Accepted → Agreement in place, client pays; Rejected, the client appeals → Appeals: Preparing the protest; Try something else → Choosing an alternative |
| Offer sent: the tax is wrong | IRS |  | Doubt As to Liability; Offer in Compromise (Doubt As to Liability) | Accepted → Agreement in place, client pays; Rejected, the client appeals → Appeals: Preparing the protest; Try something else → Choosing an alternative |
| Offer sent: collecting would be unfair | IRS |  | Effective Tax Administration | Accepted → Agreement in place, client pays; Rejected, the client appeals → Appeals: Preparing the protest; Try something else → Choosing an alternative |
| Choosing relief from a levy | You |  | Levy Relief | It causes hardship → Levy release requested; It hit someone else's property → Wrongful levy claimed; Money must come back → Return of levied money requested |
| Levy release requested | IRS |  | Levy Release (With Economic Hardship) | Released → Talking to the IRS about alternatives; Refused → Appeals: Collection appeal (CAP) requested |
| Wrongful levy claimed | IRS |  | Wrongful Levy | Released → Talking to the IRS about alternatives; Refused → Appeals: Collection appeal (CAP) requested |
| Return of levied money requested | IRS |  | Return of Levy Proceeds | Returned → Talking to the IRS about alternatives; Refused → Appeals: Collection appeal (CAP) requested |
| Choosing relief from a lien | You |  | Lien Relief | Take the public notice back → Lien withdrawal requested; Free one property → Lien discharge requested; Let another lender go first → Lien subordination requested; The debt is settled → Lien release requested |
| Lien withdrawal requested | IRS |  | Withdrawal of Notice of Federal Tax Lien | Granted → Talking to the IRS about alternatives; Refused → Appeals: Collection appeal (CAP) requested |
| Lien discharge requested | IRS |  | Lien Discharge | Granted → Talking to the IRS about alternatives; Refused → Appeals: Collection appeal (CAP) requested |
| Lien subordination requested | IRS |  | Lien Subordination | Granted → Talking to the IRS about alternatives; Refused → Appeals: Collection appeal (CAP) requested |
| Lien release requested | IRS |  | Lien Release | Released → Resolved |
| Bankruptcy | Court |  | Bankruptcy (Insolvency); Taxpayer Files for Bankruptcy in Federal Court | The case is over, tax is left → Talking to the IRS about alternatives; Nothing is left → Resolved |
| Another request submitted | IRS |  |  | Accepted → Agreement in place, client pays; Refused → Appeals: Collection appeal (CAP) requested; Try something else → Choosing an alternative |
| Agreement in place, client pays | Client | CP521, CP523 |  | Everything is paid → Paid in full; A payment was missed → Talking to the IRS about alternatives; The IRS ends it → Appeals: Collection appeal (CAP) requested |
| Paid in full | You |  | Pay Tax Due in Full; Taxpayer Requests Refund | Nothing more → Resolved; There is a lien to release → Lien release requested; The client wants it back → Examination: Refund claim filed |
| Resolved | Nobody |  | Case Closed |  |

### Collection due process

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Notice of hearing rights received | You | Letter 3172, Letter 1058, LT11, Letter 11 |  | Ask for a hearing → Preparing the hearing request; The 30 days are over → Equivalent hearing requested |
| Preparing the hearing request | You | Form 12153 | Taxpayer Files CDP Request Within 30 Days | Sent → Hearing requested; It is too late → Equivalent hearing requested |
| Hearing requested | IRS | Letter 4837, Letter 4380, Letter 3846, Letter 4381, Letter 4993 |  | Prepare for the hearing → Preparing for the hearing; The client gives up the hearing → Request withdrawn |
| Equivalent hearing requested | IRS |  | Taxpayer Files Equivalent Hearing Request Within 1 Year | The hearing is held → Equivalent hearing held |
| Preparing for the hearing | You | Letter 4388 |  | The hearing is held → Hearing held; The client gives up the hearing → Request withdrawn |
| Hearing held | IRS |  | CDP: Appeals Considers | The determination comes → Determination received; Everything is agreed → Agreed with Appeals |
| Determination received | You | Letter 3193, Letter 4389, Letter 4390 | CDP Determination Letter; CDP: Appeals Does Not Agree With Taxpayer; Taxpayer Files Petition Within 30 Days of CDP Determination | The client accepts it, collection goes on → Collection: IRS is collecting; The client petitions the Tax Court → Tax Court: Preparing the petition; Appeals agrees with the client → Agreed with Appeals |
| Equivalent hearing held | IRS |  |  | The decision comes → Equivalent hearing decision |
| Equivalent hearing decision | You | Letter 3210, Letter 4439, Letter 4440 | Equivalent Hearing Letter | Appeals agrees with the client → Agreed with Appeals; Collection goes on → Collection: IRS is collecting |
| Agreed with Appeals | You | Form 12257, Letter 5145 | CDP: Appeals Agrees With Taxpayer | Nothing more → Closed; The client pays under an agreement → Collection: Agreement in place, client pays |
| Request withdrawn | You | Form 12256, Letter 4383 |  | Nothing more → Closed; Collection goes on → Collection: IRS is collecting |
| Closed | Nobody |  |  |  |

### Appeals

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Preparing the protest | You |  | Appeal Station | Sent → Protest filed |
| Protest filed | IRS | Letter 5157, Letter 3324, Letter 3820 | Taxpayer Protests 30-Day Letter | An appeals officer has it → Appeals officer assigned |
| Appeals officer assigned | You | Letter 965, Letter 966, Letter 5248 |  | The conference is set → Conference |
| Conference | You |  | Face-to-Face or Telephone Conference | Held → Appeals is considering; Another one follows → Appeals officer assigned |
| Appeals is considering | IRS |  | Hazards of Litigation | A settlement is offered → Settlement offered; A decision comes → Appeals decision received |
| Settlement offered | Client |  |  | The client accepts → Client agrees, tax assessed; Accepted in part → Settled, with some issues kept open; More talks → Appeals is considering; The client refuses → Notice of deficiency from Appeals |
| Appeals decision received | You |  |  | Appeals agrees with the client → Appeals agrees with the client; The client agrees with Appeals → Client agrees, tax assessed; No agreement, or only in part → Notice of deficiency from Appeals; Settled with some issues kept open → Settled, with some issues kept open |
| Appeals agrees with the client | You | Letter 913, Letter 2682, Letter 1278 | Appeals Agrees With Taxpayer | Filed with the client's documents → Closed |
| Client agrees, tax assessed | You | Letter 913 | Taxpayer Agrees With Appeals; Tax Assessed | Paid → Closed; Not paid → Collection: Balance due notice |
| Settled, with some issues kept open | You |  | Settlement With Reservations | Nothing more → Closed; Claim a refund → Examination: Refund claim filed; Not paid → Collection: Balance due notice |
| Notice of deficiency from Appeals | You | Letter 894 | No Agreement or Partial Agreement; 90-Day Notice of Deficiency; Taxpayer Timely Petitions | The client petitions the Tax Court → Tax Court: Preparing the petition; No petition, the tax is assessed → Client agrees, tax assessed |
| Appealing a denied refund claim | You |  | Taxpayer Appeals Refund Claim Denial | Sent → Appeals considers the refund claim |
| Appeals considers the refund claim | IRS |  | Appeals Considers Refund Claim | Allowed → Appeals agrees with the client; Denied, in full or in part → Appeals denies the refund claim |
| Appeals denies the refund claim | You | Letter 1277 | Notice of Partial or Full Claim Disallowance; Taxpayer Files Complaint in Court | The client goes to court → Tax Court: Preparing a refund suit; The client accepts it → Closed |
| Collection appeal (CAP) requested | IRS | Letter 3171, Letter 3886, Letter 3177, Letter 4052, Letter 2272C, Letter 5259, Letter 2975, CP523, Letter 5603, Letter 4205, Letter 4027, Letter 4711, Letter 3975, Letter 1058 | Taxpayer Files CAP Request | The conference is set → CAP conference |
| CAP conference | You |  | Appeals Conference | The decision comes → CAP decision |
| CAP decision | You | Letter 5100 | Appeals Determination | Back to collection → Collection: IRS is collecting; It is settled → Closed |
| Closed | Nobody |  |  |  |

### Penalties

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Penalty notice received | You |  |  | Next → Gathering facts from the client |
| Gathering facts from the client | Client |  |  | Next → Drafting the request |
| Drafting the request | You |  |  | Next → Relief requested |
| Relief requested | IRS |  |  | Granted → Closed; Denied → Denied, considering an appeal |
| Denied, considering an appeal | You |  |  | The client appeals → In Appeals; Paid → Closed; Not paid → Collection: Balance due notice |
| In Appeals | IRS | Letter 1277, Letter 1278 |  | Removed → Closed; Not removed, or only a part → Collection: Balance due notice |
| Closed | Nobody |  |  |  |

### Innocent spouse

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Gathering facts from the client | Client |  | Innocent Spouse Claim | Next → Preparing the request |
| Preparing the request | You |  |  | Next → Request filed |
| Request filed | IRS |  |  | Next → Preliminary determination |
| Preliminary determination | You |  |  | The client accepts it → Final determination; Someone appeals → In Appeals |
| In Appeals | IRS |  |  | The decision comes → Final determination |
| Final determination | You | Letter 3288 |  | Relief is granted → Closed; The client petitions the Tax Court → Tax Court: Preparing the petition; Denied, tax is owed → Collection: Balance due notice |
| Closed | Nobody |  |  |  |

### Employment tax

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| IRS contact received | You |  |  | Next → Gathering payroll records |
| Gathering payroll records | Client |  |  | Next → Interview |
| Interview | You |  |  | Next → IRS is reviewing |
| IRS is reviewing | IRS |  |  | Next → Proposed assessment received |
| Proposed assessment received | You | Letter 1153 |  | The client protests → Protest sent; The client accepts it → Assessed |
| Protest sent | IRS |  |  | Assessed → Assessed; Dropped → Closed |
| Assessed | You |  |  | Paid → Closed; Not paid → Collection: Balance due notice |
| Closed | Nobody |  |  |  |

### Information reporting

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Notice received | You |  |  | Next → Gathering records |
| Gathering records | Client |  |  | Next → Drafting the response |
| Drafting the response | You |  |  | Next → Response sent |
| Response sent | IRS |  |  | Next → IRS decision received |
| IRS decision received | You |  |  | Nothing more → Closed; The client appeals → Appeals: Preparing the protest; Tax or penalty is owed → Collection: Balance due notice |
| Closed | Nobody |  |  |  |

### Tax Court

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Preparing the petition | You | Letter 3219, Letter 3288, Letter 3193, Letter 894, Letter 531 | Litigation Station; 90-Day Notice of Deficiency; General Claims Taxpayer Can Bring | Filed → Petition filed |
| Petition filed | IRS |  | Taxpayer Files Tax Court Petition | The IRS answers → Answer received |
| Answer received | You |  | Previous IRS Appeal | Appeals has not had it → Settlement talks with Appeals or Counsel; Appeals has had it → Discovery and stipulations |
| Settlement talks with Appeals or Counsel | IRS | Letter 970 | Appeals Consideration | No settlement → Discovery and stipulations; Settled → Settled |
| Settled | You |  | Case Settled; Taxpayer Owes Tax | The client owes nothing → Closed; The client owes tax → Collection: Balance due notice |
| Discovery and stipulations | You |  |  | On a calendar → On a trial calendar; Settled → Settled |
| On a trial calendar | You |  |  | Tried or submitted → Tried or submitted; Settled → Settled |
| Tried or submitted | Court |  |  | The decision comes → Tax Court decision |
| Tax Court decision | You |  | Tax Court Decision; Taxpayer Owes Tax and Does Not Appeal; Taxpayer Prevails and Government Does Not Appeal | The client wins, no appeal → Closed; The client owes tax, no appeal → Collection: Balance due notice; Someone appeals → In the court of appeals |
| Preparing a refund suit | You | Letter 105C, Letter 106C | Refund Claim Disallowed or 6 Months Since Filed; Taxpayer Files Complaint in Court | Filed → In federal court |
| In federal court | Court |  |  | The decision comes → Federal court decision |
| Federal court decision | You |  | Federal Court Decision | The client wins, no appeal → Closed; The client owes tax, no appeal → Collection: Balance due notice; Someone appeals → In the court of appeals |
| In the court of appeals | Court |  | Taxpayer or Government Appeals; Federal Appeals Court | The decision comes → Court of appeals decision |
| Court of appeals decision | You |  | Federal Appeals Court Decision | The client wins → Closed; The client owes tax → Collection: Balance due notice; To the Supreme Court → At the Supreme Court |
| At the Supreme Court | Court |  | United States Supreme Court | The client wins → Closed; The client owes tax → Collection: Balance due notice |
| Closed | Nobody |  |  |  |

### Other

| Stop | Waiting on | Letters | On the IRS map | Ways on |
| --- | --- | --- | --- | --- |
| Opened | You |  |  | You work on it → Working on it; The client must act → Waiting on the client |
| Waiting on the client | Client |  |  | It is here → Working on it |
| Working on it | You |  |  | Sent to the IRS → Waiting on the IRS; The client must act → Waiting on the client; Finished → Done |
| Waiting on the IRS | IRS |  |  | Finished → Done; Back to you → Working on it |
| Done | Nobody |  |  |  |
