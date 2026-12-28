// SPDX-License-Identifier: AGPL-3.0-only
//
// Every current form, instruction and publication in English, from
// https://www.irs.gov/forms-instructions-and-publications, read on 2026-12-28. A work of the US government.
// One line each: F, I or P, the number, the file at https://www.irs.gov/pub/irs-pdf/, and the title.

enum IRSProducts {
    static let list = """
        F|1000|f1000|Ownership Certificate
        F|1023-EZ|f1023ez|Streamlined Application for Recognition of Exemption Under Section 501(c)(3) of the Internal Revenue Code
        F|1024|f1024|Application for Recognition of Exemption Under Section 501(a)
        F|1024-A|f1024a|Application for Recognition of Exemption Under Section 501(c)(4) of the Internal Revenue Code
        F|1028|f1028|Application for Recognition of Exemption Under Section 521 of the Internal Revenue Code
        F|10301|f10301|CD Encryption Code Authorization For CP2100 972CG Notices
        F|1040 (Schedule 1)|f1040s1|Additional Income and Adjustments to Income
        F|1040 (Schedule 1-A)|f1040s1a|Additional Deductions
        F|1040 (Schedule 2)|f1040s2|Additional Taxes
        F|1040 (Schedule 3)|f1040s3|Additional Credits and Payments
        F|1040 (Schedule 8812)|f1040s8|Credits for Qualifying Children and Other Dependents
        F|1040 (Schedule A)|f1040sa|Itemized Deductions
        F|1040 (Schedule B)|f1040sb|Interest and Ordinary Dividends
        F|1040 (Schedule C)|f1040sc|Profit or Loss From Business (Sole Proprietorship)
        F|1040 (Schedule D)|f1040sd|Capital Gains and Losses
        F|1040 (Schedule E)|f1040se|Supplemental Income and Loss
        F|1040 (Schedule EIC)|f1040sei|Earned Income Credit Qualifying Child Information
        F|1040 (Schedule F)|f1040sf|Profit or Loss From Farming
        F|1040 (Schedule H)|f1040sh|Household Employment Taxes
        F|1040 (Schedule J)|f1040sj|Income Averaging for Individuals With Income from Farming or Fishing
        F|1040 (Schedule LEP)|f1040lep|Request for Change in Language Preference
        F|1040 (Schedule R)|f1040sr|Credit for the Elderly or the Disabled
        F|1040 (Schedule SE)|f1040sse|Self-Employment Tax
        F|1040|f1040|U.S. Individual Income Tax Return
        F|1040-C|f1040c|U.S. Departing Alien Income Tax Return
        F|1040-ES (NR)|f1040esn|U.S. Estimated Tax for Nonresident Alien Individuals
        F|1040-ES|f1040es|Estimated Tax For Individuals
        F|1040-NR (Schedule A)|f1040nra|Itemized Deductions
        F|1040-NR (Schedule NEC)|f1040nrn|Tax on Income Not Effectively Connected With a U.S. Trade or Business
        F|1040-NR (Schedule OI)|f1040nro|Other Information
        F|1040-NR (Schedule P)|f1040nrp|Foreign Partner's Interests in Certain Partnerships Transferred During Tax Year
        F|1040-NR|f1040nr|U.S. Nonresident Alien Income Tax Return
        F|1040-SR|f1040s|U.S. Income Tax Return for Seniors
        F|1040-SS|f1040ss|U.S. Self-Employment Tax Return (Including the Additional Child Tax Credit for Bona Fide Residents of Puerto Rico)
        F|1040-V|f1040v|Payment Voucher for Individuals
        F|1040-X|f1040x|Amended U.S. Individual Income Tax Return
        F|1041 (Schedule D)|f1041sd|Capital Gains and Losses
        F|1041 (Schedule I)|f1041si|Alternative Minimum Tax-Estates and Trusts
        F|1041 (Schedule J)|f1041sj|Accumulation Distribution for Certain Complex Trusts
        F|1041 (Schedule K-1)|f1041sk1|Beneficiary's Share of Income, Deductions, Credits, etc.
        F|1041|f1041|U.S. Income Tax Return for Estates and Trusts
        F|1041-A|f1041a|U.S. Information Return Trust Accumulation of Charitable Amounts
        F|1041-ES|f1041es|Estimated Income Tax for Estates and Trusts
        F|1041-N|f1041n|U.S. Income Tax Return for Electing Alaska Native Settlement Trusts
        F|1041-QFT|f1041qft|U.S. Income Tax Return for Qualified Funeral Trusts
        F|1041-T|f1041t|Allocation of Estimated Tax Payments to Beneficiaries (Under Code section 643(g))
        F|1041-V|f1041v|Payment Voucher for Estates and Trusts
        F|1042 (Schedule Q)|f1042sq|Tax Liability of Qualified Derivatives Dealer (QDD)
        F|1042|f1042|Annual Withholding Tax Return for U.S. Source Income of Foreign Persons
        F|1042-S|f1042s|Foreign Person's U.S. Source Income Subject to Withholding
        F|1042-T|f1042t|Annual Summary and Transmittal of Forms 1042-S
        F|1045|f1045|Application for Tentative Refund
        F|1062 (Schedule A)|f1062sa|Section 1062 Gain From the Sale or Exchange of Qualified Farmland Property to a Qualified Farmer
        F|1062|f1062|Deferral of Tax on Gain from the Sale or Exchange of Qualified Farmland Property to Qualified Farmer
        F|1065 (Schedule B-1)|f1065sb1|Information on Partners Owning 50% or More of the Partnership
        F|1065 (Schedule B-2)|f1065sb2|Election Out of Partnership Level Tax Treatment
        F|1065 (Schedule C)|f1065sc|Additional Information for Schedule M-3 Filers
        F|1065 (Schedule D)|f1065sd|Capital Gains and Losses
        F|1065 (Schedule K-1)|f1065sk1|Partner's Share of Income, Deductions, Credits, etc.
        F|1065 (Schedule K-2)|f1065sk2|Partners' Distributive Share Items - International
        F|1065 (Schedule K-3)|f1065sk3|Partner's Share of Income, Deductions, Credits, etc. - International
        F|1065 (Schedule M-3)|f1065sm3|Net Income (Loss) Reconciliation for Certain Partnerships
        F|1065|f1065|U.S. Return of Partnership Income
        F|1065-X|f1065x|Amended Return or Administrative Adjustment Request (AAR)
        F|1066 (Schedule Q)|f1066sq|Quarterly Notice to Residual Interest Holder of REMIC Taxable Income or Net Loss Allocation
        F|1066|f1066|U.S. Real Estate Mortgage Investment Conduit (REMIC) Income Tax Return
        F|10837|f10837|Request for Weather and Safety Leave Due to Emergency Conditions
        F|1094-B|f1094b|Transmittal of Health Coverage Information Returns
        F|1094-C|f1094c|Transmittal of Employer-Provided Health Insurance Offer and Coverage Information Returns
        F|1095-A|f1095a|Health Insurance Marketplace Statement
        F|1095-B|f1095b|Health Coverage
        F|1095-C|f1095c|Employer-Provided Health Insurance Offer and Coverage
        F|1096|f1096|Annual Summary and Transmittal of U.S. Information Returns
        F|1097-BTC|f1097btc|Bond Tax Credit
        F|1098|f1098|Mortgage Interest Statement (Info Copy Only)
        F|1098-C|f1098c|Contributions of Motor Vehicles, Boats, and Airplanes
        F|1098-E|f1098e|Student Loan Interest Statement
        F|1098-F|f1098f|Fines, Penalties, and Other Amounts (Info Copy Only)
        F|1098-Q|f1098q|Qualifying Longevity Annuity Contract Information (Info Copy Only)
        F|1098-T|f1098t|Tuition Statement
        F|1098-VLI|f1098vli|Vehicle Loan Interest Statement
        F|1099-A|f1099a|Acquisition or Abandonment of Secured Property (Info Copy Only)
        F|1099-B|f1099b|Proceeds From Broker and Barter Exchange Transactions
        F|1099-C|f1099c|Cancellation of Debt (Info Copy Only)
        F|1099-CAP|f1099cap|Changes in Corporate Control and Capital Structure
        F|1099-DA|f1099da|Digital Asset Proceeds from Broker Transactions
        F|1099-DIV|f1099div|Dividends and Distributions
        F|1099-G|f1099g|Certain Government Payments
        F|1099-H|f1099h|Health Coverage Tax Credit (HCTC) Advance Payments
        F|1099-INT|f1099int|Interest Income (Info Copy Only)
        F|1099-K|f1099k|Payment Card and Third Party Network Transactions
        F|1099-LPS|f1099lps|Long-Term Care Premiums Paid Statement
        F|1099-LS|f1099ls|Reportable Life Insurance Sale (Info Copy Only)
        F|1099-LTC|f1099ltc|Long-Term Care and Accelerated Death Benefits
        F|1099-MISC|f1099msc|Miscellaneous Information
        F|1099-NEC|f1099nec|Nonemployee Compensation - Form 1099 NEC
        F|1099-OID|f1099oid|Original Issue Discount (Info Copy Only)
        F|1099-PATR|f1099ptr|Taxable Distributions Received From Cooperatives (Info Copy Only)
        F|1099-Q|f1099q|Payments from Qualified Education Programs (Under Sections 529 and 530)
        F|1099-QA|f1099qa|Distributions From ABLE Accounts
        F|1099-R|f1099r|Distributions From Pensions, Annuities, Retirement or Profit-Sharing Plans, IRAs, Insurance Contracts, etc.
        F|1099-S|f1099s|Proceeds From Real Estate Transactions
        F|1099-SA|f1099sa|Distributions From an HSA, Archer MSA, or Medicare Advantage MSA
        F|1099-SB|f1099sb|Seller's Investment in Life Insurance Contract (Info Copy Only)
        F|11-C|f11c|Occupational Tax and Registration Return for Wagering
        F|1116 (Schedule B)|f1116sb|Foreign Tax Carryover Reconciliation Schedule
        F|1116 (Schedule C)|f1116sc|Foreign Tax Redeterminations
        F|1116|f1116|Foreign Tax Credit
        F|1117|f1117|Income Tax Surety Bond
        F|1118 (Schedule I)|f1118s1|Reduction of Foreign Oil and Gas Taxes
        F|1118 (Schedule J)|f1118sj|Adjustments to Separate Limitation Income (Loss) Categories for Determining Numerators of Limitation Fractions, Year-End Recharacterization Balances, and Overall Foreign and Domestic Loss Account Balances
        F|1118 (Schedule K)|f1118sk|Foreign Tax Carryover Reconciliation Schedule
        F|1118 (Schedule L)|f1118sl|Foreign Tax Redeterminations
        F|1118|f1118|Foreign Tax Credit - Corporations
        F|1120 (Schedule B)|f1120sb|Additional Information for Schedule M-3 Filers
        F|1120 (Schedule D)|f1120sd|Capital Gains and Losses
        F|1120 (Schedule G)|f1120sg|Information on Certain Persons Owning the Corporation's Voting Stock
        F|1120 (Schedule H)|f1120sh|Section 280H Limitations for a Personal Service Corporation (PSC)
        F|1120 (Schedule M-3)|f1120sm3|Net Income (Loss) Reconciliation for Corporations With Total Assets of $10 Million or More
        F|1120 (Schedule N)|f1120sn|Foreign Operations of U.S. Corporations
        F|1120 (Schedule O)|f1120so|Consent Plan and Apportionment Schedule for a Controlled Group
        F|1120 (Schedule PH)|f1120sph|U.S. Personal Holding Company (PHC) Tax
        F|1120 (Schedule UTP)|f1120utp|Uncertain Tax Position Statement
        F|1120|f1120|U.S. Corporation Income Tax Return
        F|1120-C|f1120c|U.S. Income Tax Return for Cooperative Associations
        F|1120-F (Schedule H)|f1120fh|Deductions Allocated to Effectively Connected Income Under Regulations Section 1.861-8
        F|1120-F (Schedule I)|f1120fi|Interest Expense Allocation Under Regulations Section 1.882-5
        F|1120-F (Schedule M-3)|f1120fm3|Net Income (Loss) Reconciliation for Foreign Corporations With Reportable Assets of $10 Million or More
        F|1120-F (Schedule P)|f1120fp|List of Foreign Partner's Interests in Partnerships
        F|1120-F (Schedule Q)|f1120fq|Tax Liability of Qualified Derivatives Dealer (QDD)
        F|1120-F (Schedule S)|f1120fs|Exclusion of Income from the International Operation of Ships or Aircraft Under Section 883
        F|1120-F (Schedule V)|f1120fv|List of Vessels or Aircraft, Operators, and Owners
        F|1120-F Schedules M-1, M-2|f1120fm1|Reconciliation of Income (Loss) and Analysis of Unappropriated Retained Earnings per Books
        F|1120-F|f1120f|U.S. Income Tax Return of a Foreign Corporation
        F|1120-FSC (Schedule P)|f1120fsp|Transfer Price or Commission
        F|1120-FSC|f1120fsc|U.S. Income Tax Return of a Foreign Sales Corporation
        F|1120-H|f1120h|U.S. Income Tax Return for Homeowners Associations
        F|1120-IC-DISC (Schedule K)|f1120idk|Shareholder's Statement of IC-DISC Distributions
        F|1120-IC-DISC (Schedule P)|f1120idp|Intercompany Transfer Price or Commission
        F|1120-IC-DISC (Schedule Q)|f1120idq|Borrower's Certificate of Compliance With the Rules for Producer's Loan
        F|1120-IC-DISC|f1120icd|Interest Charge Domestic International Sales Corporation Return
        F|1120-L (Schedule M-3)|f1120ls3|Net Income (Loss) Reconciliation for U.S. Life Insurance Companies With Total Assets of $10 Million or More
        F|1120-L|f1120l|U.S. Life Insurance Company Income Tax Return
        F|1120-ND|f1120nd|Return for Nuclear Decommissioning Funds and Certain Related Persons
        F|1120-PC (Schedule M-3)|f1120pm3|Net Income (Loss) Reconciliation for U.S. Property and Casualty Insurance Companies with Total Assets of $10 Million or More
        F|1120-PC|f1120pc|U.S. Property and Casualty Insurance Company Income Tax Return
        F|1120-POL|f1120pol|U.S. Income Tax Return for Certain Political Organizations
        F|1120-REIT|f1120rei|U.S. Income Tax Return for Real Estate Investment Trusts
        F|1120-RIC|f1120ric|U.S. Income Tax Return For Regulated Investment Companies
        F|1120-S (Schedule B-1)|f1120ssb|Information on Certain Shareholders of an S Corporation
        F|1120-S (Schedule D)|f1120ssd|Capital Gains and Losses and Built-In Gains
        F|1120-S (Schedule K-1)|f1120ssk|Shareholder's Share of Income, Deductions, Credits, etc.
        F|1120-S (Schedule K-2)|f1120sk2|Shareholders' Pro Rata Share Items-International
        F|1120-S (Schedule K-3)|f1120sk3|Shareholder's Share of Income, Deductions, Credits, etc. - International
        F|1120-S (Schedule M-3)|f1120ss3|Net Income (Loss) Reconciliation for S Corporations With Total Assets of $10 Million or More
        F|1120-S|f1120s|U.S. Income Tax Return for an S Corporation
        F|1120-SF|f1120sf|U.S. Income Tax Return for Settlement Funds (Under Section 468B)
        F|1120-X|f1120x|Amended U.S. Corporation Income Tax Return
        F|1122|f1122|Authorization and Consent of Subsidiary Corporation to be Included in a Consolidated Income Tax Return
        F|1125-A|f1125a|Cost of Goods Sold
        F|1125-E|f1125e|Compensation of Officers
        F|1127|f1127|Application for Extension of Time for Payment of Tax Due to Undue Hardship
        F|1128|f1128|Application to Adopt, Change or Retain a Tax Year
        F|1138|f1138|Extension of Time For Payment of Taxes By a Corporation Expecting a Net Operating Loss Carryback
        F|1139|f1139|Corporation Application for Tentative Refund
        F|11652|f11652|Questionnaire -- Form 1040 Schedule C (Profit or Loss From Business)
        F|12009|f12009|Request for an Informal Conference and Appeals Review
        F|12153|f12153|Request for a Collection Due Process or Equivalent Hearing
        F|12203|f12203|Request for Appeals Review
        F|12203-A|f12203a|Request for Appeal
        F|12256|f12256|Withdrawal of Request for Collection Due Process or Equivalent Hearing
        F|12277|f12277|Application for Withdrawal of Filed Form 668(Y), Notice of Federal Tax Lien (Internal Revenue Code Section 6323(j))
        F|12325|f12325|Military Status Questionnaire
        F|12339|f12339|Internal Revenue Service Advisory Council Membership Application
        F|12451|f12451|Request for Relocation Expenses Allowance
        F|12508|f12508|Questionnaire for Non-Requesting Spouse
        F|12509|f12509|Innocent Spouse Statement of Disagreement
        F|12661|f12661|Disputed Issue Verification
        F|12673|f12673|Agreement to Bid
        F|13072|f13072|Victim Witness Assistance
        F|1310|f1310|Statement of Person Claiming Refund Due a Deceased Taxpayer
        F|13206|f13206|Volunteer Assistance Summary Report
        F|13285-A|f13285a|Reducing Tax Burden on America's Taxpayers
        F|13287|f13287|Bank Payment Problem Identification
        F|13369|f13369|Agreement to Mediate
        F|13424|f13424|Low Income Taxpayer Clinic (LITC) Application Information
        F|13424-A|f13424a|Low Income Taxpayer Clinic (LITC) General Information Report
        F|13424-B|f13424b|Low Income Taxpayer Clinic (LITC) Case Issues Report
        F|13424-C|f13424c|Low Income Taxpayer Clinic (LITC) Advocacy Information Report
        F|13424-F|f13424f|Volunteer / Pro Bono Time Reporting
        F|13424-J|f13424j|Detailed Budget Worksheet
        F|13424-K|f13424k|Low Income Taxpayer Clinic (LITC) Case Information Report
        F|13424-L|f13424l|Statement of Grant Expenditures
        F|13424-M|f13424m|Low Income Taxpayer Clinic (LITC) Application Narrative
        F|13424-N|f13424n|Low Income Taxpayer Clinic (LITC) Program Narrative Report
        F|13424-P|f13424p|Application For Special Appearance Authorization
        F|13424-Q|f13424q|LITC or STCP Student and Law Graduate Information Chart
        F|13424-R|f13424r|Low Income Taxpayer Clinic (LITC) Program Report
        F|13441-A|f13441a|Health Coverage Tax Credit (HCTC) Monthly Registration and Update
        F|13533|f13533|VITA/TCE Partner Sponsor Agreement
        F|13560|f13560|Health Plan Administrator (HPA) Return of Funds
        F|13588|f13588|Native Americans and the Earned Income Credit
        F|13614-C (de)|f13614de|Intake/Interview and Quality Review Sheet (German Version)
        F|13614-C|f13614c|Intake/Interview and Quality Review Sheet
        F|13614-NR|f13614nr|Nonresident Alien Intake and Interview Sheet
        F|13615|f13615|Volunteer Standards of Conduct Agreement - VITA/TCE Programs
        F|1363|f1363|Export Exemption Certificate
        F|13683|f13683|Statement of Disputed Issues
        F|13711|f13711|Request for Appeal of Offer in Compromise
        F|13715|f13715|Volunteer Site Information Sheet
        F|13748|f13748|Workshops/Seminars Registration
        F|13750|f13750|Election to Participate in Announcement 2005-80 Settlement Initiative
        F|13751|f13751|Waiver of Right to Consistent Agreement of Partnership Items and Partnership-Level Determinations as to Penalties, Additions to Tax, and Additional Amounts
        F|13768|f13768|Electronic Tax Administration Advisory Committee Membership Application
        F|13797|f13797|Compliance Check Report
        F|13803|f13803|Application to Participate in the Income Verification Express Service (IVES) Program
        F|13825|f13825|Employee Business Expense Questionnaire
        F|13844|f13844|Application For Reduced User Fee For Installment Agreements
        F|13920|f13920|Directed Withholding and Deposit Verification
        F|13930|f13930|Application for Central Withholding Agreement
        F|13973|f13973|Health Coverage Tax Credit (HCTC) Blank Payment Coupon
        F|13976|f13976|Itemized Statement Component of Advisee List
        F|13977|f13977|VITA Grant Budget Plan
        F|13978|f13978|Projected Operations VITA Grant Program Application Plan
        F|13979|f13979|VITA Grant Final Expense Report
        F|13979-A|f13979a|VITA Grant Budget and Narrative
        F|13980|f13980|VITA Grant Performance Measures Report
        F|13981|f13981|VITA Grant Agreement
        F|13989|f13989|Tax Forum Case Resolution Data Sheet
        F|13997|f13997|Validating Your TIN and Reasonable Cause
        F|14017|f14017|Application for Fast Track Settlement
        F|14039|f14039|Identity Theft Affidavit
        F|14039-B|f14039b|Business Identity Theft Affidavit
        F|14095|f14095|The Health Coverage Tax Credit (HCTC) Reimbursement Request
        F|14134|f14134|Application for Certificate of Subordination of Federal Tax Lien
        F|14135|f14135|Application for Certificate of Discharge of Property from Federal Tax Lien
        F|14157|f14157|Return Preparer Complaint
        F|14157-A|f14157a|Tax Return Preparer Fraud or Misconduct Affidavit
        F|14199|f14199|COBRA Recapture Statement
        F|14204|f14204|Tax Counseling for the Elderly (TCE) Program Application Checklist and Contact Sheet
        F|14234|f14234|Compliance Assurance Process (CAP) Application
        F|14234-A|f14234a|Compliance Assurance Process (CAP) Research Credit Questionnaire (CRCQ)
        F|14234-B|f14234b|Material Intercompany Transactions Template (MITT)
        F|14234-C|f14234c|Taxpayer Initial Issues List
        F|14234-D|f14234d|Tax Control Framework Questionnaire
        F|14234-E|f14234e|Compliance Assurance Process (CAP) Cross Border Activities Questionnaire (CBAQ)
        F|14234-F|f14234f|Post-Filing Representation by Taxpayer
        F|14310|f14310|Partner and Volunteer Sign Up
        F|14310-A|f14310a|Potential Partner Referral from a Home Territory
        F|14335|f14335|Primary Contact Information for VITA/TCE Grant Programs
        F|14345|f14345|Application for Qualified Intermediary, Withholding Foreign Partnership, or Withholding Foreign Trust Status
        F|14360|f14360|Continuing Education Provider Complaint Referral
        F|14364|f14364|Continuing Education Evaluation
        F|14388|f14388|Taxpayer Advocacy Panel (TAP) Issue Submission
        F|14392|f14392|Continuing Education Waiver Request
        F|14402|f14402|Internal Revenue Code (IRC) Section 6702(d) Frivolous Return Submissions Penalty Reduction
        F|14411|f14411|Systemic Advocacy Issue Submission
        F|14414|f14414|Group Ruling Questionnaire
        F|14417|f14417|Reimbursable Agreement - Non-Federal Entities (State and Local Governments, Foreign Governments, Commercial Organizations, and Private Businesses)
        F|14429|f14429|Tax Exempt Bonds Voluntary Closing Agreement Program Request
        F|14439|f14439|Employee Data Report
        F|14446 (de)|f14446de|Virtual VITA/TCE Taxpayer Consent (German Version)
        F|14446|f14446|Virtual VITA/TCE Taxpayer Consent
        F|14452|f14452|Foreign Account or Asset Statement
        F|14453|f14453|Penalty Computation Worksheet
        F|14454|f14454|Attachment to Offshore Voluntary Disclosure Letter
        F|14457|f14457|Voluntary Disclosure Practice Preclearance Request and Application
        F|14467|f14467|Statement on Abandoned Entities
        F|14497|f14497|Notice of Nonjudicial Sale of Property
        F|14498|f14498|Application for Consent to Sale of Property Free of the Federal Tax Lien
        F|14512|f14512|VITA/TCE History Sheet for Site and Return Reviews
        F|14534|f14534|Intake/Interview and Quality Review Certificate of Completion
        F|14568|f14568|Model VCP Compliance Statement
        F|14568-A|f14568a|Model VCP Compliance Statement Schedule 1 Interim Nonamender Failures
        F|14568-B|f14568b|Model VCP Compliance Statement Schedule 2 Other Nonamender Failures and Failure to Adopt a 403(b) Plan Timely
        F|14568-C|f14568c|Model VCP Compliance Statement Schedule 3 SEPs and SARSEPs
        F|14568-D|f14568d|Model VCP Compliance Statement Schedule 4 SIMPLE IRAs
        F|14568-E|f14568e|Model VCP Compliance Statement Schedule 5 Plan Loan Failures (Qualified Plans and 403(b) Plans)
        F|14568-F|f14568f|Model VCP Compliance Statement Schedule 6 Employer Eligibility Failure (401(k) and 403(b) Plans only)
        F|14568-G|f14568g|Model VCP Compliance Statement Schedule 7 Failure to Distribute Elective Deferrals in Excess of the 402(g) Limit
        F|14568-H|f14568h|Model VCP Compliance Statement Schedule 8 Failure to Pay Required Minimum Distributions Timely
        F|14568-I|f14568i|Model VCP Compliance Statement Schedule 9 Limited Safe Harbor Correction by Plan Amendment
        F|14581-A|f14581a|Fringe Benefits Compliance Self-Assessment For Public Employers
        F|14581-B|f14581b|International Issues Compliance Self-Assessment For Public Employers
        F|14581-C|f14581c|Medicare Coverage Compliance Self-Assessment For State and Local Government Employers
        F|14581-D|f14581d|Other Tax Issues Compliance Self-Assessment For Public Employers
        F|14581-E|f14581e|Retirement Plan Coverage Compliance Self-Assessment For State and Local Government Entities
        F|14581-F|f14581f|Social Security Coverage Compliance Self-Assessment For State and Local Government Entities
        F|14581-G|f14581g|Employee or Independent Contractor Compliance Self-Assessment For Public Employers
        F|14653|f14653|Certification by U.S. Person Residing Outside of the United States for Streamlined Foreign Offshore Procedures
        F|14654|f14654|Certification by U.S. Person Residing in the United States for Streamlined Domestic Offshore Procedures
        F|14693|f14693|Application for Reduced Rate of Withholding on Whistleblower Award Payment
        F|14704|f14704|Transmittal Schedule Form 5500-EZ Delinquent Filer Penalty Relief Program (Revenue Procedure 2015-32)
        F|14708|f14708|Streamlined Domestic Penalty Reconsideration Request Related to Canadian Retirement Plans
        F|14711-A|f14711a|TEB Analysis of Future Related Form 8038-CP Returns
        F|14726|f14726|Waiver of the Notice of Final Partnership Adjustment (FPA)
        F|14751|f14751|Certified Professional Employer Organization Surety Bond
        F|14764|f14764|ESRP Response
        F|14765|f14765|Employee Premium Tax Credit (PTC) Listing
        F|14773|f14773|Offer in Compromise Withdrawal
        F|14781|f14781|Electronic Federal Tax Payment System (EFTPS) Insolvency Registration
        F|14815|f14815|Supporting Documents to Prove Eligibility for the Child Tax Credit (CTC) and Credit for Other Dependents (ODC)
        F|14815-A|f14815a|Supporting Documents to Prove the Child Tax Credit (CTC) and Credit for Other Dependents (ODC) for 2021
        F|14818|f14818|Supporting Documents to Prove the American Opportunity Credit
        F|14819|f14819|Supporting Documents for Dependents
        F|14820|f14820|Documents You Need to Send to Claim the Earned Income Credit on the Basis of a Qualifying Child or Children for Tax Year 2026
        F|14824|f14824|Supporting Documents to Prove Filing Status
        F|14900|f14900|Worksheet for Qualified Loan Limit and Deductible Home Mortgage Interest for Tax Years Beginning after 2017
        F|14950|f14950|Premium Tax Credit Verification
        F|15028|f15028|Certification of Publicly Traded Partnership to Notify Specified Partners and Qualified Relevant Partners for Approved Modifications Under IRC Section 6225(c)(5)
        F|15057|f15057|Agreement to Rescind Notice of Final Partnership Adjustment
        F|15080 (de)|f15080de|Consent to Disclose Tax Return Information to VITA/TCE Tax Preparation Sites (German Version)
        F|15080|f15080|Consent to Disclose Tax Return Information to VITA/TCE Tax Preparation Sites
        F|15086|f15086|Offer in Compromise Public Inspection File Request
        F|15091|f15091|Benefit Assurance
        F|15094|f15094|Consent to Disclose Tax Information
        F|15100|f15100|Adoption Taxpayer Identification Number (ATIN) Extension Request
        F|15101|f15101|Provide a Social Security Number (SSN) for Adoptive Child
        F|15103|f15103|Form 1040 Return Delinquency
        F|15104|f15104|Status of the Taxpayer Levy
        F|15105|f15105|No Breakdown of Liability By Abstract Number on Form 720
        F|15106|f15106|Request for Updated Taxpayer Information
        F|15107|f15107|Information Request for a Deceased Taxpayer
        F|15108|f15108|Correction to Your Federal Tax Deposit (FTD)
        F|15109|f15109|Request for Tax Deferment
        F|15110|f15110|Additional Child Tax Credit Worksheet
        F|15111|f15111|Earned Income Credit (EIC) Worksheet (CP 09)
        F|15112|f15112|Earned Income Credit Worksheet (CP 27)
        F|15114|f15114|Request Verification for Potential Discrepancy of Income, Deductions and/or Credits Claimed on BMF Income Tax Returns Matched to Payer Information Documents
        F|15115|f15115|Request for Missing Information on the Application for Enrollment or Renewal of Enrollment to Practice before the IRS
        F|15116|f15116|Information Sheet
        F|15118|f15118|Response to Notice CP562A
        F|15119|f15119|Response to Notice CP54
        F|15122|f15122|Notarized Centralized Authorization File (CAF) Information Verification
        F|15200|f15200|Certificate of Completion (Paid Preparer Due Diligence Training)
        F|15230|f15230|Senior Executive Service Candidate Development Program Endorsement
        F|15230-A|f15230a|Mobility Statement for the Senior Executive Service Candidate Development Program
        F|15230-B|f15230b|IRS Continuing Service Agreement (for Candidate Development Program Participants)
        F|15237|f15237|Administrative Damage Claim Under Sections 7426(h), 7432, 7433(a-d)
        F|15237-A|f15237a|Request for Section 7430 Recoverable Costs
        F|15247|f15247|Product Review Feedback for SPEC Products
        F|15250|f15250|Nonbank Trustee/Custodian Status Notification
        F|15254|f15254|Request for Section 754 Revocation
        F|15272|f15272|VITA/TCE Security Plan
        F|15288|f15288|Request to Revoke Partnership Election under IRC Section 6221(b) or Request to Revoke Election under 1101(g)(4)
        F|15293|f15293|Consent for Disclosure of Non-Tax IRS Records Protected under the Privacy Act
        F|15307|f15307|Post-Filing Disclosure for Specified Large Business Taxpayers
        F|15314|f15314|TE/GE Secure Messaging Taxpayer Agreement Authorization of Disclosure to Designated Users
        F|15315|f15315|Annual Certification for Multiemployer Defined Benefit Plans
        F|15320|f15320|Application for Security Summit Membership
        F|15344|f15344|Free Tax Preparation and Assistance for Your Employees!
        F|15345|f15345|Free Tax Preparation and Assistance for Your Members!
        F|15348|f15348|Filing Your Taxes Costs Less Than This
        F|15349|f15349|File Your Taxes Yourself For Free
        F|15358|f15358|Coronavirus Safety Protocols for VITA/TCE Site
        F|15373|f15373|VITA/TCE Free Tax Preparation Using Over the Phone Interpreter Services
        F|15397|f15397|Application for Extension of Time to Furnish Recipient Statements
        F|15398-A|f15398a|IRS Form Requirements
        F|15417|f15417|403(b) Plan - Eligibility and Participation Worksheet 1A - Determination of 403(b) Status
        F|15417-A|f15417a|403(b) Plan - Minimum Vesting Standards Worksheet 2B - Determination of 403(b)
        F|15417-B|f15417b|403(b) Plan - Miscellaneous Provisions Worksheet 4A - Determination of 403(b) Status
        F|15417-C|f15417c|403(b) Plan - Coverage and Nondiscrimination Requirements for Employer Contributions (Other than Matching Contributions) Worksheet 5B - Determination of 403(b) Status
        F|15417-D|f15417d|403(b) Plan - Plan Limitation on Contribution and Benefits Worksheet Number 6A - Determination of 403(b) Status
        F|15417-E|f15417e|403(b) Plan - Required Minimum Distributions Worksheet 9A - Determination of 403(b) Status
        F|15417-F|f15417f|403(b) Plan - Nondiscrimination Requirements for Matching Contributions and Employee After-Tax Contributions Worksheet 11A - Determination of 403(b) Status
        F|15417-G|f15417g|403(b) Plan - Elective Deferrals Worksheet 12A - Determination of 403(b) Status
        F|15417-H|f15417h|403(b) Plan - Distributions Worksheet 15 - Determination of 403(b) Status
        F|15417-I|f15417i|403(b) Plan - 403(b)(9) Retirement Income Accounts Worksheet 16 - Determination of 403(b) Status
        F|15426|f15426|IRS Governmental Liaison (GL) Data Exchange Request
        F|15434|f15434|Application for Second Employee Retention Credit (ERC) Voluntary Disclosure Program
        F|15503|f15503|Supporting Documentation Required for Certain Business Expenses Claimed on Form 1040, Schedule 1
        F|15504|f15504|Supporting Documents for Clean Vehicle Credits
        F|15601|f15601|Rural Partner Action Day Initiative
        F|15603|f15603|IRS Request for individual Access to Non-Tax Records Protected under the Privacy Act
        F|15620|f15620|Section 83(b) Election
        F|15621|f15621|Financial Institution Summons Attachment
        F|15644|f15644|Supplemental Group Ruling Information
        F|15658|f15658|SB/SE Secure Messaging Business Taxpayer Agreement and Authorization of Disclosure to Designated Users
        F|15662|f15662|Application for Private Letter Rulings
        F|15674|f15674|Consent to Disclose Tax Information
        F|15714|f15714|Advance Election to Participate Under Section 25F for 2027
        F|15721|f15721|Consent to Suspend the Period to Conduct a Church Tax Examination
        F|15722|f15722|Grant Program Office - Administrative Review
        F|15723|f15723|Administrative Review Preparation Checklist
        F|15725|f15725|Word Count Formula Worksheet
        F|172|f172|Net Operating Losses (NOLs) For Individuals, Estates, and Trusts
        F|2032|f2032|Contract Coverage Under Title II of the Social Security Act
        F|2063|f2063|U.S. Departing Alien Income Tax Statement
        F|2106|f2106|Employee Business Expenses
        F|2120|f2120|Multiple Support Declaration
        F|2159|f2159|Payroll Deduction Agreement
        F|2210|f2210|Underpayment of Estimated Tax by Individuals, Estates and Trusts
        F|2210-F|f2210f|Underpayment of Estimated Tax by Farmers and Fishers
        F|2220|f2220|Underpayment of Estimated Tax by Corporations
        F|2290|f2290|Heavy Highway Vehicle Use Tax Return
        F|23|f23|Application for Enrollment to Practice Before the Internal Revenue Service
        F|2350|f2350|Application for Extension of Time to File U.S. Income Tax Return
        F|2438|f2438|Undistributed Capital Gains Tax Return
        F|2439|f2439|Notice to Shareholder of Undistributed Long-Term Capital Gains
        F|2441|f2441|Child and Dependent Care Expenses
        F|2553|f2553|Election by a Small Business Corporation
        F|2555|f2555|Foreign Earned Income
        F|2587|f2587|Application for Special Enrollment Examination
        F|2624|f2624|Consent for Third Party Contact
        F|2678|f2678|Employer/Payer Appointment of Agent
        F|2848|f2848|Power of Attorney and Declaration of Representative
        F|3115|f3115|Application for Change in Accounting Method
        F|3468|f3468|Investment Credit
        F|3491|f3491|Consumer Cooperative Exemption Application
        F|3520|f3520|Annual Return To Report Transactions With Foreign Trusts and Receipt of Certain Foreign Gifts
        F|3520-A|f3520a|Annual Information Return of Foreign Trust With a U.S. Owner
        F|3800 (Schedule A)|f3800a|Transfer Election Statement
        F|3800|f3800|General Business Credit
        F|3881|f3881|ACH Vendor Miscellaneous Payment Enrollment
        F|3881-A|f3881a|ACH Vendor/Miscellaneous Payment Enrollment - HCTC
        F|3903|f3903|Moving Expenses
        F|3911|f3911|Taxpayer Statement Regarding Refund
        F|3921|f3921|Exercise of an Incentive Stock Option Under Section 422(b)
        F|3922|f3922|Transfer of Stock Acquired Through An Employee Stock Purchase Plan Under Section 423(c)
        F|4029|f4029|Application for Exemption From Social Security and Medicare Taxes and Waiver of Benefits
        F|4136 (Schedule A)|f4136sa|Business Activity Report for Credit for Federal Tax Paid on Fuels
        F|4136|f4136|Credit for Federal Tax Paid on Fuels
        F|4137|f4137|Social Security and Medicare Tax on Unreported Tip Income
        F|4219|f4219|Statement of Liability of Lender, Surety, or Other Person for Withholding Taxes
        F|4255|f4255|Certain Credit Recapture, Excessive Payments, and Penalties
        F|433-A (OIC)|f433aoi|Collection Information Statement for Wage Earners and Self-Employed Individuals
        F|433-A|f433a|Collection Information Statement for Wage Earners and Self-Employed Individuals
        F|433-B (OIC)|f433boi|Collection Information Statement for Businesses
        F|433-B|f433b|Collection Information Statement for Businesses
        F|433-D|f433d|Installment Agreement
        F|433-F|f433f|Collection Information Statement
        F|433-H|f433h|Installment Agreement Request and Collection Information Statement
        F|434|f434|International Collection Information Statement for Wage Earners and Self-Employed Individuals
        F|4361|f4361|Application for Exemption From Self-Employment Tax for Use By Ministers, Members of Religious Orders and Christian Science Practitioners
        F|4421|f4421|Declarations - Executor's Commissioner's and Attorney's Fees
        F|4422|f4422|Application for Certificate Discharging Property Subject To Estate Tax Lien
        F|4423|f4423|Application for Filing Affordable Care Act (ACA) Information Returns
        F|4461|f4461|Application for Approval of Master or Prototype or Volume Submitter Defined Contribution Plans
        F|4461-A|f4461a|Application for Approval of Master or Prototype or Volume Submitter Defined Benefit Plan
        F|4461-B|f4461b|Application for Approval of Master or Prototype or Volume Submitter Plans
        F|4461-C|f4461c|Application for Approval of Standardized or Nonstandardized 403(b) Pre-Approved Plan
        F|4466|f4466|Corporation Application for Quick Refund of Overpayment of Estimated Tax
        F|4506|f4506|Request for Copy of Tax Return
        F|4506-A|f4506a|Request for a Copy of Exempt or Political Organization IRS Form
        F|4506-B|f4506b|Request for a Copy of Exempt Organization IRS Application or Letter
        F|4506-C|f4506c|IVES Request for Transcript of Tax Return
        F|4506-F|f4506f|Identity Theft Victims Request for Copy of Fraudulent Tax Return
        F|4506-T|f4506t|Request for Transcript of Tax Return
        F|4506-T-EZ|f4506tez|Short Form Request for Individual Tax Return Transcript
        F|4547|f4547|Trump Account Election(s)
        F|4562|f4562|Depreciation and Amortization (Including Information on Listed Property)
        F|4563|f4563|Exclusion of Income for Bona Fide Residents of American Samoa
        F|461|f461|Limitation on Business Losses
        F|4626 (Schedule A)|f4626sa|Pro-Rata Share of Adjusted Net Income or Loss of CFCs Described in Section 56A(c)(3)
        F|4626|f4626|Alternative Minimum Tax - Corporations
        F|4669|f4669|Statement of Payments Received
        F|4670|f4670|Request for Relief of Payment of Certain Withholding Taxes
        F|4684|f4684|Casualties and Thefts
        F|4720|f4720|Return of Certain Excise Taxes Under Chapters 41 and 42 of the Internal Revenue Code
        F|4768|f4768|Application for Extension of Time To File a Return and/or Pay U.S. Estate (and Generation-Skipping Transfer) Taxes
        F|4797|f4797|Sales of Business Property
        F|4808|f4808|Computation of Credit for Gift Tax
        F|4810|f4810|Request for Prompt Assessment Under Internal Revenue Code Section 6501(d)
        F|4835|f4835|Farm Rental Income and Expenses
        F|4852|f4852|Substitute for Form W-2, Wage and Tax Statement, or Form 1099-R, Distributions From Pensions, Annuities, Retirement or Profit-Sharing Plans, IRAs, Insurance Contracts, etc.
        F|4868|f4868|Application for Automatic Extension of Time to File U.S. Individual Income Tax Return
        F|4876-A|f4876a|Election to Be Treated as an Interest Charge DISC
        F|4952|f4952|Investment Interest Expense Deduction
        F|4970|f4970|Tax on Accumulation Distribution of Trusts
        F|4972|f4972|Tax on Lump-Sum Distributions
        F|4977|f4977|Schedule of Tax Liability
        F|5074|f5074|Allocation of Individual Income Tax to Guam or the Commonwealth of the Northern Mariana Islands.
        F|5129|f5129|Questionnaire-Filing Status, Exemptions, and Standard Deduction
        F|5213|f5213|Election to Postpone Determination As To Whether the Presumption Applies That an Activity is Engaged in for Profit
        F|5227|f5227|Split-Interest Trust Information Return
        F|5300|f5300|Application for Determination for Employee Benefit Plan
        F|5304-SIMPLE|f5304sim|Savings Incentive Match Plan for Employees of Small Employers (SIMPLE) - Not for Use With a Designated Financial Institution
        F|5305|f5305|Traditional Individual Retirement Trust Account
        F|5305-A|f5305a|Traditional Individual Retirement Custodial Account
        F|5305-A-SEP|f5305ase|Salary Reduction and Other Elective Simplified Employee Pension - Individual Retirement Accounts Contribution Agreement
        F|5305-B|f5305b|Health Savings Trust Account
        F|5305-C|f5305c|Health Savings Custodial Account
        F|5305-E|f5305e|Coverdell Education Savings Trust Account (Under section 530 of the Internal Revenue Code)
        F|5305-EA|f5305ea|Coverdell Education Savings Custodial Account (Under section 530 of the Internal Revenue Code)
        F|5305-R|f5305r|Roth Individual Retirement Trust Account
        F|5305-RA|f5305ra|Roth Individual Retirement Custodial Account
        F|5305-RB|f5305rb|Roth Individual Retirement Annuity Endorsement
        F|5305-S|f5305s|SIMPLE Individual Retirement Trust Account
        F|5305-SA|f5305sa|SIMPLE Individual Retirement Custodial Account
        F|5305-SEP|f5305sep|Simplified Employee Pension - Individual Retirement Accounts Contribution Agreement
        F|5305-SIMPLE|f5305sim|Savings Incentive Match Plan for Employees of Small Employers (SIMPLE) - for Use With a Designated Financial Institution
        F|5306|f5306|Application for Approval of Prototype or Employer Sponsored Individual Retirement Arrangement (IRA)
        F|5306-A|f5306a|Application for Approval of Prototype Simplified Employee Pension (SEP) or Savings Incentive Match Plan for Employees of Small Employers (SIMPLE IRA Plan)
        F|5307|f5307|Application for Determination for Adopters of Modified Volume Submitter Plans (Info Copy Only)
        F|5308|f5308|Request for Change in Plan/Trust Year
        F|5309|f5309|Application for Determination of Employee Stock Ownership Plan
        F|5310|f5310|Application for Determination Upon Termination (Info Copy Only)
        F|5310-A|f5310a|Notice of Plan Merger or Consolidation, Spinoff, or Transfer of Plan Assets or Liabilities; Notice of Qualified Separate Lines of Business
        F|5316|f5316|Application for Group or Pooled Trust Ruling
        F|5329|f5329|Additional Taxes on Qualified Plans (Including IRAs) and Other Tax-Favored Accounts
        F|5330|f5330|Return of Excise Taxes Related to Employee Benefit Plans
        F|5405|f5405|Repayment of the First-Time Homebuyer Credit
        F|5434|f5434|Joint Board for the Enrollment of Actuaries - Application for Enrollment
        F|5434-A|f5434a|Joint Board for the Enrollment of Actuaries - Application for Renewal of Enrollment
        F|5452|f5452|Corporate Report of Nondividend Distributions
        F|5471 (Schedule E)|f5471se|Income, War Profits, and Excess Profits Taxes Paid or Accrued
        F|5471 (Schedule G-1)|f5471sg1|Cost Sharing Arrangement
        F|5471 (Schedule H)|f5471sh|Current Earnings and Profits
        F|5471 (Schedule H-1)|f5471sh1|Pro Rata Share of CFC Adjusted Net Income Loss for Corporate Alternative Minimum Tax
        F|5471 (Schedule I-1)|f5471si1|Information for Net Controlled Foreign Corporation (CFC) Tested Income
        F|5471 (Schedule J)|f5471sj|Accumulated Earnings and Profits (E&P) of Foreign Corporation
        F|5471 (Schedule M)|f5471sm|Transactions Between Controlled Foreign Corporation and Shareholders or Other Related Persons
        F|5471 (Schedule O)|f5471so|Organization or Reorganization of Foreign Corporation, and Acquisitions and Dispositions of Its Stock
        F|5471 (Schedule P)|f5471sp|Previously Taxed Earnings and Profits of the U.S. Person With Respect to the Foreign Corporation
        F|5471 (Schedule Q)|f5471sq|CFC/FCFC Income by CFC/FCFC Income Groups
        F|5471 (Schedule R)|f5471sr|Distributions From a Foreign Corporation
        F|5471|f5471|Information Return of U.S. Persons With Respect to Certain Foreign Corporations
        F|5472|f5472|Information Return of a 25% Foreign-Owned U.S. Corporation or a Foreign Corporation Engaged In a U.S. Trade or Business (Under Sections 6038A and 6038C of the Internal Revenue Code)
        F|5495|f5495|Request for Discharge from Personal Liability Under Internal Revenue Code Section 2204 or 6905
        F|5498|f5498|IRA Contribution Information
        F|5498-ESA|f5498e|Coverdell ESA Contribution Information
        F|5498-QA|f5498qa|ABLE Account Contribution Information
        F|5498-SA|f5498sa|HSA, Archer MSA, or Medicare Advantage MSA Information
        F|5500-EZ|f5500ez|Annual Return of A One-Participant (Owners/Partners and Their Spouses) Retirement Plan or A Foreign Plan
        F|5558|f5558|Application for Extension of Time to File Certain Employee Plan Returns
        F|5578|f5578|Annual Certification of Racial Nondiscrimination for a Private School Exempt From Federal Income Tax
        F|56|f56|Notice Concerning Fiduciary Relationship
        F|56-F|f56f|Notice Concerning Fiduciary Relationship of Financial Institution
        F|5646|f5646|Claim for Damage, Injury, or Death
        F|5695|f5695|Carryforward of Residential Energy Credit
        F|5713 (Schedule A)|f5713sa|International Boycott Factor (Section 999(c)(1))
        F|5713 (Schedule B)|f5713sb|Specifically Attributable Taxes and Income (Section 999(c)(2))
        F|5713 (Schedule C)|f5713sc|Tax Effect of the International Boycott Provisions
        F|5713|f5713|International Boycott Report
        F|5735|f5735|American Samoa Economic Development Credit
        F|5754|f5754|Statement by Person(s) Receiving Gambling Winnings
        F|5768|f5768|Election/Revocation of Election By an Eligible Section 501(c)(3) Organization to Make Expenditures To Influence Legislation
        F|5884|f5884|Work Opportunity Credit
        F|5884-A|f5884a|Employee Retention Credit
        F|5884-C|f5884c|Work Opportunity Credit for Qualified Tax-Exempt Organizations Hiring Qualified Veterans
        F|5884-D|f5884d|Employee Retention Credit for Certain Tax-Exempt Organizations Affected by Qualified Disasters
        F|6069|f6069|Return of Certain Excise Taxes on Mine Operators, Black Lung Trusts, and Other Persons Under Sections 4951, 4952, and 4953
        F|6088|f6088|Distributable Benefits From Employee Pension Benefit Plans
        F|6112|f6112|Order for Prior Year Tax Products
        F|6118|f6118|Claim for Refund of Income Tax Return Preparer and Promoter Penalties
        F|6197|f6197|Gas Guzzler Tax
        F|6198|f6198|At-Risk Limitations
        F|6251|f6251|Alternative Minimum Tax - Individuals
        F|6252|f6252|Installment Sale Income
        F|637|f637|Application for Registration (For Certain Excise Tax Activities)
        F|6478|f6478|Biofuel Producer Credit
        F|6497|f6497|Information Return of Nontaxable Energy Grants or Subsidized Energy Financing
        F|6524|f6524|Chief Counsel Application Honors/Summer
        F|656|f656|Offer in Compromise
        F|656-B|f656b|Offer in Compromise (Booklet)
        F|656-L|f656l|Offer in Compromise Doubt as to Liability (DATL)
        F|656-PPV|f656ppv|Offer in Compromise - Periodic Payment Voucher
        F|6627|f6627|Environmental Taxes
        F|6729|f6729|QSS Site Review Sheet
        F|6729-C|f6729c|VITA/TCE Return Review Sheet
        F|6729-D|f6729d|VITA/TCE Site Review Sheet
        F|673|f673|Statement for Claiming Exemption from Withholding on Foreign Earned Income Eligible for the Exclusion(s) Provided by Section 911
        F|6744|f6744|VITA/TCE Volunteer Assistor's Test/Retest
        F|6765|f6765|Credit for Increasing Research Activities
        F|6781|f6781|Gains and Losses from Section 1256 Contracts and Straddles
        F|7004|f7004|Application for Automatic Extension of Time To File Certain Business Income Tax, Information, and Other Returns
        F|7036|f7036|Election under Section 1101(g)(4) of the Bipartisan Budget Act of 2015
        F|706 (Schedule A)|f706sa|Real Estate
        F|706 (Schedule B)|f706sb|Stocks and Bonds
        F|706 (Schedule C)|f706sc|Mortgages, Notes, and Cash
        F|706 (Schedule D)|f706sd|Insurance on the Decedent's Life
        F|706 (Schedule E)|f706se|Jointly Owned Property
        F|706 (Schedule F)|f706sf|Other Miscellaneous Property Not Reportable Under Any Other Schedule
        F|706 (Schedule G)|f706sg|Transfers During the Decedent's Lifetime
        F|706 (Schedule H)|f706sh|Powers of Appointment
        F|706 (Schedule I)|f706si|Annuities
        F|706 (Schedule J)|f706sj|Funeral Expenses and Expenses Incurred In Administering Property Subject to Claims
        F|706 (Schedule K)|f706sk|Debts, Mortgages, and Liens
        F|706 (Schedule L)|f706sl|Net Losses During Administration and Expenses Incurred In Administering Property Not Subject to Claims
        F|706 (Schedule M)|f706sm|Bequests, etc., to Surviving Spouse
        F|706 (Schedule O)|f706so|Charitable, Public, and Similar Gifts and Bequests
        F|706 (Schedule P)|f706scp|Credit for Certain Foreign Taxes
        F|706 (Schedule PC)|f706spc|Protective Claim for Refund
        F|706 (Schedule Q)|f706sq|Credit for Tax on Prior Transfers
        F|706 (Schedule R)|f706sr|Generation-Skipping Transfer Tax
        F|706 (Schedule R-1)|f706sr1|Generating-Skipping Transfer Tax
        F|706 (Schedule T)|f706st|Section 2032A Property Valuation
        F|706 (Schedule U)|f706su|Qualified Conservation Easement Exclusion
        F|706 (Schedule W)|f706sw|Continuation Schedule for Form 706 Schedules
        F|706|f706|United States Estate (and Generation-Skipping Transfer) Tax Return
        F|706-A|f706a|United States Additional Estate Tax Return
        F|706-CE|f706ce|Certification of Payment of Foreign Death Tax
        F|706-GSD|f706gsd|Generation-Skipping Transfer Tax Return for Distributions
        F|706-GSDN|f706gsd1|Generation-Skipping Trust Distribution Notification
        F|706-GST|f706gst|Generation-Skipping Transfer Tax Return For Terminations
        F|706-NA|f706na|United States Estate (and Generation-Skipping Transfer) Tax Return Estate of Nonresident Not a Citizen of the United States
        F|706-QDT|f706qdt|U.S. Estate Tax Return for Qualified Domestic Trusts
        F|708|f708|United States Return of Tax for Gifts and Bequests Received from Covered Expatriates
        F|709|f709|United States Gift (and Generation - Skipping Transfer) Tax Return
        F|709-NA|f709na|United States Gift (and Generation-Skipping Transfer) Tax Return of Nonresident Not a Citizen of the United States
        F|712|f712|Life Insurance Statement
        F|720|f720|Quarterly Federal Excise Tax Return
        F|720-CS|f720cs|Carrier Summary Report
        F|720-TO|f720to|Terminal Operator Report
        F|720-X|f720x|Amended Quarterly Federal Excise Tax Return
        F|7200|f7200|Advance Payment of Employer Credits Due to COVID-19
        F|7203|f7203|S Corporation Shareholder Stock and Debt Basis Limitations
        F|7204|f7204|Consent To Extend the Time To Assess Tax Related To Contested Foreign Income TaxesÂProvisional Foreign Tax Credit Agreement
        F|7205|f7205|Energy Efficient Commercial Buildings Deduction
        F|7206|f7206|Self-Employed Health Insurance Deduction
        F|7207|f7207|Advanced Manufacturing Production Credit
        F|7208|f7208|Excise Tax on Repurchase of Corporate Stock
        F|7210|f7210|Clean Hydrogen Production Credit
        F|7211|f7211|Clean Electricity Production Credit
        F|7213|f7213|Nuclear Power Production Credit
        F|7217|f7217|Partner's Report of Property Distributed by a Partnership
        F|7218|f7218|Clean Fuel Production Credit
        F|7220|f7220|Prevailing Wage and Apprenticeship (PWA) Verification and Corrections
        F|730|f730|Monthly Tax Return for Wagers
        F|8023|f8023|Elections Under Section 338 for Corporations Making Qualified Stock Purchases
        F|8027|f8027|Employer's Annual Information Return of Tip Income and Allocated Tips
        F|8027-T|f8027t|Transmittal of Employer's Annual Information Return of Tip Income and Allocated Tips
        F|8038|f8038|Information Return for Tax-Exempt Private Activity Bond Issues
        F|8038-B|f8038b|Information Return for Build America Bonds and Recovery Zone Economic Development Bonds
        F|8038-CP (Schedule A)|f8038cpa|Specified Tax Credit Bonds Interest Limit Computation
        F|8038-CP|f8038cp|Return for Credit Payments to Issuers of Qualified Bonds
        F|8038-G|f8038g|Information Return for Tax-Exempt Governmental Obligations
        F|8038-GC|f8038gc|Information Return for Small Tax-Exempt Governmental Bond Issues, Leases, and Installment Sales
        F|8038-R|f8038r|Request for Recovery of Overpayments Under Arbitrage Rebate Provisions
        F|8038-T|f8038t|Arbitrage Rebate, Yield Reduction and Penalty in Lieu of Arbitrage Rebate
        F|8038-TC|f8038tc|Information Return for Tax Credit Bonds and Specified Tax Credit Bonds
        F|8050|f8050|Direct Deposit of Tax Exempt or Government Entity Tax Refund
        F|8082|f8082|Notice of Inconsistent Treatment or Administrative Adjustment Request (AAR)
        F|8233|f8233|Exemption From Withholding on Compensation for Independent (and Certain Dependent) Personal Services of a Nonresident Alien Individual
        F|8274|f8274|Certification by Churches and Qualified Church-Controlled Organizations Electing Exemption From Employer Social Security and Medicare Taxes
        F|8275|f8275|Disclosure Statement
        F|8275-R|f8275r|Regulation Disclosure Statement
        F|8281|f8281|Information Return for Publicly Offered Original Issue Discount Instruments
        F|8282|f8282|Donee Information Return (Sale, Exchange or Other Disposition of Donated Property)
        F|8283|f8283|Noncash Charitable Contributions
        F|8283-V|f8283v|Payment Voucher for Filing Fee Under Section 170(f)(13)
        F|8288|f8288|U.S. Withholding Tax Return for Certain Dispositions by Foreign Persons
        F|8288-A|f8288a|Statement of Withholding on Dispositions by Foreign Persons of U.S. Real Property Interests
        F|8288-B|f8288b|Application for Withholding Certificate for Dispositions by Foreign Persons of U.S. Real Property Interests
        F|8288-C|f8288c|Statement of Withholding Under Section 1446(f)(4) on Dispositions by Foreign Persons of Partnership Interests
        F|8300|f8300|Report of Cash Payments Over $10,000 Received In a Trade or Business
        F|8302|f8302|Direct Deposit of Tax Refund of $1 Million or More
        F|8308|f8308|Report of a Sale or Exchange of Certain Partnership Interests
        F|8316|f8316|Information Regarding Request for Refund of Social Security Tax Erroneously Withheld on Wages Received by a Nonresident Alien on an F, J, or M Type Visa
        F|8328|f8328|Carryforward Election of Unused Private Activity Bond Volume Cap
        F|8329|f8329|Lender's Information Return for Mortgage Credit Certificates (MCCs)
        F|8330|f8330|Issuer's Quarterly Information Return for Mortgage Credit Certificates (MCCs)
        F|8332|f8332|Release/Revocation of Release of Claim to Exemption for Child by Custodial Parent
        F|8379|f8379|Injured Spouse Allocation
        F|8396|f8396|Mortgage Interest Credit
        F|8404|f8404|Interest Charge on DISC-Related Deferred Tax Liability
        F|843|f843|Claim for Refund and Request for Abatement
        F|8453|f8453|U.S. Individual Income Tax Transmittal for an IRS e-file Return
        F|8453-CORP|f8453crp|E-file Declaration for Corporations
        F|8453-EG|f8453eg|E-file Declaration for Forms 709, 709-NA, 706, 706-A, 706-GSD, 706-GST, 706-NA, 706-QDT, and 708
        F|8453-EMP|f8453emp|Employment Tax Declaration for an IRS e-file Return
        F|8453-EX|f8453ex|Excise Tax Declaration for an IRS e-file Return
        F|8453-FE|f8453fe|U.S. Estate or Trust Declaration for an IRS e-file Return
        F|8453-PE|f8453pe|E-file Declaration for Form 1065
        F|8453-R|f8453r|Electronic Filing Declaration for Form 8963
        F|8453-S|f8453s|U.S. S Corporation Income Tax Declaration for an IRS e-file Return
        F|8453-TE|f8453te|Tax Exempt Entity Declaration and Signature for E-file
        F|8453-TR|f8453tr|E-File Declaration or Authorization for Form 1045/1139
        F|8453-WH|f8453wh|Electronic Filing Declaration for Form 1042
        F|8453-X|f8453x|Political Organization Declaration for Electronic Filing of Notice of Section 527 Status
        F|8498|f8498|Continuing Education Provider Application and Request for Provider Number
        F|8508|f8508|Application for a Waiver from Electronic Filing of Information Returns
        F|8508-I|f8508i|Request for Waiver From Filing Information Returns Electronically
        F|851|f851|Affiliations Schedule
        F|8546|f8546|Claim for Reimbursement of Bank Charges
        F|8554|f8554|Application for Renewal of Enrollment to Practice Before the Internal Revenue Service
        F|8554-EP|f8554ep|Application for Renewal of Enrollment to Practice Before the Internal Revenue Service as an Enrolled Retirement Plan Agent (ERPA)
        F|8582|f8582|Passive Activity Loss Limitations
        F|8582-CR|f8582cr|Passive Activity Credit Limitations
        F|8586|f8586|Low-Income Housing Credit
        F|8594|f8594|Asset Acquisition Statement Under Section 1060
        F|8596|f8596|Information Return for Federal Contracts
        F|8596-A|f8596a|Quarterly Transmittal of Information Returns for Federal Contracts
        F|8606|f8606|Nondeductible IRAs
        F|8609|f8609|Low-Income Housing Credit Allocation and Certification
        F|8609-A|f8609a|Annual Statement for Low-Income Housing Credit
        F|8610 (Schedule A)|f8610sa|Carryover Allocation of Low-Income Housing Credit
        F|8610|f8610|Annual Low-Income Housing Credit Agencies Report
        F|8611|f8611|Recapture of Low-Income Housing Credit
        F|8612|f8612|Return of Excise Tax on Undistributed Income of Real Estate Investment Trusts
        F|8613|f8613|Return of Excise Tax on Undistributed Income of Regulated Investment Companies
        F|8615|f8615|Tax for Certain Children Who Have Unearned Income
        F|8621|f8621|Information Return by a Shareholder of a Passive Foreign Investment Company or Qualified Electing Fund
        F|8621-A|f8621a|Return by a Shareholder Making Certain Late Elections To End Treatment as a Passive Foreign Investment Company
        F|8653|f8653|Tax Counseling for the Elderly Program Application Plan
        F|8654|f8654|Tax Counseling for the Elderly Semi-Annual / Annual Program Report
        F|8655|f8655|Reporting Agent Authorization
        F|8689|f8689|Allocation of Individual Income Tax to the U.S. Virgin Islands
        F|8691|f8691|Internal Revenue Service Memorandum Refund Pursuant To: Settlement/Government Concession
        F|8697|f8697|Interest Computation Under the Look-Back Method for Completed Long-Term Contracts
        F|8703|f8703|Annual Certification of a Residential Rental Project
        F|8716|f8716|Election to Have a Tax Year Other Than a Required Tax Year
        F|8717|f8717|User Fee for Employee Plan Determination Letter Request
        F|8717-A|f8717a|User Fee for Employee Plan Opinion Letter Request
        F|8718|f8718|User Fee for Exempt Organization Determination Letter Request
        F|872-B|f872b|Consent to Extend Time to Assess Miscellaneous Excise Taxes
        F|8725|f8725|Excise Tax on Greenmail
        F|8752|f8752|Required Payments or Refund Under Section 7519
        F|8796-A|f8796a|Request for Return/Information (Federal/State Tax Exchange Program - State and Local Government Use Only)
        F|8801|f8801|Credit For Prior Year Minimum Tax--Individuals, Estates, and Trusts
        F|8802|f8802|Application for United States Residency Certification
        F|8804 (Schedule A)|f8804sa|Penalty for Underpayment of Estimated Section 1446 Tax by Partnerships
        F|8804|f8804|Annual Return for Partnership Withholding Tax (Section 1446)
        F|8804-C|f8804c|Certificate of Partner-Level Items to Reduce Section 1446 Withholding
        F|8804-W|f8804w|Installment Payments of Section 1446 Tax for Partnerships
        F|8805|f8805|Foreign Partner's Information Statement of Section 1446 Withholding Tax
        F|8806|f8806|Information Return for Acquisition of Control or Substantial Change in Capital Structure
        F|8809|f8809|Application for Extension of Time to File Information Returns
        F|8809-EX|f8809ex|Request for Extension of Time To File an ExSTARS Information Return (For Form 720TO or Form 720CS)
        F|8809-I|f8809i|Application for Extension of Time to File FATCA Form 8966
        F|8810|f8810|Corporate Passive Activity Loss and Credit Limitations
        F|8811|f8811|Information Return for Real Estate Mortgage Investment Conduits (REMICs) and Issuers of Collateralized Debt Obligations
        F|8813|f8813|Partnership Withholding Tax Payment Voucher (Section 1446)
        F|8814|f8814|Parents' Election To Report Child's Interest and Dividends
        F|8815|f8815|Exclusion of Interest From Series EE and I U.S. Savings Bonds Issued After 1989
        F|8818|f8818|Optional Form To Record Redemption of Series EE and I U.S. Savings Bonds Issued After 1989
        F|8819|f8819|Dollar Election Under Section 985
        F|8820|f8820|Orphan Drug Credit
        F|8821|f8821|Tax Information Authorization
        F|8821-A|f8821a|IRS Disclosure Authorization for Victims of Identity Theft
        F|8822|f8822|Change of Address
        F|8822-B|f8822b|Change of Address or Responsible Party - Business
        F|8823|f8823|Low-Income Housing Credit Agencies Report of Noncompliance or Building Disposition
        F|8824|f8824|Like-Kind Exchanges
        F|8825 (Schedule A)|f8825sa|Rental Real Estate Other Deductions
        F|8825|f8825|Rental Real Estate Income and Expenses of a Partnership or an S Corporation
        F|8826|f8826|Disabled Access Credit
        F|8827|f8827|Credit For Prior Year Minimum Tax - Corporations
        F|8828|f8828|Recapture of Federal Mortgage Subsidy
        F|8829|f8829|Expenses for Business Use of Your Home
        F|8830|f8830|Enhanced Oil Recovery Credit
        F|8831|f8831|Excise Taxes on Excess Inclusions of REMIC Residual Interests
        F|8832|f8832|Entity Classification Election
        F|8833|f8833|Treaty-Based Return Position Disclosure Under Section 6114 or 7701(b)
        F|8834|f8834|Qualified Electric Vehicle Credit
        F|8835|f8835|Renewable Electricity Production Credit
        F|8838|f8838|Consent to Extend the Time to Assess Tax Under Section 367 - Gain Recognition Agreement
        F|8838-P|f8838p|Consent to Extend the Time to Assess Tax Pursuant to the Gain Deferral Method (Section 721(c))
        F|8839|f8839|Qualified Adoption Expenses
        F|8840|f8840|Closer Connection Exception Statement for Aliens
        F|8842|f8842|Election to Use Different Annualization Periods for Corporation Estimated Tax
        F|8843|f8843|Statement for Exempt Individuals and Individuals with a Medical Condition
        F|8844|f8844|Empowerment Zone Employment Credit
        F|8846|f8846|Credit for Employer Social Security and Medicare Taxes Paid on Certain Employee Tips
        F|8848|f8848|Consent to Extend the Time to Assess the Branch Profits Tax Under Regulations Sections 1.884-2T(a) and (c)
        F|8849 (Schedule 1)|f8849s1|Nontaxable Use of Fuels
        F|8849 (Schedule 2)|f8849s2|Sales by Registered Ultimate Vendors
        F|8849 (Schedule 3)|f8849s3|Certain Fuel Mixtures and the Alternative Fuel Credit
        F|8849 (Schedule 5)|f8849s5|Section 4081(e) and 6435 Claims
        F|8849 (Schedule 6)|f8849s6|Other Claims
        F|8849 (Schedule 8)|f8849s8|Registered Credit Card Issuers
        F|8849|f8849|Claim for Refund of Excise Taxes
        F|8851|f8851|Summary of Archer MSAs
        F|8853|f8853|Archer MSAs and Long-Term Care Insurance Contracts
        F|8854|f8854|Initial and Annual Expatriation Information Statement
        F|8855|f8855|Election to Treat a Qualified Revocable Trust as Part of an Estate
        F|8857|f8857|Request for Innocent Spouse Relief
        F|8858 (Schedule M)|f8858sm|Transactions Between Foreign Disregarded Entity (FDE) or Foreign Branch (FB) and the Filer or Other Related Entities
        F|8858|f8858|Information Return of U.S. Persons With Respect to Foreign Disregarded Entities (FDEs) and Foreign Branches (FBs)
        F|8859|f8859|Carryforward of the District of Columbia First-Time Homebuyer Credit
        F|886-H-AOC|f886haoc|Supporting Documents to Prove American Opportunity Credit
        F|886-H-DEP|f886hdep|Supporting Documents for Dependency Exemptions
        F|886-H-EIC|f886he|Documents You Need to Send to Claim the Earned Income Credit on the Basis of a Qualifying Child or Children
        F|886-H-HOH|f886hh|Supporting Documents to Prove Head of Household Filing Status
        F|886-L|f886l|Supporting Documents
        F|8862|f8862|Information To Claim Certain Credits After Disallowance
        F|8863|f8863|Education Credits (American Opportunity and Lifetime Learning Credits)
        F|8864|f8864|Biodiesel, Renewable Diesel, or Sustainable Aviation Fuels Credit
        F|8865 (Schedule G)|f8865sg|Statement of Application of the Gain Deferral Method Under Section 721(c)
        F|8865 (Schedule H)|f8865sh|Acceleration Events and Exceptions Reporting Relating to Gain Deferral Method Under Section 721(c)
        F|8865 (Schedule K-1)|f8865sk1|Partner's Share of Income, Deductions, Credits, etc.
        F|8865 (Schedule K-2)|f8865sk2|Partners' Distributive Share Items - International
        F|8865 (Schedule K-3)|f8865sk3|Partner's Share of Income, Deductions, Credits, etc.-International
        F|8865 (Schedule O)|f8865so|Transfer of Property to a Foreign Partnership (under section 6038B)
        F|8865 (Schedule P)|f8865sp|Acquisitions, Dispositions, and Changes of Interests in a Foreign Partnership (Under Section 6046A)
        F|8865|f8865|Return of U.S. Persons With Respect to Certain Foreign Partnerships
        F|8866|f8866|Interest Computation Under the Look-Back Method for Property Depreciated Under the Income Forecast Method
        F|8867|f8867|Paid Preparer's Due Diligence Checklist
        F|8868|f8868|Application for Extension of Time to File an Exempt Organization Return or Excise Taxes Related to Employee Benefit Plans
        F|8869|f8869|Qualified Subchapter S Subsidiary Election
        F|8870|f8870|Information Return for Transfers Associated With Certain Personal Benefit Contracts
        F|8872|f8872|Political Organization Report of Contributions and Expenditures
        F|8873|f8873|Extraterritorial Income Exclusion
        F|8874|f8874|New Markets Credit
        F|8874-A|f8874a|Notice of Qualified Equity Investment for New Markets Credit
        F|8874-B|f8874b|Notice of Recapture Event for New Markets Credit
        F|8875|f8875|Taxable REIT Subsidiary Election
        F|8876|f8876|Excise Tax on Structured Settlement Factoring Transactions
        F|8878|f8878|IRS e-file Signature Authorization for Form 4868 or Form 2350
        F|8878-A|f8878a|IRS e-file Electronic Funds Withdrawal Authorization for Form 7004
        F|8879|f8879|IRS e-file Signature Authorization
        F|8879-C|f8879c|IRS e-file Signature Authorization for Form 1120
        F|8879-CORP|f8879crp|E-file Authorization for Corporations
        F|8879-EG|f8879eg|E-file Authorization for Forms 709, 709-NA, 706, 706-A, 706-GSD, 706-GST, 706-NA, 706-QDT, and 708
        F|8879-EMP|f8879emp|IRS e-file Signature Authorization for Forms 940, 940 (PR), 941, 941 (PR), 941-SS, 943, 943 (PR), 944, and 945
        F|8879-EX|f8879ex|IRS e-file Signature Authorization for Forms 720, 2290, and 8849
        F|8879-F|f8879f|IRS e-file Signature Authorization for Form 1041
        F|8879-PE|f8879pe|E-file Authorization for Form 1065
        F|8879-S|f8879s|IRS e-file Signature Authorization for Form 1120-S
        F|8879-TA|f8879ta|IRS e-file Signature Authorization for Form 4547, Trump Account Election(s)
        F|8879-TE|f8879te|IRS E-file Signature Authorization for a Tax-Exempt Entity
        F|8879-WH|f8879wh|IRS e-file Signature Authorization for Form 1042
        F|8880|f8880|Credit for Qualified Retirement Savings Contributions
        F|8881|f8881|Credits for Small Employer Pension Plan Startup Costs, Contributions, Auto-Enrollment, and Military Spouse Participation
        F|8882|f8882|Employer-Provided Childcare Credit
        F|8883|f8883|Asset Allocation Statement Under Section 338
        F|8885|f8885|Health Coverage Tax Credit
        F|8886|f8886|Reportable Transaction Disclosure Statement
        F|8886-T|f8886t|Disclosure by Tax Exempt Entity Regarding Prohibited Tax Shelter Transaction
        F|8888|f8888|Allocation of Refund
        F|8889|f8889|Health Savings Accounts (HSAs)
        F|8892|f8892|Application for Automatic Extension of Time To File Form 709 or Form 709-NA and/or Payment of Gift/Generation-Skipping Transfer Tax
        F|8896|f8896|Low Sulfur Diesel Fuel Production Credit
        F|8898|f8898|Statement for Individuals Who Begin or End Bona Fide Residence in a U.S. Territory
        F|8899|f8899|Notification of Income from Donated Intellectual Property
        F|8900|f8900|Qualified Railroad Track Maintenance Credit
        F|8902|f8902|Alternative Tax on Qualifying Shipping Activities
        F|8903|f8903|Domestic Production Activities Deduction
        F|8904|f8904|Credit for Oil and Gas Production from Marginal Wells
        F|8905|f8905|Certification of Intent to Adopt a Pre-Approved Plan
        F|8906|f8906|Distilled Spirits Credit
        F|8908|f8908|Energy Efficient Home Credit
        F|8911 (Schedule A)|f8911sa|Alternative Fuel Vehicle Refueling Property
        F|8911|f8911|Alternative Fuel Vehicle Refueling Property Credit
        F|8912|f8912|Credit to Holders of Tax Credit Bonds
        F|8915-B|f8915b|Qualified 2017 Disaster Retirement Plan Distributions and Repayments
        F|8915-D|f8915d|Qualified 2019 Disaster Retirement Plan Distributions and Repayments
        F|8915-F|f8915f|Qualified Disaster Retirement Plan Distributions and Repayments
        F|8916|f8916|Reconciliation of Schedule M-3 Taxable Income with Tax Return Taxable Income for Mixed Groups
        F|8916-A|f8916a|Supplemental Attachment to Schedule M-3
        F|8917|f8917|Tuition and Fees Deduction
        F|8918|f8918|Material Advisor Disclosure Statement
        F|8919|f8919|Uncollected Social Security and Medicare Tax on Wages
        F|8922|f8922|Third-Party Sick Pay Recap
        F|8924|f8924|Excise Tax on Certain Transfers of Qualifying Geothermal or Mineral Interests
        F|8925|f8925|Report of Employer-Owned Life Insurance Contracts
        F|8927|f8927|Determination Under Section 860(e)(4) by a Qualified Investment Entity
        F|8928|f8928|Return of Certain Excise Taxes Under Chapter 43 of the Internal Revenue Code
        F|8932|f8932|Credit for Employer Differential Wage Payments
        F|8933 (Schedule A)|f8933sa|Disposal or Enhanced Oil Recovery Owner Certification
        F|8933 (Schedule B)|f8933sb|Disposal Operator Certification
        F|8933 (Schedule C)|f8933sc|Enhanced Oil Recovery Operator Certification
        F|8933 (Schedule D)|f8933sd|Recapture Certification
        F|8933 (Schedule E)|f8933se|Election Certification
        F|8933 (Schedule F)|f8933sf|Utilization Certification
        F|8933|f8933|Carbon Oxide Sequestration Credit
        F|8936 (Schedule A)|f8936sa|Clean Vehicle Credit Amount
        F|8936|f8936|Clean Vehicle Credits
        F|8937|f8937|Report of Organizational Actions Affecting Basis of Securities
        F|8938|f8938|Statement of Specified Foreign Financial Assets
        F|8940|f8940|Request for Miscellaneous Determination
        F|8941|f8941|Credit for Small Employer Health Insurance Premiums
        F|8944|f8944|Preparer e-file Hardship Waiver Request
        F|8945|f8945|PTIN Supplemental Application For U.S. Citizens Without a Social Security Number Due To Conscientious Religious Objection
        F|8946|f8946|PTIN Supplemental Application For Foreign Persons Without a Social Security Number
        F|8947|f8947|Report of Branded Prescription Drug Information
        F|8948|f8948|Preparer Explanation for Not Filing Electronically
        F|8949|f8949|Sales and Other Dispositions of Capital Assets
        F|8950|f8950|Application for Voluntary Correction Program (VCP)
        F|8951|f8951|User Fee for Application for Voluntary Correction Program (VCP)
        F|8952|f8952|Application for Voluntary Classification Settlement Program (VCSP)
        F|8955-SSA|f8955ssa|Annual Registration Statement Identifying Separated Participants with Deferred Vested Benefits
        F|8957|f8957|Foreign Account Tax Compliance Act (FATCA) Registration
        F|8958|f8958|Allocation of Tax Amounts Between Certain Individuals in Community Property States
        F|8959|f8959|Additional Medicare Tax
        F|8960|f8960|Net Investment Income Tax - Individuals, Estates, and Trusts
        F|8962|f8962|Premium Tax Credit (PTC)
        F|8963|f8963|Report of Health Insurance Provider Information
        F|8964-ELE|f8964ele|Section 987 Elections
        F|8964-TRA|f8964tra|Section 987 Transition Information
        F|8966|f8966|FATCA Report
        F|8966-C|f8966c|Cover Sheet for Form 8966 Paper Submissions
        F|8971 (Schedule A)|f8971sa|Beneficiary Information Regarding Property Acquired From a Decedent
        F|8971|f8971|Information Regarding Beneficiaries Acquiring Property From a Decedent
        F|8973|f8973|Certified Professional Employer Organization Customer Reporting Agreement
        F|8974|f8974|Qualified Small Business Payroll Tax Credit for Increasing Research Activities
        F|8975 (Schedule A)|f8975sa|Tax Jurisdiction and Constituent Entity Information
        F|8975|f8975|Country by Country Report
        F|8978 (Schedule A)|f8978sa|Partner's Additional Reporting Year Tax (Schedule of Adjustments)
        F|8978|f8978|Partner's Additional Reporting Year Tax
        F|8979|f8979|Partnership Representative Designation or Resignation
        F|8980|f8980|Partnership Request for Modification of Imputed Underpayments Under IRC Section 6225(c)
        F|8981|f8981|Waiver of the Period Under IRC Section 6231(b)(2)(A) and Expiration of the Period for Modification Submissions Under IRC Section 6225(c)(7)
        F|8982|f8982|Affidavit for Partner Modification Amended Return Under IRC Section 6225(c)(2)(A) or Partner Alternative Procedure Under IRC Section 6225(c)(2)(B)
        F|8983|f8983|Certification of Partner Tax-Exempt Status for Modification Under IRC Section 6225(c)(3)
        F|8984|f8984|Extension of the Taxpayer Modification Submission Period Under Section 6225(c)(7)
        F|8985|f8985|Pass-Through Statement - Transmittal/Partnership Adjustment Tracking Report (Required Under Sections 6226 and 6227)
        F|8985-V|f8985v|Tax Payment by a Pass-Through Partner
        F|8986|f8986|Partner's Share of Adjustment(s) to Partnership-Related Item(s) (Required Under Sections 6226 and 6227)
        F|8988|f8988|Election for Alternative to Payment of the Imputed Underpayment - IRC Section 6226
        F|8989|f8989|Request to Revoke the Election for Alternative to Payment of the Imputed Underpayment
        F|8990|f8990|Limitation on Business Interest Expense Under Section 163(j)
        F|8991|f8991|Tax on Base Erosion Payments of Taxpayers With Substantial Gross Receipts
        F|8992 (Schedule A)|f8992sa|Schedule of Controlled Foreign Corporation (CFC)/Foreign Controlled Foreign Corporation (FCFC) Information To Compute Net CFC Tested Income (NCTI)
        F|8992 (Schedule B)|f8992sb|Calculation of Net CFC Tested Income (NCTI) for Members of a U.S. Consolidated Group
        F|8992|f8992|Calculation of Net Controlled Foreign Corporation Tested Income (NCTI)
        F|8993|f8993|Section 250 Deduction for Foreign-Derived Deduction Eligible Income (FDDEI) and Net CFC Tested Income (NCTI)
        F|8994|f8994|Employer Credit for Paid Family and Medical Leave
        F|8995|f8995|Qualified Business Income Deduction Simplified Computation
        F|8995-A (Schedule A)|f8995aa|Specified Service Trades or Businesses
        F|8995-A (Schedule B)|f8995ab|Aggregation of Business Operations
        F|8995-A (Schedule C)|f8995ac|Loss Netting And Carryforward
        F|8995-A (Schedule D)|f8995ad|Special Rules for Patrons of Agricultural or Horticultural Cooperatives
        F|8995-A|f8995a|Qualified Business Income Deduction
        F|8996|f8996|Qualified Opportunity Fund
        F|8997|f8997|Initial and Annual Statement of Qualified Opportunity Fund (QOF) Investments
        F|9000|f9000|Alternative Media Preference
        F|907|f907|Agreement to Extend the Time to Bring Suit
        F|911|f911|Request for Taxpayer Advocate Service Assistance (And Application for Taxpayer Assistance Order)
        F|921|f921|Consent to Extend the Time to Assess Income Tax
        F|921-A|f921a|Consent Fixing Period of Limitation on Assessment of Income and Profits Tax
        F|9210|f9210|Alien Status Questionnaire
        F|9212|f9212|Income Questionnaire
        F|9214|f9214|Moving Expenses Questionnaire
        F|9249|f9249|Questionnaire - Housing Exclusion
        F|9250|f9250|Questionnaire - Tax Treaty Benefits
        F|926|f926|Return by a U.S. Transferor of Property to a Foreign Corporation
        F|928|f928|Taxable Fuel Bond
        F|9325|f9325|Acknowledgement and General Information for Taxpayers Who File Returns Electronically
        F|9368|f9368|Questionnaire - Scholarship or Fellowship Grant
        F|940 (Schedule A)|f940sa|Multi-State Employer and Credit Reduction Information
        F|940 (Schedule R)|f940sr|Allocation Schedule for Aggregate Form 940 Filers
        F|940|f940|Employer's Annual Federal Unemployment (FUTA) Tax Return
        F|940-B|f940b|Request for Verification of Credit Information Shown on Form 940
        F|941 (Schedule B)|f941sb|Report of Tax Liability for Semiweekly Schedule Depositors
        F|941 (Schedule D)|f941sd|Report of Discrepancies Caused by Acquisitions, Statutory Mergers, or Consolidations
        F|941 (Schedule R)|f941sr|Allocation Schedule for Aggregate Form 941 Filers
        F|941|f941|Employer's QUARTERLY Federal Tax Return
        F|941-X|f941x|Adjusted Employer's QUARTERLY Federal Tax Return or Claim for Refund
        F|9423|f9423|Collection Appeal Request
        F|943 (Schedule R)|f943sr|Allocation Schedule for Aggregate Form 943 Filers
        F|943|f943|Employer's Annual Tax Return for Agricultural Employees
        F|943-A|f943a|Agricultural Employer's Record of Federal Tax Liability
        F|943-X|f943x|Adjusted Employer's Annual Federal Tax Return for Agricultural Employees or Claim for Refund
        F|944|f944|Employer's ANNUAL Federal Tax Return
        F|944-X|f944x|Adjusted Employer's Annual Federal Tax Return or Claim for Refund
        F|945|f945|Annual Return of Withheld Federal Income Tax
        F|945-A|f945a|Annual Record of Federal Tax Liability
        F|945-X|f945x|Adjusted Annual Return of Withheld Federal Income Tax or Claim for Refund
        F|9465|f9465|Payment Plan Request
        F|952|f952|Consent to Extend Period of Limitation on Assessment of Income Taxes
        F|9549|f9549|Explanation of Other Income
        F|965 (Schedule D)|f965sd|Schedule D (Form 965), U.S. Shareholder's Aggregate Foreign Cash Position
        F|965 (Schedule F)|f965sf|Foreign Taxes Deemed Paid by Domestic Corporation
        F|965 (Schedule H)|f965sh|Amounts Reported on Forms 1116 and 1118 and Disallowed Foreign Taxes
        F|965-A|f965a|Individual Report of Net 965 Tax Liability
        F|965-B|f965b|Corporate and Real Estate Investment Trust (REIT) Report of Net 965 Tax Liability and Electing REIT Report of 965 Amounts
        F|965-C|f965c|Transfer Agreement Under Section 965(h)(3)
        F|965-D|f965d|Transfer Agreement Under Section 965(i)(2)
        F|965-E|f965e|Consent Agreement Under Section 965(i)(4)(D)
        F|966|f966|Corporate Dissolution or Liquidation
        F|9661|f9661|Cooperative Agreement
        F|970|f970|Application to Use Lifo Inventory Method
        F|972|f972|Consent of Shareholder to Include Specific Amount in Gross Income
        F|973|f973|Corporation Claim for Deduction for Consent Dividends
        F|976|f976|Claim for Deficiency Dividends Deductions by a Personal Holding Company, Regulated Investment Company, or Real Estate Investment Trust
        F|9779|f9779|EFTPS Business Enrollment Form
        F|982|f982|Reduction of Tax Attributes Due to Discharge of Indebtedness (and Section 1082 Basis Adjustment)
        F|990 (Schedule C)|f990sc|Political Campaign and Lobbying Activities
        F|990 (Schedule D)|f990sd|Supplemental Financial Statements
        F|990 (Schedule F)|f990sf|Statement of Activities Outside the United States
        F|990 (Schedule H)|f990sh|Hospitals
        F|990 (Schedule I)|f990si|Grants and Other Assistance to Organizations, Governments, and Individuals in the United States
        F|990 (Schedule J)|f990sj|Compensation Information
        F|990 (Schedule K)|f990sk|Supplemental Information on Tax-Exempt Bonds
        F|990 (Schedule M)|f990sm|Noncash Contributions
        F|990 (Schedule N)|f990sn|Liquidation, Termination, Dissolution or Significant Disposition of Assets
        F|990 (Schedule O)|f990so|Supplemental Information to Form 990 or 990-EZ
        F|990 (Schedule R)|f990sr|Related Organizations and Unrelated Partnerships
        F|990 or 990-EZ (Sch A)|f990sa|Public Charity Status and Public Support
        F|990 or 990-EZ (Sch E)|f990se|Schools
        F|990 or 990-EZ (Sch G)|f990sg|Supplemental Information Regarding Fundraising or Gaming Activities
        F|990 or 990-EZ (Sch L)|f990sl|Transactions with Interested Persons
        F|990|f990|Return of Organization Exempt From Income Tax
        F|990, 990-EZ, 990PF (Sch B)|f990ezb|Schedule of Contributors
        F|990-BL|f990bl|Information and Initial Excise Tax Return for Black Lung Benefit Trusts and Certain Related Persons
        F|990-EZ|f990ez|Short Form Return of Organization Exempt From Income Tax
        F|990-PF|f990pf|Return of Private Foundation or Section 4947(a)(1) Trust Treated as Private Foundation
        F|990-T (Schedule A)|f990tsa|Unrelated Business Taxable Income From an Unrelated Trade or Business
        F|990-T|f990t|Exempt Organization Business Income Tax Return
        F|CT-1|fct1|Employer's Annual Railroad Retirement Tax Return
        F|CT-1X|fct1x|Adjusted Employer's Annual Railroad Retirement Tax Return or Claim for Refund
        F|CT-2|fct2|Employee Representative's Quarterly Railroad Tax Return
        F|SS-16|fss16|Certificate of Election of Coverage Under the Federal Insurance Contributions Act
        F|SS-4|fss4|Application for Employer Identification Number
        F|SS-8|fss8|Determination of Worker Status for Purposes of Federal Employment Taxes and Income Tax Withholding
        F|T (Timber)|ft|Forest Activities Schedule
        F|W-10|fw10|Dependent Care Provider's Identification and Certification
        F|W-12|fw12|IRS Paid Preparer Tax Identification Number (PTIN) Application and Renewal
        F|W-13|fw13|ExSTARS Reporting Information Request for Taxpayer Identification Number and Certification
        F|W-14|fw14|Certificate of Foreign Contracting Party Receiving Federal Procurement Payments
        F|W-2|fw2|Wage and Tax Statement
        F|W-2AS|fw2as|American Samoa Wage and Tax Statement (American Samao Version)
        F|W-2C|fw2c|Corrected Wage and Tax Statement (Info Copy Only)
        F|W-2G|fw2g|Certain Gambling Winnings
        F|W-2GU|fw2gu|Guam Wage and Tax Statement (Guam Version)
        F|W-2VI|fw2vi|U.S. Virgin Islands Wage and Tax Statement (Virgin Islands (U.S.) Version)
        F|W-3|fw3|Transmittal of Wage and Tax Statements (Info Copy Only)
        F|W-3C (PR)|fw3cpr|Transmittal of Corrected Wage and Tax Statements (Info Copy Only) (Puerto Rico Version)
        F|W-3C|fw3c|Transmittal of Corrected Wage and Tax Statements (Info Copy Only)
        F|W-3SS|fw3ss|Transmittal of Wage and Tax Statements
        F|W-4|fw4|Employee's Withholding Certificate
        F|W-4P|fw4p|Withholding Certificate for Periodic Pension or Annuity Payments
        F|W-4R|fw4r|Withholding Certificate for Nonperiodic Payments and Eligible Rollover Distributions
        F|W-4S|fw4s|Request for Federal Income Tax Withholding From Sick Pay
        F|W-4V|fw4v|Voluntary Withholding Request
        F|W-7|fw7|Application for IRS Individual Taxpayer Identification Number
        F|W-7-COA|fw7coa|Certificate of Accuracy for IRS Individual Taxpayer Identification Number
        F|W-7A|fw7a|Application for Taxpayer Identification Number for Pending U.S. Adoptions
        F|W-8BEN|fw8ben|Certificate of Foreign Status of Beneficial Owner for United States Tax Withholding and Reporting (Individuals)
        F|W-8BEN-E|fw8bene|Certificate of Entities Status of Beneficial Owner for United States Tax Withholding and Reporting (Entities)
        F|W-8CE|fw8ce|Notice of Expatriation and Waiver of Treaty Benefits
        F|W-8ECI|fw8eci|Certificate of Foreign Person's Claim That Income Is Effectively Connected With the Conduct of a Trade or Business in the United States
        F|W-8EXP|fw8exp|Certificate of Foreign Government or Other Foreign Organization for United States Tax Withholding and Reporting
        F|W-8IMY|fw8imy|Certificate of Foreign Intermediary, Foreign Flow-Through Entity, or Certain U.S. Branches for United States Tax Withholding and Reporting
        F|W-9|fw9|Request for Taxpayer Identification Number and Certification
        F|W-9S|fw9s|Request for Student's or Borrower's Taxpayer Identification Number and Certification
        I|1023|i1023|
        I|1023-EZ|i1023ez|
        I|1024|i1024|
        I|1024-A|i1024a|
        I|1028|i1028|
        I|1040 (Schedule 8812)|i1040s8|
        I|1040 (Schedule A)|i1040sca|
        I|1040 (Schedule B)|i1040sb|
        I|1040 (Schedule C)|i1040sc|
        I|1040 (Schedule D)|i1040sd|
        I|1040 (Schedule E)|i1040se|
        I|1040 (Schedule F)|i1040sf|
        I|1040 (Schedule H)|i1040sh|
        I|1040 (Schedule J)|i1040sj|
        I|1040 (Schedule LEP)|i1040lep|
        I|1040 (Schedule R)|i1040sr|
        I|1040 (Schedule SE)|i1040sse|
        I|1040|i1040gi|
        I|1040-C|i1040c|
        I|1040-NR|i1040nr|
        I|1040-SS|i1040ss|
        I|1040-X|i1040x|
        I|1041 (Schedule D)|i1041sd|
        I|1041 (Schedule I)|i1041si|
        I|1041 (Schedule K-1)|i1041sk1|
        I|1041|i1041|
        I|1041-N|i1041n|
        I|1041-QFT|i1041qft|
        I|1042|i1042|
        I|1042-S|i1042s|
        I|1045|i1045|
        I|1062|i1062|
        I|1065 (Schedule B-2)|i1065sb2|
        I|1065 (Schedule C)|i1065sc|
        I|1065 (Schedule D)|i1065sd|
        I|1065 (Schedule K-1)|i1065sk1|
        I|1065 (Schedule K-2 & K-3)|i1065s23|
        I|1065 (Schedule K-3)|i1065sk3|
        I|1065 (Schedule M-3)|i1065sm3|
        I|1065|i1065|
        I|1065-X|i1065x|
        I|1066|i1066|
        I|1094-B and 1095-B|i109495b|
        I|1094-C and 1095-C|i109495c|
        I|1095-A|i1095a|
        I|1097-BTC|i1097btc|
        I|1098|i1098|
        I|1098-C|i1098c|
        I|1098-E and 1098-T|i1098et|
        I|1098-F|i1098f|
        I|1098-Q|i1098q|
        I|1098-VLI|i1098vli|
        I|1099-A and 1099-C|i1099ac|
        I|1099-B|i1099b|
        I|1099-CAP|i1099cap|
        I|1099-DA|i1099da|
        I|1099-DIV|i1099div|
        I|1099-G|i1099g|
        I|1099-H|i1099h|
        I|1099-INT and 1099-OID|i1099int|
        I|1099-K|i1099k|
        I|1099-LPS|i1099lps|
        I|1099-LS|i1099ls|
        I|1099-LTC|i1099ltc|
        I|1099-MISC and 1099-NEC|i1099mec|
        I|1099-PATR|i1099ptr|
        I|1099-Q|i1099q|
        I|1099-QA and 5498-QA|i1099qa|
        I|1099-R and 5498|i1099r|
        I|1099-S|i1099s|
        I|1099-SA and 5498-SA|i1099sa|
        I|1099-SB|i1099sb|
        I|1116 (Schedule B)|i1116sb|
        I|1116 (Schedule C)|i1116sc|
        I|1116|i1116|
        I|1118 (Schedule J)|i1118sj|
        I|1118 (Schedule K)|i1118sk|
        I|1118 (Schedule L)|i1118sl|
        I|1118|i1118|
        I|1120 (Schedule D)|i1120sd|
        I|1120 (Schedule M-3)|i1120sm3|
        I|1120 (Schedule O)|i1120so|
        I|1120 (Schedule PH)|i1120sph|
        I|1120 (Schedule UTP)|i1120utp|
        I|1120|i1120|
        I|1120-C|i1120c|
        I|1120-F (Schedule H)|i1120fh|
        I|1120-F (Schedule I)|i1120fi|
        I|1120-F (Schedule M-3)|i1120fm3|
        I|1120-F (Schedule P)|i1120fp|
        I|1120-F (Schedule S)|i1120fs|
        I|1120-F (Schedule V)|i1120fv|
        I|1120-F|i1120f|
        I|1120-FSC|i1120fsc|
        I|1120-H|i1120h|
        I|1120-IC-DISC|i1120icd|
        I|1120-L (Schedule M-3)|i1120lm3|
        I|1120-L|i1120l|
        I|1120-ND|i1120nd|
        I|1120-PC (Schedule M-3)|i1120pm3|
        I|1120-PC|i1120pc|
        I|1120-POL|i1120pol|
        I|1120-REIT|i1120rei|
        I|1120-RIC|i1120ric|
        I|1120-S (Schedule D)|i1120ssd|
        I|1120-S (Schedule K-1)|i1120ssk|
        I|1120-S (Schedule K-2 & K-3)|i1120s23|
        I|1120-S (Schedule K-3)|i1120sk3|
        I|1120-S (Schedule M-3)|i1120ss3|
        I|1120-S|i1120s|
        I|1120-SF|i1120sf|
        I|1120-X|i1120x|
        I|1125-E|i1125e|
        I|1128|i1128|
        I|1139|i1139|
        I|172|i172|
        I|2106|i2106|
        I|2210|i2210|
        I|2210-F|i2210f|
        I|2220|i2220|
        I|2290|i2290|
        I|2441|i2441|
        I|2553|i2553|
        I|2555|i2555|
        I|2678|i2678|
        I|2848|i2848|
        I|3115|i3115|
        I|3468|i3468|
        I|3520|i3520|
        I|3520-A|i3520a|
        I|3800|i3800|
        I|3903|i3903|
        I|3921 and 3922|i3921|
        I|4136|i4136|
        I|4255|i4255|
        I|4461|i4461|
        I|4461-A|i4461a|
        I|4461-B|i4461b|
        I|4466|i4466|
        I|4506-A|i4506a|
        I|4506-B|i4506b|
        I|4547|i4547|
        I|4562|i4562|
        I|461|i461|
        I|4626|i4626|
        I|4684|i4684|
        I|4720|i4720|
        I|4768|i4768|
        I|4797|i4797|
        I|4835|i4835|
        I|4970|i4970|
        I|5227|i5227|
        I|5300|i5300|
        I|5307|i5307|
        I|5310|i5310|
        I|5310-A|i5310a|
        I|5316|i5316|
        I|5329|i5329|
        I|5330|i5330|
        I|5405|i5405|
        I|5471|i5471|
        I|5472|i5472|
        I|5498-ESA|i5498e|
        I|5500-EZ|i5500ez|
        I|56|i56|
        I|56-F|i56f|
        I|5695|i5695|
        I|5713|i5713|
        I|5735|i5735|
        I|5884|i5884|
        I|5884-A|i5884a|
        I|5884-D|i5884d|
        I|6069|i6069|
        I|6198|i6198|
        I|6251|i6251|
        I|6478|i6478|
        I|6627|i6627|
        I|6765|i6765|
        I|7004|i7004|
        I|706|i706|
        I|706-A|i706a|
        I|706-GSD|i706gsd|
        I|706-GSDN|i706gsd1|
        I|706-GST|i706gst|
        I|706-NA|i706na|
        I|706-QDT|i706qdt|
        I|708|i708|
        I|709|i709|
        I|709-NA|i709na|
        I|720|i720|
        I|720-CS|i720cs|
        I|720-TO|i720to|
        I|720-X|i720x|
        I|7200|i7200|
        I|7203|i7203|
        I|7204|i7204|
        I|7205|i7205|
        I|7206|i7206|
        I|7207|i7207|
        I|7208|i7208|
        I|7210|i7210|
        I|7211|i7211|
        I|7213|i7213|
        I|7217|i7217|
        I|7218|i7218|
        I|7220|i7220|
        I|8023|i8023|
        I|8027|i8027|
        I|8038|i8038|
        I|8038-B|i8038b|
        I|8038-CP|i8038cp|
        I|8038-G|i8038g|
        I|8038-T|i8038t|
        I|8038-TC|i8038tc|
        I|8082|i8082|
        I|8233|i8233|
        I|8275|i8275|
        I|8275-R|i8275r|
        I|8283|i8283|
        I|8288|i8288|
        I|8300|i8300|
        I|8308|i8308|
        I|8379|i8379|
        I|8404|i8404|
        I|843|i843|
        I|8582|i8582|
        I|8582-CR|i8582cr|
        I|8594|i8594|
        I|8606|i8606|
        I|8609|i8609|
        I|8609-A|i8609a|
        I|8612|i8612|
        I|8613|i8613|
        I|8615|i8615|
        I|8621|i8621|
        I|8621-A|i8621a|
        I|8697|i8697|
        I|8725|i8725|
        I|8752|i8752|
        I|8801|i8801|
        I|8802|i8802|
        I|8804 (Schedule A)|i8804sa|
        I|8804, 8805 and 8813|i8804|
        I|8804-C|i8804c|
        I|8804-W|i8804w|
        I|8809|i8809|
        I|8809-I|i8809i|
        I|8810|i8810|
        I|8814|i8814|
        I|8815|i8815|
        I|8821|i8821|
        I|8824|i8824|
        I|8825|i8825|
        I|8828|i8828|
        I|8829|i8829|
        I|8831|i8831|
        I|8835|i8835|
        I|8839|i8839|
        I|8844|i8844|
        I|8846|i8846|
        I|8849 (Schedule 5)|i8849s5|
        I|8849 (Schedule 6)|i8849s6|
        I|8853|i8853|
        I|8854|i8854|
        I|8857|i8857|
        I|8858|i8858|
        I|8862|i8862|
        I|8863|i8863|
        I|8864|i8864|
        I|8865 (Schedule K-2 & K-3)|i8865k23|
        I|8865|i8865|
        I|8866|i8866|
        I|8867|i8867|
        I|8868|i8868|
        I|8869|i8869|
        I|8871|i8871|
        I|8872|i8872|
        I|8873|i8873|
        I|8876|i8876|
        I|8881|i8881|
        I|8883|i8883|
        I|8885|i8885|
        I|8886|i8886|
        I|8886-T|i8886t|
        I|8888|i8888|
        I|8889|i8889|
        I|8892|i8892|
        I|8898|i8898|
        I|8900|i8900|
        I|8902|i8902|
        I|8903|i8903|
        I|8904|i8904|
        I|8908|i8908|
        I|8911|i8911|
        I|8912|i8912|
        I|8915-B|i8915b|
        I|8915-C|i8915c|
        I|8915-D|i8915d|
        I|8915-F|i8915f|
        I|8918|i8918|
        I|8924|i8924|
        I|8928|i8928|
        I|8933|i8933|
        I|8936|i8936|
        I|8937|i8937|
        I|8938|i8938|
        I|8940|i8940|
        I|8941|i8941|
        I|8949|i8949|
        I|8950|i8950|
        I|8952|i8952|
        I|8955-SSA|i8955ssa|
        I|8957|i8957|
        I|8959|i8959|
        I|8960|i8960|
        I|8962|i8962|
        I|8963|i8963|
        I|8964-ELE|i8964ele|
        I|8964-TRA|i8964tra|
        I|8966|i8966|
        I|8971|i8971|
        I|8973|i8973|
        I|8974|i8974|
        I|8975|i8975|
        I|8978|i8978|
        I|8979|i8979|
        I|8985|i8985|
        I|8986|i8986|
        I|8990|i8990|
        I|8991|i8991|
        I|8992|i8992|
        I|8993|i8993|
        I|8994|i8994|
        I|8995|i8995|
        I|8995-A|i8995a|
        I|8996|i8996|
        I|926|i926|
        I|940|i940|
        I|941 (Schedule B)|i941sb|
        I|941 (Schedule D)|i941sd|
        I|941 (Schedule R)|i941sr|
        I|941|i941|
        I|941-X|i941x|
        I|943 (Schedule R)|i943sr|
        I|943|i943|
        I|943-A|i943a|
        I|943-X|i943x|
        I|944|i944|
        I|944-X|i944x|
        I|945|i945|
        I|945-A|i945a|
        I|945-X|i945x|
        I|9465|i9465|
        I|965-A|i965a|
        I|965-B|i965b|
        I|965-C|i965c|
        I|965-D|i965d|
        I|965-E|i965e|
        I|982|i982|
        I|990 (Sch C)|i990sc|
        I|990 (Schedule B)|i990sb|
        I|990 (Schedule D)|i990sd|
        I|990 (Schedule E)|i990se|
        I|990 (Schedule F)|i990sf|
        I|990 (Schedule H)|i990sh|
        I|990 (Schedule I)|i990si|
        I|990 (Schedule J)|i990sj|
        I|990 (Schedule K)|i990sk|
        I|990 (Schedule O)|i990so|
        I|990 (Schedule R)|i990sr|
        I|990 or 990-EZ (Sch A)|i990sa|
        I|990 or 990-EZ (Sch G)|i990sg|
        I|990 or 990-EZ (Sch L)|i990sl|
        I|990|i990|
        I|990-BL|i990bl|
        I|990-EZ|i990ez|
        I|990-PF|i990pf|
        I|990-T|i990t|
        I|CT-1|ict1|
        I|CT-1X|ict1x|
        I|SS-4|iss4|
        I|SS-8|iss8|
        I|T (Timber)|it|
        I|W-12|iw12|
        I|W-14|iw14|
        I|W-2 and W-3|iw2w3|
        I|W-2G and 5754|iw2g|
        I|W-3 (PR)|iw3pr|
        I|W-3C (PR)|iw3cpr|
        I|W-7|iw7|
        I|W-7A|iw7a|
        I|W-8|iw8|
        I|W-8BEN|iw8ben|
        I|W-8BEN-E|iw8bene|
        I|W-8ECI|iw8eci|
        I|W-8EXP|iw8exp|
        I|W-8IMY|iw8imy|
        I|W-9|iw9|
        P|1|p1|Your Rights As A Taxpayer
        P|1020|p1020|Appeal Procedures Employee Plans Examinations
        P|1024|p1024|How to Prepare Application for Certificate of Nonattachment of Federal Tax Lien
        P|1035|p1035|Extending the Tax Assessment Period
        P|1040|p1040|Tax and Earned Income Credit Tables
        P|1075|p1075|Tax Information Security Guidelines for Federal, State and Local Agencies
        P|1099|p1099|General Instructions for Certain Information Returns (Forms 1096, 1097, 1098, 1099, 3921, 3922, 5498, and W-2G)
        P|1101|p1101|Application Package and Guidelines for Managing a TCE Program
        P|1136|p1136|Statistics of Income (SOI) Bulletin, Fall 2026
        P|1141|p1141|General Rules and Specifications for Substitute Forms W-2 and W-3
        P|11433|p11433|Employee Benefit Plans Explanation Number 13 Section 401(h) and Section 420 Determination Of Qualification
        P|1153|p1153|How to Apply for a Certificate of Subordination of Federal Estate Tax Lien Under IRC 6325(d) of the Internal Revenue Code
        P|1167|p1167|General Rules and Specifications for Substitute Forms and Schedules
        P|1179|p1179|General Rules and Specifications For Substitute Forms 1096, 1098, 1099, 5498, and Certain Other Information Returns
        P|1187|p1187|Specifications for Electronic Filing of Form 1042-S, Foreign Person's U.S. Source Income Subject to Withholding
        P|1212|p1212|Guide to Original Issue Discount (OID) Instruments
        P|1220|p1220|Specifications for Electronic Filing of Forms 1097, 1098, 1099, 3921, 3922, 5498, and W-2G
        P|1223|p1223|General Rules and Specifications for Substitute Forms W-2c and W-3c
        P|1239|p1239|Specifications for Electronic Filing of Form 8027, Employer's Annual Information Return of Tip Income and Allocated Tips
        P|1281|p1281|Backup Withholding for Missing and Incorrect Name/TINs (including instructions for reading tape cartridges and CD/DVD formats)
        P|1304|p1304|Statistics of Income Individual Income Tax Returns Complete Report
        P|1321|p1321|Special Instructions For Bona Fide Residents Of Puerto Rico Who Must File A U.S. Individual Income Tax Return (Form 1040 or Form 1040-SR)
        P|1335|p1335|Backup Withholding Questions and Answers
        P|1345|p1345|Authorized IRS e-file Providers of Individual Income Tax Returns
        P|1415|p1415|Federal Tax Compliance Research: Tax Gap Estimates
        P|1436|p1436|Assurance Testing System (ATS) Guidelines for Modernized e-File (MeF) Individual Returns for Tax Year 2026
        P|1450|p1450|Instructions for Requesting a Certificate of Release of Federal Tax Lien
        P|1457|p1457|Actuarial Valuations Version 4A
        P|1458|p1458|Actuarial Valuations Version 4B
        P|1459|p1459|Actuarial Valuations Version 4C
        P|1468|p1468|Guidelines for Notices of Federal Tax Liens and Centralized Lien Processing
        P|1474|p1474|Technical Specifications Guide For Reporting Agent Authorization and Federal Tax Depositors
        P|1494|p1494|Tables for Figuring Amount Exempt from Levy on Wages, Salary, and Other Income (Forms 668-W(ACS) and 668-W(ICS))
        P|15|p15|(Circular E) Employer's Tax Guide
        P|15-A|p15a|Employer's Supplemental Tax Guide
        P|15-B|p15b|Employers Tax Guide to Fringe Benefits
        P|15-T|p15t|Federal Income Tax Withholding Methods
        P|1500|p1500|The IRS Research Bulletin
        P|1516|p1516|Specifications for Electronic Filing of Forms 8596, Information Returns for Federal Contracts
        P|1518-A|p1518a|Tax Calendar Options for Businesses and Self-Employed
        P|1544|p1544|Reporting Cash Payments of Over $10,000
        P|1546|p1546|The Taxpayer Advocate Service Is Your Voice at the IRS
        P|1546-EZ|p1546ez|The Taxpayer Advocate Service Is Your Voice at the IRS
        P|1586|p1586|Reasonable Cause Regulations & Requirements for Missing and Incorrect Name/TINs on Information Returns
        P|16|p16|Statistics of Income Corporation Income Tax Returns Complete Report 2023
        P|1635|p1635|Understanding Your EIN
        P|1660|p1660|Collection Appeal Rights
        P|17|p17|Your Federal Income Tax (For Individuals)
        P|1771|p1771|Charitable Contributions - Substantiation and Disclosure Requirements
        P|1779|p1779|Independent Contractor or Employee
        P|1819|p1819|LifeCycle: Divorce and non-custodial, separated, or never married parents
        P|1828|p1828|Tax Guide for Churches and Religious Organizations
        P|1854|p1854|How to prepare a Collection Information Statement (Form 433-A)
        P|1915|p1915|Understanding Your IRS Individual Taxpayer Identification Number ITIN
        P|1976|p1976|Do you Qualify for Relief under Section 530?
        P|2043|p2043|IRS Refund Information Guidelines for the Tax Preparation Community
        P|2104|p2104|National Taxpayer Advocate Annual Report to Congress
        P|2104-B|p2104b|National Taxpayer Advocate Annual Report to Congress: Research Reports
        P|2104-C|p2104c|National Taxpayer Advocate Annual Report to Congress (Executive Summary)
        P|2105|p2105|Why do I have to Pay Taxes?
        P|2108|p2108|Federal Agency TIN Matching Program
        P|216|p216|Conferences and Practice Requirements
        P|225|p225|Farmer's Tax Guide
        P|3|p3|Armed Forces' Tax Guide
        P|3066|p3066|Have you Had your Check up this year for Retirement Plans?
        P|3067 (de)|p3067de|IRS Disaster Assistance - Federally Declared Disaster Area (German Version)
        P|3067|p3067|IRS Disaster Assistance - Federally Declared Disaster Area
        P|3079|p3079|Tax-Exempt Organizations and Gaming
        P|3112|p3112|IRS E-File Application & Participation
        P|3114|p3114|Compliance Checks
        P|3125|p3125|An Important Message For Taxpayers With IRAs - The IRS Does Not Approve IRA Investments
        P|3144|p3144|Tips on Tips - A Guide to Tip Income Reporting for Employers in Businesses Where Tip Income is Customary
        P|3148|p3148|Tips on Tips - A Guide to Tip Income Reporting for Employees Who Receive Tip Income
        P|3151|p3151|The ABCs of FTDs: Quick Reference Guide for Understanding Federal Tax Deposits
        P|3151-A|p3151a|The ABCs of FTDs: Resource Guide for Understanding Federal Tax Deposits
        P|3202|p3202|Seized Computer Evidence Recovery Specialist (SCERS) Training Program for Foreign Tax Enforcement Officals
        P|3319|p3319|Low Income Taxpayer Clinics (LITC) Grant Application Package and Guidelines for 2027
        P|334|p334|Tax Guide For Small Business (For Individuals Who Use Schedule C)
        P|3366-A|p3366a|IRS Tax Forms - Photocopies Available Here
        P|3373|p3373|Disclosure of Information to Federal, State, and Local Agencies (DIFSLA) Handbook
        P|3386|p3386|Tax Guide for Veterans' Organizations
        P|3402|p3402|Taxation of Limited Liability Companies
        P|3415|p3415|Electronic Tax Administration (ETA) Advisory Committee Annual Report to Congress
        P|3498|p3498|The Examination Process
        P|3498-A|p3498a|The Examination Process (Audits by Mail)
        P|3524|p3524|ELIGIBILITY QUESTIONNAIRE FOR TAX YEAR 2026
        P|3536|p3536|Motor Fuel Excise Tax EDI Guide
        P|3561|p3561|Organizational Performance Management And The IRS Balanced Measurement System
        P|3583|p3583|Internal Revenue Service - Criminal Investigation Annual Report 2026
        P|3598|p3598|What You Should Know About The Audit Reconsideration Process
        P|3605|p3605|Fast Track Mediation-A Process for Prompt Resolution of Tax Issues
        P|3744|p3744|Inflation Reduction Act Strategic Operating Plan
        P|3744-A|p3744a|IRS Strategic Operating Plan Annual Update Supplement
        P|3744-B|p3744b|IRS Strategic Operating Plan Annual Update
        P|3833|p3833|Disaster Relief (Be Part of the Program)
        P|3857|p3857|If You Suspect False Information
        P|3865|p3865|Tax Information for Survivors of Domestic Abuse
        P|3891|p3891|Lockbox Addresses for 2027
        P|3908|p3908|Gaming Tax Law and Bank Secrecy Act Issues for Indian Tribal Governments
        P|3920|p3920|Tax Relief for Victims of Terrorist Acts
        P|3953|p3953|Questions and Answers About Tax Court Proceedings for Determination of Employment Status Under I.R.C. 7436
        P|3966|p3966|Living and Working with Disabilities
        P|3995|p3995|Recognizing Illegal Tax Avoidance Schemes
        P|3998|p3998|Choosing a Retirement Solution for Your Small Business
        P|4003|p4003|QuickAlerts Messaging System
        P|4011|p4011|VITA/TCE Foreign Student and Scholar Volunteer Resource Guide
        P|4012|p4012|VITA/TCE Volunteer Resource Guide
        P|4012-A|p4012a|VITA/TCE Volunteer Resource Guide With Updates
        P|4019|p4019|Third Party Authorization, Levels of Authority
        P|4038|p4038|Business Tax Return Processing Migration Map / Individual Tax Return Processing Migration Map
        P|4054|p4054|National Taxpayer Advocate Objectives Report to Congress
        P|4054-C|p4054c|National Taxpayer Advocate's Objectives Report to Congress Volume 2
        P|4054-D|p4054d|National Taxpayer Advocate's Special Report to Congress Volume 3 (Earned Income Tax Credit)
        P|4077|p4077|Tax Exempt 501(C)(3) Bonds Compliance Guide
        P|4078|p4078|Tax-Exempt Private Activity Bonds
        P|4079|p4079|Tax-Exempt Governmental Bonds
        P|4118|p4118|Lots of Benefits when you set up or participate in an employee retirement plan
        P|4128|p4128|Tax Impact of Job Loss
        P|4134|p4134|Low Income Taxpayer Clinic List
        P|4152|p4152|Electronic Toolkit for Nonresident Alien VITA/TCE Sites
        P|4163|p4163|Modernized e-File (MeF) Information for Authorized IRS e-File Providers for Business Returns
        P|4164|p4164|Modernized e-File (MeF) Guide for Software Developers and Transmitters
        P|4167|p4167|Introduction to Alternative Dispute Resolution
        P|4169|p4169|EFTPS Tax Professional Guide
        P|4190|p4190|Life Cycle Series: Frequently Asked Questions: Tax Guide for the Retiree
        P|4215|p4215|Political Organization Filing and Disclosure Search Process User Guide
        P|4216|p4216|Political Organization Filing and Disclosure Search Process User Guide
        P|4220|p4220|Applying for 501(c)(3) Tax-Exempt Status
        P|4221-NC|p4221nc|Compliance Guide for Tax Exempt Organizations (other than 501(c)(3) Public Charities and Private Foundations)
        P|4221-PC|p4221pc|Compliance Guide For 501(c)(3) Public Charities
        P|4221-PF|p4221pf|Compliance Guide for 501(c)(3) Private Foundations
        P|4222|p4222|401(k) Plans for Small Businesses
        P|4224|p4224|Retirement Plans Correction Programs
        P|4225|p4225|Coming Together for Stronger Communities
        P|4225-A|p4225a|How Can the IRS Serve Your Cause?
        P|4227|p4227|Overview of the Appeals Process
        P|4235|p4235|Collection Advisory Offices Contact Information
        P|4245|p4245|Power of Attorney Preparation Guide
        P|4248|p4248|Paying Federal Taxes using EFTPS
        P|4261|p4261|Do You Have a Foreign Financial Account?
        P|4268|p4268|Employment Tax For Indian Tribal Governments
        P|4269 (en-mul)|p4269|Welcome! Do you require service in any language other than English? (English and Multiple Languages)
        P|4275|p4275|EFTPS Express Enrollment for New Businesses
        P|4281 (PR)|p4281pr|Do You Have Children? Additional Child Tax Credit for Bona Fide Residents of Puerto Rico (Puerto Rico)
        P|4284|p4284|Simple IRA Retirement Plan Checklist
        P|4285|p4285|Simplified Employee Pension (SEP) Checklist
        P|4286|p4286|Simplified Employee Pension Plan (SARSEP) Checklist
        P|4298|p4298|A Federal Tax Refund May Be Waiting For You
        P|4299|p4299|Privacy, Confidentiality, and Civil Rights - A Public Trust
        P|4302|p4302|A Charity's Guide To Vehicle Donations
        P|4303|p4303|A Donor's Guide To Vehicle Donations
        P|4320|p4320|EFTPS Tool Kit
        P|4324|p4324|Employee Plans Examination Flowchart
        P|4333|p4333|SEP Retirement Plans for Small Businesses
        P|4334|p4334|SIMPLE IRA Plans for Small Businesses
        P|4336|p4336|Salary Reduction Simplified Employee Pension Plan for Small Businesses
        P|4341|p4341|Information Guide for Employers Filing Form 941 or Form 944 - Frequently Asked Questions About the Reclassification of Workers as Employees
        P|4344|p4344|Advisory Committee on Tax Exempt and Government Entities (ACT) Report of Recommendations
        P|4345|p4345|Settlements-Taxability
        P|4386|p4386|Compliance Checks: Examination, Audit or Compliance Check
        P|4390|p4390|VITA/TCE Computer Loan Program - Guidance and Resources
        P|4391|p4391|Privacy Act Notice
        P|4407|p4407|Salary Reduction Simplified Employee Pension (SARSEP)
        P|4418|p4418|Federal Payment Levy Program
        P|4419|p4419|Mortgage Verification Process
        P|4436|p4436|General Rules and Specifications for Substitute Form 941, Schedule B (Form 941), Schedule D (Form 941), Schedule R (Form 941), and Form 8974
        P|4444|p4444|Taxpayer Advocacy Panel 2026 Annual Report
        P|4450|p4450|IRS Congressional Budget Justification & Annual Performance Report and Plan Fiscal Year 2027
        P|4465-A|p4465a|Protecting Federal Tax Information for Contractors
        P|4473|p4473|Computer Loan Program - Welcome Package
        P|4482|p4482|403(b) Tax-Sheltered Annuities for Participants
        P|4483|p4483|403(b) Tax-Sheltered Annuities Plan for Sponsors
        P|4484|p4484|Choose a Retirement Plan for Employees of Tax-Exempt Government Entities
        P|4485|p4485|Guide for the Certification of State FUTA Credits
        P|4491|p4491|VITA/TCE Training Guide
        P|4491-X|p4491x|VITA/TCE Training Supplement
        P|4518|p4518|What You Can Expect When the IRS Assigns Your Account to a Private Collection Agency
        P|4520|p4520|Acceptance Agents' Guide for Individual Taxpayer Identification Number (ITIN)
        P|4524|p4524|Taxes. Security. Together. Security Awareness For Taxpayers
        P|4528|p4528|Making an Administrative Wrongful Levy Claim Under Internal Revenue Code (IRC) Section 6343(b)
        P|4530|p4530|Designated Roth Accounts Under a 401(k), 403(b) or Governmental 457(b) Plan
        P|4531|p4531|401(k) Plan Checklist
        P|4539|p4539|Fast Track Settlement: A process for prompt resolution of Large & Mid-Size Business Tax Issues
        P|4541|p4541|Splitting Federal Income Tax Refunds - Information for U.S. Financial Institutions
        P|4546|p4546|403(b) Plan Checklist
        P|4555-E|p4555e|VITA/TCE e-instructor guidance
        P|4557|p4557|Safeguarding Taxpayer Data: A Guide for Your Business
        P|4573|p4573|Group Exemptions
        P|4576|p4576|Orientation to the Penalty Appeals Process
        P|4587|p4587|Payroll Deduction IRAs for Small Businesses
        P|4591|p4591|Small Business Federal Tax Responsibilities
        P|463|p463|Travel, Gift, and Car Expenses
        P|4631|p4631|Taxpayer Advocate Service and Your Rights
        P|4638|p4638|IRS Jobs - How To Apply
        P|4639|p4639|Disclosure & Privacy Law Reference Guide
        P|4671|p4671|Helping You Help Others VITA Grant Program Overview and Application Instructions
        P|4674|p4674|Automatic Enrollment 401(k) Plans for Small Businesses
        P|4680|p4680|TCE/VITA Grant Programs
        P|4681|p4681|Canceled Debts, Foreclosures, Repossessions, and Abandonments (for Individuals)
        P|4687|p4687|Paid Preparer Due Diligence
        P|4693-A|p4693a|A Guide to the Enrolled Agent Program
        P|4695|p4695pr|VITA/TCE Puerto Rico Volunteer Test (Puerto Rico)
        P|4696|p4696pr|VITA/TCE Puerto Rico Resource Guide (Puerto Rico)
        P|4717|p4717|EITC: Help your preparer get your tax return right with the tax credits you have earned
        P|4721|p4721|Adding Automatic Enrollment to Your 401(k) Plan
        P|4731|p4731|Screening Sheet for Nonbusiness Credit Card Debt Cancellation
        P|4731-A|p4731a|Screening Sheet for Foreclosures/Abandonments and Cancellation of Mortgage Debt
        P|4744-B|p4744b|IRS.gov/Spanish Web Site Fact Sheet
        P|4744-H|p4744h|IRS Multilingual Websites Fact Sheet
        P|4756|p4756|Foreign Student and Scholar Volunteer Tax Return Preparation
        P|4757|p4757|Individual Taxpayer Identification Number (ITIN)
        P|4761|p4761|Protecting Federal Tax Information: A Guide for Government Employees
        P|4772|p4772|American Opportunity Tax Credit
        P|4779|p4779|Facts about Terminating or Merging Your Exempt Organization
        P|4782|p4782|Federal Income Tax Withholding after Leaving the Military - Life Cycle
        P|4799|p4799|Common Questions and Answers Regarding Interactions Between the U.S. Probation Office and the Internal Revenue Service in Supervision Cases
        P|4801|p4801|Statistics of Income, 2023 Individual Income Tax Returns Line Item Estimates
        P|4806|p4806|Profit-Sharing Plans for Small Business
        P|4810|p4810|Specifications for Electronic Filing of Form 8955-SSA, Annual Registration Statement Identifying Separated Participants With Deferred Vested Benefits
        P|4812|p4812|Contractor Security & Privacy Controls Handling and Protecting IRS Information and Information Systems
        P|4814|p4814|Post-Employment Restrictions for Former IRS and Office of Chief Counsel Employees
        P|4825|p4825|Ten Things to Know About The Taxpayer Advocate Service and Seven Things to Know About Systemic Advocacy
        P|4832|p4832|Internal Revenue Service Return Preparer Review
        P|4836|p4836en|VITA/TCE Free Tax Programs
        P|4839|p4839|Annual Form 990 Filing Requirements for Tax-Exempt Organizations (Forms 990, 990-EZ, 990-PF and 990-N (e-Postcard))
        P|4849|p4849|Can't Pay the Tax You Owe?
        P|4852|p4852|Talkpoints for Managers - Federal Employee Tax Compliance Responsibilities
        P|4857|p4857|Top W-7 Errors
        P|4862|p4862|Small Business Health Care Tax Credit
        P|487|p487|How to Prepare Application to Release Property Secured by Federal Tax Lien
        P|4870|p4870|Financial Education and Asset Building (FEAB) Opportunities for Taxpayers
        P|4883|p4883|Grant Programs Resource Guide for VITA Volunteer Income Tax Assistance & TCE Tax Counseling for the Elderly
        P|4885|p4885|Screening Sheet for Health Savings Accounts (HSA)
        P|4900|p4900|E-file and E-pay Your Heavy Highway Vehicle Use Tax
        P|4902|p4902|Tax Tips for the Cosmetology and Barber Industry
        P|4921|p4921|Tax Problems and Nowhere to Turn? Contact the Taxpayer Advocate Service
        P|4924|p4924|Get Right With Your Taxes - Facilitator's Guide for Prisoner Re-entry Education Program
        P|4925|p4925|Get Right With Your Taxes
        P|4929|p4929|Is Your Refund or Tax Bill Too Big?
        P|4932|p4932|Gaming Industry Tip Compliance Agreement (GITCA)
        P|4936|p4936|Your Guide to Maintaining and Complying with GITCA
        P|4938|p4938|Federal Tax Return Preparers: What You Should Know
        P|4940|p4940|Tax Information for Active Duty Military and Reserve Personnel
        P|4941|p4941|Attention Truckers - No Dyed Fuel in Highway Vehicles
        P|4944|p4944|Do You Know Your Options?
        P|4961|p4961|VITA/TCE Volunteer Standards of Conduct - Ethics Training
        P|4962|p4962|Employee Benefit Plans: Explanation No. 2A Minimum Vesting Standards Defined Benefit Plans
        P|4964|p4964|Employee Benefit Plans: Explanation No. 5B Permitted Disparity
        P|4965|p4965|Employee Benefit Plans: Explanation No. 5A Safe Harbor Nondiscrimination Requirements Defined Benefit Plans
        P|4967|p4967|IRS Twitter Account
        P|4974|p4974|Publication 4974, File Your Taxes Yourself For Free
        P|4982|p4982|Tuition Statements - Information Worth Knowing
        P|4985|p4985|Gaming Industry Tip Compliance Agreement - for Tipped Employees
        P|4990|p4990|Payment Instruction Booklet For Business & Individual Taxpayers
        P|4991|p4991|Automatic Revocation of Tax-Exempt Status
        P|5|p5|Your Appeal Rights and How to Prepare a Protest if You Disagree
        P|5005|p5005|Your Responsibilities as a Conduit Issuer of Tax-Exempt Bonds
        P|501|p501|Dependents, Standard Deduction, and Filing Information
        P|502|p502|Medical and Dental Expenses
        P|5022|p5022|Fast Track Settlement - A Process for Prompt Resolution of Small Business Self Employed Tax Issues
        P|5027|p5027|Identity Theft Information for Taxpayers
        P|503|p503|Child and Dependent Care Expenses
        P|5033|p5033|IRS External Leads Program: Fact Sheet on Submitting Leads
        P|5035|p5035|Partnership Returns Line Item Estimates 2024
        P|5039|p5039|Terms and Conditions of Registration for Form 637
        P|504|p504|Divorced or Separated Individuals
        P|5041|p5041|IRS Supplemental Instructions for the Treasury FMS Interagency Agreement (IAA) (Forms 7600 & 7600B)
        P|5046|p5046|Volunteer to Help Others Help Themselves
        P|5047|p5047|Facilitated Self Assistance for SPEC Partners
        P|505|p505|Tax Withholding and Estimated Tax
        P|5055|p5055|Free Tax Return Preparation - Don't want to wait?
        P|5059|p5059|How to Prepare A Collection Information Statement (Form 433-B)
        P|5066|p5066|Low Income Taxpayer Clinic Program Report
        P|5066-A|p5066a|Low Income Taxpayer Clinic Program (Infographic)
        P|5067|p5067|Voluntary Classified Settlement
        P|5074|p5074|Protect Your Tax Refund
        P|5075|p5075|Refundable Tax Credits
        P|5077|p5077|Low Income Taxpayer Clinics (LITC) Pro Bono Panel Recruitment
        P|5078|p5078|Assurance Testing System (ATS) Guidelines for Modernized e-File (MeF) Business Submissions
        P|5080|p5080|Form 4137 Compliance Program Frequently Asked Questions
        P|5082|p5082|What You Should Know About Chapter 13 Bankruptcy and Delinquent Tax Returns
        P|5084|p5084|IRS Congressional Update Newsletter
        P|5087|p5087fs|VITA/TCE Foreign Student and Scholar Resource Guide
        P|5088|p5088|VITA/TCE Site Coordinator Training
        P|5089|p5089|Credit Unions - Using Volunteer Income Tax Assistance - VITA to serve the community
        P|5089-A|p5089a|Financial Institutions - Using Volunteer Income Tax Assistance - VITA to serve the community
        P|509|p509|Tax Calendars
        P|5090|p5090|Educational Institutions Making a Difference
        P|5091|p5091|Voluntary Compliance for Tax-Exempt and Tax-Credit Bonds
        P|5092|p5092|Fast Track Settlement A Process Resolution of Tax Exempt and Government Entities (TE/GE) Tax Issues
        P|5093|p5093|Healthcare Law Online Resources
        P|510|p510|Excise Taxes
        P|5101|p5101|VITA/TCE Intake/Interview and Quality Review Training
        P|5102|p5102|IRS Social Media - Equipping You
        P|5107|p5107|The IRS Collection Process -- Your Rights and Responsibilities
        P|5108|p5108|Statistics of Income - Corporation Income Tax Returns Line Item Estimates Tax Year 2023
        P|5111|p5111|Gaming Industry Tip Compliance Agreement (GITCA) Benefits to Participants
        P|5112|p5112|Tip Rate Determination Agreement (TRDA) Benefits to Participants
        P|5115|p5115|Municipal Agency Partnering Program
        P|5117|p5117|Forms & Publications Useful Links
        P|5118|p5118|Foreign Account Tax Compliance Act (FATCA) Online Registration User Guide
        P|5120|p5120|Premium Tax Credit
        P|5123|p5123|Got a tax bill you can't pay?
        P|5124|p5124|FATCA XML User Guide
        P|5125|p5125|Large Business & International Examination Process
        P|5136|p5136|IRS Services Guide
        P|5136-A|p5136a|IRS Services for Individuals
        P|5137|p5137|Fringe Benefit Guide
        P|5138|p5138|Quick Reference Guide for Public Employers
        P|5139|p5139|Employee Benefit Plans Explanation Number 14 Section 436 Limitations Defined Benefit Plans
        P|514|p514|Foreign Tax Credit for Individuals
        P|5140|p5140|VITA/TCE Site and Return Reviews for SPEC Partners
        P|5144|p5144|Federal Income Tax and FICA Withholding for Foreign Agricultural Workers with an H-2A Visa
        P|5146|p5146|Employment Tax Returns: Examinations and Appeal Rights
        P|5147|p5147|(FATCA)Foreign Financial Institution(FFI)List Search and Download Tool User Guide
        P|5149|p5149|Making an Administrative Return of Property Claim Under Internal Revenue Code (IRC) Section 6343(d)
        P|515|p515|Withholding of Tax on Nonresident Aliens and Foreign Entities
        P|5152|p5152|Report changes to the Marketplace as they happen
        P|5153|p5153|Appeal Procedures - Adverse Determination Letter on Qualification of a Retirement Plan
        P|516|p516|U.S. Government Civilian Employees Stationed Abroad
        P|5164|p5164|Test Package for Electronic Filers of Affordable Care Act (ACA) Information Returns (AIR)
        P|5164-A|p5164a|Test Package for Electronic Filers of Affordable Care Act (ACA) Information Returns (AIR)
        P|5165|p5165|Guide for Electronically Filing Affordable Care Act (ACA) Information Returns for Software Developers and Transmitters
        P|5166|p5166|VITA/TCE Volunteer Quality Site Requirements
        P|5169|p5169|Taxpayer Bill of Rights
        P|517|p517|Social Security and Other Information for Members of the Clergy and Religious Workers
        P|5170|p5170|Taxpayer Bill of Rights
        P|5172|p5172|Facts about Health Coverage Exemptions
        P|5176|p5176|VITA/TCE Partner Template Toolkit
        P|5179|p5179|BMF Online Payment Agreement Application
        P|5181|p5181|Tax Return Reviews by Mail CP2000, Letter 2030, CP2501, Letter 2531
        P|5186|p5186|Continuing Education (CE) Requirements Chart for Enrollment Renewal
        P|5187|p5187|Affordable Care Act: What you and Your Family Need to Know
        P|5188|p5188|FATCA Metadata XML Schema User Guide
        P|5189|p5189|FATCA Reports International Compliance Management Model (ICMM) Notifications User Guide
        P|519|p519|U.S. Tax Guide for Aliens
        P|5190|p5190|FATCA International Data Exchange Service (IDES) User Guide
        P|5192|p5192|Ten Key Points for Communicating with People with Disabilities
        P|5193|p5193|Preparing your Federal Tax Return: Claiming and Reporting Health Coverage Exemptions
        P|5195|p5195|The Premium Tax Credit and Your Tax Return
        P|5198|p5198|EDUCATION CREDITS Comparing AOTC and LLC
        P|5199|p5199|Tax Preparer Guide to Identity Theft
        P|5200|p5200|Affordable Care Act: What employers need to know
        P|5206|p5206|Plain Writing Act Compliance Report
        P|5208|p5208|Affordable Care Act: Determining if you are an applicable large employer
        P|5209|p5209|Preparing your 2014 Return - the shared responsibility payment
        P|5216|p5216|FATCA Reports International Compliance Management Model (ICMM) Notification XML Schema User Guide
        P|5223|p5223|General Rules & Specifications for Affordable Care Act Substitute Forms 1095-A, 1094-B, 1095-B, 1094-C, and 1095-C
        P|5227|p5227|A Guide to the Annual Filing Season Program
        P|523|p523|Selling Your Home
        P|5230|p5230|Communicating Comfortably with Blind or Visually Impaired Persons
        P|5231|p5231|Key Points for Communicating with People who are Deaf and Hard of Hearing
        P|524|p524|Credit for the Elderly or the Disabled
        P|5241|p5241|IRS Whistleblower Office Fiscal Year Annual Report
        P|5244|p5244|Social Media Toolkit
        P|5245|p5245|Tax Counseling for the Elderly (TCE) Program Terms and Conditions
        P|5247|p5247|Volunteer Income Tax Assistance (VITA) Terms and Conditions
        P|5248|p5248|IRS Form 990-N Electronic Filing System (e-Postcard) User Guide
        P|5249|p5249|Fingerprint Card Instructions for Voluntary Certification of Professional Employer Organizations
        P|525|p525|Taxable and Nontaxable Income
        P|5250|p5250|How to Pay Taxes with Cash at a Retail Partner
        P|5251|p5251|The Whistleblower Claim Process
        P|5252|p5252|eLevy Publication
        P|5258|p5258|Guide for Affordable Care Act (ACA) Information Returns (AIR) Submission Composition and Reference Guide
        P|526|p526|Charitable Contributions
        P|5261|p5261|ITIN Outreach Products
        P|5262|p5262|FATCA QI/WP/WT Application and Account Management User Guide
        P|5264|p5264|Your Exam Rights - The IRS 8300 Examination Process
        P|527|p527|Residential Rental Property (Including Rental of Vacation Homes)
        P|5271|p5271|Complying With Arbitrage Requirements: A Guide for Issuers of Tax-Exempt Bonds
        P|5274|p5274|IRS Free File Fillable Forms User's Guide
        P|5275|p5275|EITC - Earned Income Tax Credit
        P|5279|p5279|Your Pathway to Becoming an Enrolled Agent Starts Here
        P|5286|p5286|National Taxpayer Advocate Purple Book: Compilation of Legislative Recommendations to Strengthen Taxpayer Rights and Improve Tax Administration
        P|529|p529|Miscellaneous Deductions
        P|5293|p5293|Protect Your Clients; Protect Yourself - Data Security Resource Guide for Tax Professionals
        P|5295|p5295|Secure Messaging for Tax Exempt and Government Entities (TEGE)
        P|5296|p5296|Comprehensive Taxpayer Attitude Survey (CTAS) Executive Report
        P|5299|p5299|VITA/TCE Quality Review Refresher
        P|530|p530|Tax Information for Homeowners
        P|5300|p5300|Transfer Pricing Examination Process
        P|5301|p5301|Electronic Federal Tax Payment System - Batch Provider Software User Manual
        P|5303|p5303|Paycheck Checkup
        P|5308|p5308|Guide for Automated Enrollment For Affordable Care Act (ACA) Providers
        P|531|p531|Reporting Tip Income
        P|5310|p5310|VITA/TCE Tax Return Quality Review Job Aid
        P|5313|p5313|Tax Exempt & Government Entities (TE/GE) Program Letter Fiscal Year 2027
        P|5314|p5314|Statistics of Income Transactions of Foreign-Owned Corporations Line Item Estimates
        P|5315|p5315|Information Reporting Advisory Committee Public Report
        P|5316|p5316|Internal Revenue Service Advisory Council Public Report
        P|5319|p5319|LB&I Focus Guide
        P|5323|p5323|Fact Sheet: Filing Season Quality and Oversight Updates for SPEC Partners and Employees
        P|5324|p5324|Fact Sheet: Quality Site Requirements for Alternative Filing Models for SPEC Partners and Employees
        P|5325|p5325|Fact Sheet: Filing Season Training for SPEC Partners and Volunteers
        P|5327|p5327|Employer Credit for Paid Family and Medical Leave
        P|5328|p5328|Statement of Administrative and Constitutional Rights
        P|5331|p5331|Nonprofit Charitable and Other Tax-Exempt Organizations
        P|5332|p5332|Estate Tax Returns Filed for Wealthy Decedents
        P|5335|p5335|IRS History Timeline
        P|5336|p5336|IRS Integrated Modernization Business Plan
        P|5337|p5337|Individual Noncash Charitable Contributions, Tax Year 2023
        P|5338|p5338|Partnerships Returns OneSheet
        P|534|p534|Depreciating Property Placed In Service Before 1987
        P|5341|p5341|The Taxpayer Roadmap
        P|5343|p5343|Helpful Hints for Indian Tribes and Tribal Entities to Avoid Penalties on Federal Tax Deposits and Information Returns
        P|5346|p5346|Instructions for Form 8980, Partnership Request for Modification of Imputed Underpayments Under IRC Section 6225(c)
        P|5347|p5347|Fact Sheet: Quality Statistical Sample (QSS) Review Results for SPEC Partners and Employees
        P|5348|p5348|Get Ready to File
        P|5348-A|p5348a|Get Ready To File Taxes
        P|5349|p5349|Year-Round Tax Planning Is For Everyone
        P|5349-A|p5349a|Year-Round Planning for Taxes
        P|5351|p5351|Unsolicited Proposal Guide
        P|5352|p5352|Individual Income Tax Returns with Small Business Income and Losses, Tax Years 2015-2017
        P|5353|p5353|Fact Sheet: Intake/Interview & Quality Review Policy for SPEC Partners and Employees
        P|5354|p5354|Criminal Tax Bulletin
        P|5356|p5356|IRS Small Business Program
        P|5358|p5358|Fact Sheet: VITA/TCE Training and Site Materials for SPEC Partners and Employees
        P|5360|p5360|Paycheck Checkup using the IRS Tax Withholding Estimator
        P|5361|p5361|Fact Sheet: TaxSlayer Procedural Updates
        P|5362|p5362|Fact Sheet: Continuing Education Credits for VITA/TCE Partners and Volunteers
        P|5364|p5364|Individual Income Tax Gap Estimates Executive Summary
        P|5365|p5365|Tax Gap Map
        P|5366|p5366|Employers May Claim Credit For Providing Paid Family & Medical Leave
        P|5368|p5368|Federal Gift Tax Statistics
        P|5369|p5369|Gig economy and your taxes: things to know
        P|5369-A|p5369a|Gig economy and your taxes
        P|537|p537|Installment Sales
        P|5374|p5374|Fact Sheet: Filing Season 2027: Link & Learn Taxes Certification Reports for SPEC Employees
        P|5375|p5375|How to Upload Documents to the IRS Online Registration System (CPEO)
        P|5376|p5376|VITA Grant Reporting Requirements
        P|5376-A|p5376a|VITA Grant Reporting Requirements
        P|5376-B|p5376b|TCE Grant Reporting Requirements
        P|5377|p5377|Fact Sheet: Practice Lab for VITA/TCE Partners and Volunteers
        P|5378|p5378|Link & Learn Taxes Certification Tests: Getting Started
        P|5379|p5379|Fact Sheet: Frequently Asked Questions - Link & Learn Taxes Volunteer Certification Test for SPEC Partners and Employees
        P|538|p538|Accounting Periods and Methods
        P|5382|p5382|Putting Taxpayers First: IRS Progress Update
        P|5384|p5384|Statistics of Income Program Documentation: Data Items by Forms and Schedules, Program Year 2025
        P|5385|p5385|Individual Information Returns Line Item Estimates
        P|5386|p5386|Frequently Asked Questions Tax Year Link & Learn Taxes and Volunteer Certification Test
        P|5387|p5387|UNAX is Serious
        P|5388|p5388|Bipartisan Budget Act (BBA) Roadmap for Taxpayers
        P|5390|p5390|Instructions for Preparing Administrative Claims for Damages Under Sections 7426(h), 7432, and 7433(a-d), and Request for Costs under Section 7430 Related to these Sections
        P|5392|p5392|The Art Advisory Panel of the Commissioner of Internal Revenue Annual Summary Report
        P|5395|p5395|Fact Sheet for SPEC Partners VITA/TCE Scope and Product Change Requests
        P|5396|p5396|Fact Sheet for VITA/TCE Sites Impacted by Federally Declared Disasters
        P|5396-A|p5396a|Job Aid for VITA/TCE Volunteers Using Form 4852 when Missing the Form W-2 or 1099-R
        P|5396-B|p5396b|Volunteer Income Tax Assistance and Tax Counseling for the Elderly - Casualty Loss Screening Tool
        P|5398|p5398|Adjusted Gross Income Percentiles by State
        P|5399|p5399|Free File
        P|54|p54|Tax Guide for U.S. Citizens and Resident Aliens Abroad
        P|5401|p5401|Join Our Team - The IRS Large Business & International Division
        P|5406|p5406|Overview of Form 1023 E-Filing
        P|541|p541|Partnerships
        P|5411|p5411|Retirement Plans Reporting and Disclosure Requirements
        P|5412|p5412|Warning: Coronavirus Related Scams
        P|5412-G|p5412g|Economic Impact Payment by Prepaid Debit Card
        P|5412-J|p5412j|Economic Impact Payments for Americans Experiencing Homelessness
        P|5412-L|p5412l|Follow IRS Social Media & Sign Up for e-News
        P|5412-S|p5412s|Keep the Economic Impact Payment Notice for Your Tax Records
        P|5414|p5414|Fact Sheet: Minimum Returns Required for Tax Preparation Software for SPEC Partners
        P|5417|p5417|Basic Security Plan Considerations for Tax Professionals
        P|542|p542|Corporations
        P|5420|p5420|Economic Impact Payments and Coronavirus Tax Relief: A Toolkit for Partners
        P|5420-B|p5420b|Economic Impact Payment Non-Filer Step by Step Guide
        P|5421|p5421|Pilot IRS
        P|5423|p5423|Tax-related Identity Theft
        P|5424|p5424|Income Tax Guide for Native American Individuals and Sole Proprietors
        P|5425|p5425|Taxpayer Digital Communication Secure File Sharing - Secure Messaging
        P|5426|p5426|Taxpayer First Act Report to Congress
        P|5427|p5427|Tax scam alert: Signs of tax scams and actions you can take to protect yourself
        P|5427-A|p5427a|Tax scam alert: Signs of tax scams and actions you can take to protect yourself
        P|5428|p5428|Fact Sheet: Becoming a Certifying Acceptance Agent (CAA) for SPEC Partners
        P|5433|p5433|Working Virtually: Part 1 - Security Six
        P|5433-A|p5433a|Working Virtually: Part 2 - Multi-factor authentication
        P|5433-B|p5433b|Working Virtually: Part 3 - Use a Virtual Private Network
        P|5433-C|p5433c|Working Virtually: Part 4 - Avoid Phishing Scams
        P|5433-D|p5433d|Working Virtually: Part 5 - Make a plan for protecting data and reporting theft
        P|5437|p5437|Secure Messaging: A new way to connect with the Independent Office of Appeals
        P|5439|p5439|Municipal Bonds One Sheet
        P|544|p544|Sales and Other Dispositions of Assets
        P|5440|p5440|FEAB Partner Spotlight
        P|5444|p5444|Did You Receive Unemployment Benefits?
        P|5446|p5446|MeF Submission Composition Guide
        P|5447|p5447|How to Close a Sole Proprietorship
        P|5447-A|p5447a|How to Close a Partnership
        P|5447-B|p5447b|How to Close a Corporation
        P|5448|p5448|FY 2026 SB/SE Focus Guide
        P|5450|p5450|VITA/TCE Site Operations
        P|5451|p5451|VITA/TCE Volunteer Orientation
        P|5453|p5453|Information Technology (IT) Annual Key Insight Report Successes and Accomplishments
        P|5455|p5455|Fact Sheet Reporting Data Breaches at VITA/TCE Sites for SPEC Partners
        P|5456|p5456|Agency Financial Report 2026
        P|5461|p5461|Protect personal and financial information online
        P|5461-A|p5461a|Security Summit - Use multi-factor authentication
        P|5461-B|p5461b|Get an Identity Protection PIN
        P|5461-C|p5461c|Businesses should watch out for tax-related scams and implement safeguards
        P|5461-D|p5461d|Tax professionals should review their security protocols
        P|5461-E|p5461e|Be aware of scammers who use fake charities to get sensitive information
        P|5461-F|p5461f|Use digital signatures to submit IRS forms and review account details on secure portal
        P|5462|p5462|Fact Sheet: TaxSlayer Software Ordering Guidance for SPEC Partners
        P|5464|p5464|Conservation Easement Audit Technique Guide
        P|5466|p5466|Ten Reminders To Keep You And Others Safe at VITA/TCE Sites
        P|5467|p5467|Reporting Unemployment Compensation on a Tax Return
        P|5468|p5468|A Closer Look
        P|5468-A|p5468a|A Closer Look
        P|547|p547|Casualties, Disasters, and Thefts
        P|5470|p5470|Overview of Form 1024 E-Filing Course: Text Version
        P|5471|p5471|Fact Sheet: Disclosure and Use of Tax Information - Internal Revenue Code (IRC) 7216 Requirements for VITA/TCE Partners
        P|5473|p5473|Make Chapter 13 bankruptcy plan payments to the IRS more efficiently - pay electronically
        P|5475|p5475|What you need to know about the second Economic Impact Payments
        P|5477|p5477|All taxpayers now eligible for Identity Protection PINs
        P|5478|p5478|IRS Free File available now
        P|5484|p5484|Careers at the IRS - Independent Office of Appeals General Recruitment
        P|5486|p5486|Claiming the Recovery Rebate Credit on a 2020 Tax Return
        P|5486-A|p5486a|It's Not Too Late to Claim the 2020 & 2021 Recovery Rebate Credit When You Don't Normally File a Tax Return
        P|5486-B|p5486b|Claiming the Recovery Rebate Credit on a 2021 Tax Return
        P|5489|p5489|Taxpayers can use 2019 income for Earned Income Tax Credit
        P|5490|p5490|Direct Deposit: Get Your Payments On Time, Every Time
        P|5495|p5495|Retail Audit Technique Guide
        P|5497|p5497|Photographic Requirements for Art, Antiques, Decorative Arts & Other Cultural Properties Reviewed by Art Appraisal Services and The CommissionerÂs Art Advisory Panel
        P|5498|p5498|Individual Retirement Arrangements OneSheet
        P|55-B|p55b|Internal Revenue Service Data Book
        P|550|p550|Investment Income and Expenses
        P|5501|p5501|Getting your shot? Don't miss a financial boost
        P|5503|p5503|Fact Sheet: IRS Loaned Equipment for VITA/TCE Partners
        P|5505|p5505|Domestic Private Foundations
        P|5506|p5506|Volunteer Income Tax Assistance (VITA) High School Symposium
        P|5506-A|p5506a|VITA Volunteer Income Tax Assistance High School College & University
        P|5506-B|p5506b|Volunteer Income Tax Assistance (VITA) College and University Symposium
        P|5508|p5508|Migration Data: Non-migrant and Migrant Returns
        P|5509|p5509|Volunteer Income Tax Assistance (VITA) High School, College & University
        P|551|p551|Basis of Assets
        P|5510|p5510|Corporate Foreign Tax Credit
        P|5514|p5514|What's different about the third Economic Impact Payment
        P|5515|p5515|Third Economic Impact Payments for Americans experiencing homelessness
        P|5515-A|p5515a|Stimulus payments for the Homeless
        P|5519|p5519|Economic Impact Payment: When Someone in Your Family Doesn't have a Social Security Number
        P|5520|p5520|How Businesses Determine if a Worker is an Employee or Independent Contractor
        P|5522|p5522|Construction Industry Audit Technique Guide
        P|5525|p5525|Exempt Organizations Technical Guide TG 3-20 Introduction to Private Foundations & Special Rules Under IRC Section 508
        P|5526|p5526|Exempt Organizations Technical Guide TG 63 Disqualified Persons - IRC Section 4946
        P|5527|p5527|Individual Income Tax Returns, Preliminary Data
        P|5528|p5528|Nonqualified Deferred Compensation Audit Techniques Guide
        P|5530|p5530|IRS Budget in Brief Fiscal Year 2027
        P|5533|p5533|Access Your IRS Individual Online Account
        P|5533-A|p5533a|Tax professionals: Save time with Tax Pro Account
        P|5533-B|p5533b|Manage authorizations in real-time with Tax Pro Account
        P|5533-C|p5533c|Access Your IRS Individual Online Account ePoster
        P|5534|p5534|An Overview of the 2021 Advance Child Tax Credit Payments
        P|5534-A|p5534a|2021 Advance Child Tax Credit Payments start July 15
        P|5534-A-1|p5534a1|2021 Advanced Child Tax Credit Payments start July 15
        P|5534-B|p5534b|Advanced Payments of the 2021 Child Tax Credit - The Basics
        P|5534-D|p5534d|The 2021 Child Tax Credit: Three Steps to Getting Your Advance Payments
        P|5534-E|p5534e|Advance Payments of the Child Tax Credit: Which Online Tool Should I Use
        P|5534-F|p5534f|Advance Child Tax Credit Payments for Americans Experiencing Homelessness
        P|5534-G|p5534g|File a 2021 Tax Return to Get the Remainder of Your 2021 Child Tax Credit
        P|5534-H|p5534h|It's Not Too Late to Claim the 2021 Child Tax Credit Even If You Received Advanced Payments or Didn't File a Tax Return
        P|5536|p5536|Personal Wealth
        P|5537|p5537|IRS Toolkit #2 for Partners: Advance Payments of the 2021 Child Tax Credit
        P|554|p554|Tax Guide for Seniors
        P|5545|p5545|Protect Your Clients: Tips for Tax Pros to Combat Identity Theft
        P|5547|p5547|Job Aid: IRS Over-the-Phone Interpreter (OPI) Service for SPEC Partners, Site Coordinators & Employees
        P|5549|p5549|IRS User Guide: Child Tax Credit Update Portal
        P|555|p555|Community Property
        P|5550|p5550|Real Estate Property Foreclosure and Cancellation of Debt Audit Technique Guide
        P|5551|p5551|Maintaining Section 501(c)(3) Tax-Exempt Status Overview
        P|5554|p5554|The IRS CE 80/20 Rule
        P|5557|p5557|A Guide to Starting a Small Business
        P|5558|p5558|Activities Not Engaged in for Profit Audit Technique Guide Internal Revenue Code Section 183
        P|556|p556|Examination of Returns, Appeal Rights, and Claims for Refund
        P|5561-A|p5561a|We're Hiring - Legal Tax Advisor
        P|5564|p5564|FSA Remote-Self-Prep Tax Benefit Partner Guide
        P|5566|p5566|Fact Sheet: Ordering Procedures for VITA/TCE Training and Site Materials for Partners and Volunteers
        P|5569|p5569|Report of Foreign Bank & Financial Accounts (FBAR) Reference Guide
        P|557|p557|Tax-Exempt Status for Your Organization
        P|5571|p5571|Recruiting Volunteers through the IRS.gov Volunteer Portal for VITA/TCE Partners
        P|5579|p5579|Exempt Organizations Technical Guide TG 3-21: Private Operating Foundations - IRC Section 4942(j)(3)
        P|5580|p5580|Exempt Organizations Technical Guide TG 57 Taxes on Net Investment Income IRC Section 4940
        P|5581|p5581|Exempt Organizations Technical Guide TG 59 Taxes on Foundation Failure to Distribute Income IRC 4942
        P|5582|p5582|Exempt Organizations Technical Guide TG 60 Taxes on Excess Business Holdings IRC 4943
        P|5583|p5583|Exempt Organizations Technical Guide TG 64 Application of Taxes on Denial of Exemption to Certain Foreign Organizations - IRC Section 4948
        P|5584|p5584|Exempt Organizations Technical Guide TG 61 Excise Taxes on Investments which Jeopardize Charitable Purposes IRC 4944
        P|5585|p5585|Child-Related 2021 Tax Credits
        P|5586|p5586|Base Erosion and Anti-Abuse Tax (BEAT)
        P|5588|p5588|Exempt Organizations Technical Guide TG 45 Suspension of Tax-Exempt Status of Terrorist Organizations under IRC 501(p)
        P|5589|p5589|FY21 OMB 1545-0123 Rebaseline
        P|559|p559|Survivors, Executors, and Administrators
        P|5590|p5590|Exempt Organizations Technical Guide TG 62: Excise Taxes on Taxable Expenditures under IRC 4945
        P|5592|p5592|Troubleshooting Tips for LB&I Audits TDC SFS-SM
        P|5593|p5593|FAQs For LB&I Audits - TDS SFS-SM
        P|5594|p5594|Standard Postal Service State Abbreviations and ZIP Codes
        P|560|p560|Retirement Plans for Small Business (SEP, SIMPLE, and Qualified Plans)
        P|5601|p5601|Foreign Controlled Domestic Corporations
        P|5602|p5602|Attorneys Audit Technique Guide
        P|5603|p5603|Child Care Provider Audit Technique Guide
        P|5607|p5607|You could receive a tax refund even if youÂre not required to file
        P|561|p561|Determining the Value of Donated Property
        P|5610|p5610|How to Report Suspected Abusive Tax Promotions or Preparers
        P|5614|p5614|Exempt Organizations Technical Guide TG 3-22 Termination of Private Foundation Status IRC 507
        P|5615|p5615|IRC Section 48A and 48B Audit Technique Guide Advanced Coal and Gasification Project Credits
        P|5616|p5616|Exempt Organizations Technical Guide TG 58 Excise Taxes on Self-Dealing under IRC 4941
        P|5627|p5627|Exempt Organizations Technical Guide TG 23 Religious and Apostolic Associations IRC 501(d)
        P|5629|p5629|Fact Sheet: TaxSlayer Pro Closeout/Backup Procedures for SPEC Partners
        P|5632|p5632|Overview of Form 1024 E-Filing Course: Text Version
        P|5633|p5633|Over-The-Phone Interpreter (OPI) Languages Represented
        P|5637|p5637|The Office of Professional Responsibility's Accomplishment Report
        P|5638|p5638|The Office of Professional Responsibility's Annual Report
        P|5640|p5640|Tax Withholding Estimator: A powerful online tool for small businesses
        P|5641|p5641|Knowledge Management at the IRS
        P|5642|p5642|Which employers are eligible for the work opportunity tax credit
        P|5643|p5643|Virtual Currency
        P|5644|p5644|E-File is Available for Federal Payroll Tax Forms
        P|5645|p5645|Transactions of Foreign-Owned Domestic Corporations
        P|5646|p5646|Annual Filing Season Program Participants Continuing Education Requirements
        P|5647|p5647|Petroleum Refining Audit Technique Guide
        P|5648|p5648|Security Summit Membership Criteria
        P|5648-A|p5648a|Security Summit Required Criteria and Qualification 'Statement of Interest'
        P|5649 (PR)|p5649pr|Many Residents of Puerto Rico Are Newly Eligible for the Child Tax Credit (Puerto Rico)
        P|5650 (PR)|p5650pr|More families in Puerto Rico can now receive a tax credit of up to $3,600 for each qualifying child (Puerto Rico)
        P|5651|p5651|Still need to File a 2022 Tax Return?
        P|5652|p5652|Oil & Gas Audit Technique Guide
        P|5653|p5653|Cost Segregation Audit Technique Guide
        P|5654|p5654|Country-by-Country Report, Tax Year 2023
        P|5655|p5655|Statistics of Income - Corporate Income Tax Returns
        P|5658|p5658|Expanded IRS voice bot options help taxpayers set up or modify a payment plan
        P|5666|p5666|Not required to File a tax return?
        P|5681|p5681|The General Records Schedules
        P|5682|p5682|Records Control Schedules
        P|5683|p5683|VITA/TCE Handbook for Partners and Site Coordinators
        P|5697|p5697|IRS provides automatic penalty relief to most people and businesses who file certain 2019 and 2020 returns late
        P|570|p570|Tax Guide for Individuals With Income From U.S. Territories
        P|5708|p5708|Creating a Written Information Security Plan for your Tax & Accounting Practice
        P|5709|p5709|How to Create a Written Information Security Plan for Data Safety
        P|571|p571|Tax-Sheltered Annuity Plans (403(b) Plans) For Employees of Public Schools and Certain Tax-Exempt Organizations
        P|5710|p5710|Exempt Organizations Technical Guide TG 6 IRC 501(c)(6) Business Leagues
        P|5712|p5712|Capitalization of Tangible Property Audit Technique Guide
        P|5713|p5713|Due Diligence Interviews: Steps to Success
        P|5717|p5717|Information Returns Intake System (IRIS) Taxpayer Portal User Guide
        P|5718|p5718|Information Returns Intake System (IRIS) Electronic Filing Application to Application (A2A) Specifications
        P|5719|p5719|Information Returns Intake System (IRIS) Test Package for Information Returns
        P|5724|p5724|Credit for Used Clean Vehicles
        P|5724-A|p5724a|Credit for Clean Vehicles
        P|5724-B|p5724b|Credit for Commercial Clean Vehicles
        P|5724-D|p5724d|Credit for Previously Owned Clean Vehicles
        P|5724-E|p5724e|Credit for Clean Vehicles
        P|5724-F|p5724f|Credit for Commercial Clean Vehicles
        P|5724-G|p5724g|Clean Vehicle Credit Reference Chart
        P|5724-H|p5724h|Commercial Clean Vehicle Reference Chart
        P|5724-I|p5724i|Clean Vehicle Credits Toolkit
        P|5726|p5726|Individual Taxpayer Identification Number Acceptance Agents Training
        P|5726|p5726-2025-03-00|Individual Taxpayer Identification Number Acceptance Agents Training
        P|5727|p5727|Exempt Organizations Technical Guide TG 17 Supplemental Unemployment Benefit Trusts
        P|5728|p5728|Leadership Development And Support Office Outreach
        P|5729|p5729|Exempt Organizations Technical Guide TG 0: Technical Guide Overview
        P|5730|p5730|Exempt Organizations Technical Guide TG 3-4: Exempt Purposes - Scientific - IRC Section 501(c)(3)
        P|5731|p5731|Start e-filing Forms 1099 with the Information Returns Intake System
        P|5731-B|p5731b|Are you making money selling things or by providing a service?
        P|5735|p5735|Federal Employee/Retiree Delinquency Initiative (FERDI)
        P|5743|p5743|Taxpayer Compliance Burden
        P|5744|p5744|Estate Tax Returns, Year of Death 2022
        P|575|p575|Pension and Annuity Income
        P|5774|p5774|Entertainment Audit Technique Guide
        P|5776|p5776|Free Tax Return Preparation and Filing
        P|5780|p5780|Exempt Organizations Technical Guide TG 1 Instrumentalities of the United States, Government Corporations, and Federal Credit Unions - IRC 501(c)(1)
        P|5781|p5781|Exempt Organizations Technical Guide TG 3-3 Exempt Purpose, Charitable IRC 501(c)(3)
        P|5783|p5783|The Underpayment Tax Gap for Tax Years 2014-2016
        P|5784|p5784|Estimation of the Underreporting Tax Gap for Tax Years 2014Â2016: Methodology
        P|5785|p5785|The Individual Income Tax and Self-Employment Tax Nonfiling Tax Gaps for Tax Years 2014-2016
        P|5786|p5786|The Net Tax Gap for Tax Years 2014-2016
        P|5788|p5788|IRS Report to Congress: Inflation Reduction Act §10301(1)(B) IRS-run Direct e-File Tax Return System
        P|5789|p5789|Child and Dependent Care Credit
        P|5792|p5792|Small Businesses & Tax-Exempt Organizations: Beware of Tax Credit Scams!
        P|5797|p5797|Home Energy Tax Credits
        P|5800|p5800|Small Business/Self Employed Partnership Job Aid
        P|5801|p5801|Tools & Resources for Small Businesses
        P|5801-A|p5801a|Tips & Resources for Military Spouse Entrepreneurs
        P|5802|p5802|Divorce & Taxes Checklist
        P|5803|p5803|Management Quarterly Update FY 2025 Q4
        P|5811|p5811|Child Tax Credit (CTC)
        P|5812|p5812|Tax-Exempt Organizations Unrelated Business Income Tax
        P|5814|p5814|Alternative Media Center (AMC) Making Accessibility a Reality
        P|5815|p5815|Prohibited Items
        P|5817|p5817|Elective Pay Overview
        P|5817-A|p5817a|Elective Pay for Rural Electric Cooperatives
        P|5817-B|p5817b|Elective Pay for U.S. Territorial Governments
        P|5817-C|p5817c|Elective Pay for Alaska Native Corporations
        P|5817-D|p5817d|Elective Pay for Tax-Exempt Organizations
        P|5817-E|p5817e|Elective Pay for State and Local Governments
        P|5817-F|p5817f|Elective Pay for Indian Tribal Governments
        P|5817-G|p5817g|Clean Energy Tax Incentives: Elective Pay-Eligible Tax Credits
        P|5818|p5818|High-Income Tax Returns
        P|5819|p5819|Individual Income Tax Return Data, Form 1040, Schedule E, Partnerships and S Corporations Net Income (Less Loss)
        P|5827|p5827|Understanding your IRS Debt and Passport Certification
        P|5828|p5828|Secure Messaging: A new way to connect with the IRS
        P|583|p583|Starting a Business and Keeping Records
        P|5830|p5830|Modernized e-File (MeF) IS State and Trading Partners Reference Guide
        P|5832|p5832|Energy Efficient Commercial Buildings Deduction
        P|5833|p5833|Exempt Organizations Technical Guide TG 3-10: Disqualifying and Non-Exempt Activities - Trade or Business Activities IRC Section 501(c)(3)
        P|5834|p5834|Exempt Organizations Technical Guide TG 44: Qualified Tuition Program IRC Section 529
        P|5835|p5835|Exempt Organizations Technical Guide TG 65: Excise Taxes - Excess Benefit Transactions - IRC Section 4958
        P|5838|p5838|VITA/TCE Intake/Interview and Quality Review Handbook
        P|5839|p5839|IRS Digital Assets Initiative Overview
        P|584|p584|Casualty, Disaster, and Theft Loss Workbook (Personal-Use-Property)
        P|584-B|p584b|Business Casualty, Disaster, and Theft Loss Workbook
        P|5843|p5843|Exempt Organizations Technical Guide TG 5: Labor, Agricultural, and Horticultural Organizations IRC Section 501(c)(5)
        P|5845|p5845|Do you need a new Employer Identification Number?
        P|5850|p5850|Got Kids? Welcome Back to School!
        P|5851|p5851|New Parents Check eligibility for these tax credits and deductions
        P|5851-B|p5851b|Adoption tax credit
        P|5854|p5854|5 Things to Know About Divorce and Taxes
        P|5855|p5855|Inflation Reduction Act (IRA): Prevailing Wage & Registered Apprenticeship Overview
        P|5858|p5858|Educational assistance programs can be used to help pay workers' student loans
        P|5859|p5859|Exempt Organizations Technical Guide TG 3-1: Overview, Applications, Exemption Requirements - IRC Section 501(c)(3)
        P|5861|p5861|Exempt Organizations Technical Guide TG 13: Cemetery Companies IRC Section 501(c)(13)
        P|5862|p5862|Energy Credits Online: Register for Energy Credits Online
        P|5863|p5863|A Step-By-Step Guide For New and Used Clean Vehicle Dealers And Sellers For The Energy Credits Online
        P|5864|p5864|New and Previously Owned Clean Vehicle Credit Time of Sale Reporting with Energy Credits Online
        P|5864-A|p5864a|New and Previously Owned Clean Vehicle Credit Time of Sale Reporting with Energy Credits Online
        P|5865|p5865|Clean Vehicle Credit Transfer
        P|5866|p5866|NEW Clean Vehicle Tax Credit Checklist
        P|5866-A|p5866a|USED Clean Vehicle Tax Credit Checklist
        P|5867|p5867|Clean Vehicle Dealer and Seller Energy Credits Online Registration User Guide
        P|5867-A|p5867a|Inflation Reduction Act (IRA) New and Used Clean Vehicle Time-of-Sale Reporting User Guide
        P|5867-B|p5867b|Clean Vehicle Dealer and Seller Energy Credits Online Registration: Return Vehicles (For Dealers)
        P|5868|p5868|Starting a new business? Choose a business structure
        P|5869|p5869|Federal Tax Compliance Research: Tax Gap Projections
        P|587|p587|Business Use of Your Home
        P|5870|p5870|Federal Tax Compliance Research: Tax Gap Projections Maps
        P|5876|p5876|VITA/TCE Foreign Student and Scholar Volunteer Training Guide
        P|5878|p5878|Help Taxpayers Select a Preferred Language
        P|5883|p5883|SPEC Over-the-Phone Interpreter (OPI) Service Training
        P|5884|p5884|Elective Pay and Transfer Election Pre-Filing Registration User Guide
        P|5885|p5885|Tax Security Awareness Tips & Resources
        P|5886|p5886|Clean Energy Tax Incentives for Businesses
        P|5886-A|p5886a|Clean Energy Tax Incentives for Individuals
        P|5886-B|p5886b|Clean Energy Efficiency Incentives and Residential Real Estate Properties
        P|5887|p5887|Employee Retention Credit Eligibility Checklist: Help with avoiding or resolving an incorrect claim
        P|5888|p5888|IRS Certificate of Completion Instructions
        P|5889|p5889|Ad Astra: Over-The-Phone Interpreter
        P|5891|p5891|Tax Exempt Organization Search (TEOS) Dataset Guide
        P|5893|p5893|Exempt Organizations Technical Guide TG 14: State-Chartered Credit Unions and Mutual Reserve Funds – IIRC Section 501(c)(14)
        P|5894|p5894|Exempt Organizations Technical Guides TG 48: Unrelated Business Income Tax
        P|5896|p5896|Introduction to Taxpayer Digital Communication (TDC) Secure File Sharing - Secure Messaging (SFS-SM)
        P|5899|p5899|Clean Vehicle Credit Transfer: Information you need to provide to the registered dealer
        P|590-A|p590a|Contributions to Individual Retirement Arrangements (IRAs)
        P|590-B|p590b|Distributions from Individual Retirement Arrangements (IRAs)
        P|5900|p5900|Important Information for Consumers Transferring Clean Vehicle Tax Credits
        P|5901|p5901|Return on Investment: Re-Examining Revenue Estimates for IRS Funding
        P|5902|p5902|Clean Energy Authorization Permission Management
        P|5903|p5903|IRIS App for TCC Tutorial
        P|5904|p5904|IRS Business Tax Account
        P|5904-A|p5904a|Business Tax Account ePoster
        P|5905|p5905|Information for Consumers Purchasing a New or Used Clean Vehicle
        P|5911|p5911|IR App for TCC Tutorial
        P|5913|p5913|Low-Income Housing Credit Agencies Report of Noncompliance or Building Disposition Audit Technique Guide
        P|5914|p5914|IRS Discovery Flyer (As part of the IRS Tax Forum)
        P|5914-A|p5914a|IRS Discovery (IRS Nationwide Tax Forum Flyer)
        P|5916|p5916|File for free with IRS Direct File
        P|5917|p5917|IRS Direct File - What you need to Know
        P|5918|p5918|Continuing Education Provider Program Numbering Sequence
        P|5921|p5921|Exempt Organizations Technical Guide TG 8: Fraternal Beneficiary Societies and Domestic Fraternal Societies - IRC Section 501(c)(8) and IRC Section 501(c)(10)
        P|5924|p5924|Tips to Help Small Businesses Choose a Tax Preparer
        P|5925|p5925|The ERISA Filing Acceptance System II (EFAST2) Dataset Guide
        P|5926|p5926|Exempt Organizations Business Master File (EOBMF) Extract Dataset Guide
        P|5927|p5927|The Political Organization Filing and Disclosure (POFD) Dataset Guide
        P|5930|p5930|E-file is the best way to go for Form 8038-CP filers
        P|5931|p5931|Pharmaceutical Industry Research Credit Audit Technique Guide
        P|594|p594|The IRS Collection Process
        P|5945|p5945|Affordable Care Act (ACA) App for TCC Tutorial
        P|5949|p5949|Helpful Tips to file with IRS Direct File
        P|595|p595|Capital Construction Fund for Commercial Fishers
        P|5951|p5951|IRS Form 1099-K MYTHS vs FACTS
        P|5952|p5952|Are you ready to file with IRS Direct File?
        P|5953|p5953|IRS Careers - Privacy, Governmental Liaison and Disclosure
        P|5958|p5958|Clean Vehicle Qualified Manufacturer Registration User Guide
        P|596|p596|Earned Income Credit (EIC)
        P|5961|p5961|Protect your business from tax scams
        P|5962|p5962|Split Dollar Life Insurance Guide Audit Technique Guide
        P|5964|p5964|Employer-Provided Childcare Tax Credit
        P|5965|p5965|National Small Business Week
        P|5967|p5967|Energy Efficient Home Improvements Credit (25C)
        P|5968|p5968|Important Information for Consumers: Residential Clean Energy Credit (25D)
        P|5969|p5969|IRS Direct File Pilot Program: Filing Season 2024 After Action Report
        P|597|p597|Information on the United States-Canada Income Tax Treaty
        P|5970|p5970|Extending the FBAR Penalty Assessment Period
        P|5971|p5971|Tax resources for members of the military and veterans
        P|5973|p5973|Should I visit a Taxpayer Assistance Center?
        P|5975|p5975|Golden Parachute Payments Guide
        P|5976|p5976|How to claim an Energy Efficient Home Improvement tax credit RESIDENTIAL ENERGY PROPERTY
        P|5977|p5977|How to claim a Residential Clean Energy tax credit
        P|5978|p5978|How to claim an Energy Efficient Home Improvement tax credit HOME ENERGY AUDIT
        P|5979|p5979|How to claim an Energy Efficient Home Improvement tax credit EXTERIOR DOORS, WINDOWS, SKYLIGHTS AND INSULATION MATERIALS
        P|598|p598|Tax on Unrelated Business Income of Exempt Organizations
        P|5982|p5982|Partner Promotion Bundle 2024 Clean Energy Credits
        P|5983|p5983|IRA Prevailing Wage and Apprenticeship Requirements
        P|5992|p5992|Equity (Stock) - Based Compensation Audit Technique Guide
        P|5993|p5993|Educational Assistance Program (Sample)
        P|5998|p5998|Do you qualify for the Earned Income Tax Credit?
        P|6002|p6002|Information for Heirs of Special Use Valuation Property
        P|6008|p6008|Office of the Chief Operating Officer Student Volunteer Program
        P|6009|p6009|Office of Governmental Liaison
        P|6011|p6011|Refundable Tax Credits Bundle
        P|6012|p6012|Annual Federal Tax Refresher (AFTR) Course Comprehension Test Parameters
        P|6014|p6014|Section 162(m) Audit Technique Guide
        P|6015|p6015|Exempt Organizations Technical Guide TG 3-31: Foundation Classification - Type I Supporting Organizations - IRC Section 509(a)(3)
        P|6016|p6016|Exempt Organizations Technical Guide TG 3-32: Foundation Classification - Type II Supporting Organizations - IRC Section 509(a)(3)
        P|6017|p6017|Exempt Organizations Technical Guide TG 3-33: Foundation Classification - Type III Supporting Organizations - IRC Section 509(a)(3
        P|6020|p6020|IRS HBCU Week Hiring Event
        P|6021|p6021|LB&I Organization Chart
        P|6022|p6022|Completing Form 990-T for Elective Payment Only
        P|6024|p6024|Foreign Recipients of U.S. Income Under Chapter 3 Withholding
        P|6025|p6025|Secure Messaging: Contact the IRS through Secure Messaging User Guide
        P|6026|p6026|2026 Annual Federal Tax Refresher (AFTR) Course
        P|6028|p6028|Businesses and the Alternative Fuel Vehicle Refueling Property Credit
        P|6029|p6029|Tax-Exempt Entities and the Alternative Fuel Vehicle Refueling Property Credit
        P|6030|p6030|Interactions Between the U.S Department of Justice (DOJ) and the Internal Revenue Service (IRS) regarding Restitution Based Assessments (RBA): Common Questions and Answers
        P|6031|p6031|Federal Tax Compliance Research: Tax Gap Projections Methodology
        P|6033|p6033|Guidance on Restrictions during Suspension or Disbarment from Practice Before the Internal Revenue Service
        P|6035|p6035|IRS Direct File Media Guide
        P|6036|p6036|IRS Direct File Outreach Guide
        P|6038|p6038|Excise Tax OneSheet
        P|6041|p6041|Tax Credits for Employers
        P|6045|p6045|Tax-Exempt Entities and the Investment Tax Credit
        P|6046|p6046|Energy Efficient Home Improvement Credit Qualified Manufacturers: Registration Guide
        P|6048|p6048|Fact Sheet: IRS Direct File - SPEC Partner Opportunities for SPEC Partners and Employees
        P|6049|p6049|IRS Toolkit for Partners: Divorce and Taxes
        P|6050|p6050|Fact Sheet: SPEC Quality Oversight Reviews: What to Expect for SPEC Partners
        P|6052|p6052|Excise Tax on Indoor Tanning Services Audit Technique Guide
        P|6054|p6054|Elective Payment and Transferability Eco Tool Features
        P|6055|p6055|Exempt Organizations Technical Guide TG 2: Single-Parent Title-Holding Corporations - IRC Section 501(c)(2)
        P|6056|p6056|Exempt Organizations Technical Guide TG 25: Multiple-Parent Title-Holding Organizations - IRC Section 501(c)(25)
        P|6057|p6057|Taxpayer Digital Communication - Secure Messaging for Businesses
        P|6058|p6058|48(e) Applicant User Guide
        P|6059|p6059|Clean Vehicle Eco Tool Features
        P|6060|p6060|Heavy Highway Vehicle Use Tax Return
        P|6064|p6064|EITC 50th Anniversary
        P|6065|p6065|48E(h) Applicant User Guide
        P|6066|p6066|48E(h) Successor-in-Interest Transfer Request User Guide
        P|6067|p6067|48E(h) Federal Housing List Category 3
        P|6068|p6068|48E(h) Applicant Checklist
        P|6069|p6069|48(e) Low-Income Communities Bonus Credit Program FAQs
        P|6070|p6070|48(e) Low-Income Communities Bonus Credit Program Application Checklist
        P|6072|p6072|Home Energy Credits: Apply to be a Qualified Manufacturer
        P|6074|p6074|IRS Whistleblower Office Operating Plan
        P|6075|p6075|Global Intangible Low-Taxed Income
        P|6076|p6076|Section 250 Deduction for Foreign-Derived Intangible Income and Global Intangible Low-Taxed Income
        P|6079|p6079|Annual Federal Tax Refresher (AFTR) Course Outline
        P|6080|p6080|48(e) Successor-in-Interest Allocation Transfer Request Guide: Low-Income Communities Bonus Credit Program
        P|6081|p6081|Fact Sheet: VITA/TCE Volunteer and Partner Sign Up Form for SPEC Employees and Partners
        P|6082|p6082|Fact Sheet: VITA Locator Tool
        P|6085|p6085|Tax Counseling for the Elderly (TCE) Assistance Listing 21.006 Notice of Funding Opportunity
        P|6086|p6086|Volunteer Income Tax Assistance (VITA) Grant Program
        P|6087|p6087|Cash or Deferred Arrangement (CODA) Listing of Required Modifications and Information Package (LRM)
        P|6088|p6088|Defined Contribution Listing of Required Modifications and Information Package (LRM)
        P|6089|p6089|Earned Income Credit, Paid Preparer and Refund Anticipation Checks
        P|6090|p6090|Assistance for Hostage and Wrongfully Detained Taxpayers
        P|6095|p6095|Your Rights to Records - Respond Directly as a Taxpayer
        P|6096|p6096|Instructions for Form 4461-C, Application for Approval of Standardized or Nonstandardized Pre-Approved 403(b) Plan
        P|6101|p6101|Exempt Organizations Technical Guide TG 3-8: Disqualifying and Non-Exempt Activities, Inurement and Private Benefit - IRC Section 501(c)(3)
        P|6102|p6102|Exempt Organizations Technical Guide TG 3-27: Foundation Classification - State/Municipal Colleges, Governmental Units, and Agricultural Research Organizations - IRC Sections 509(a)(1) and 170(b)(1)(A)(iv), (v), and (ix) and Section 509(a)(4)
        P|6103|p6103|Get Help with Tax Debt
        P|6108|p6108|LITC Notice of Funding Opportunity Brochure
        P|6109|p6109|Exempt Organizations Technical Guide TG 70: Charitable Trusts
        P|6112|p6112|Fact Sheet: Enabling Keyboard Navigation in Safari for SPEC Employees and Volunteers
        P|6113|p6113|Virtual Service Delivery: The Future of Service
        P|6115|p6115|Timber Casualty Loss Audit Technique Guide
        P|6116|p6116|Hardwood Timber Industry Guide Name Audit Technique Guide
        P|6118|p6118|Resources and Information for Tax Professionals
        P|6120|p6120|Individuals Employed by Foreign Governments & International Organizations in the United States
        P|6122|p6122|To Owe or Not to Owe: Resources to Avoid Tax Balances
        P|6123|p6123|Adoption Tax Credit Checklist
        P|6124|p6124|5 Things to Know About the Adoption Tax Credit
        P|6126|p6126|Purchased A New Vehicle?
        P|6127|p6127|Are You An Auto Loan Lender?
        P|6128|p6128|Protect Yourself. Know the Signs of Tax Fraud.
        P|6129|p6129|Bank Secrecy Act (BSA) Metrics
        P|6130|p6130|Adoption Tax Credit
        P|6133|p6133|Do you receive tips or earn overtime pay at work?
        P|6138|p6138|Your Path to Reporting Tax Fraud & Tax Scams
        P|6139|p6139|Stay Alert Report Suspicious Activity
        P|6140|p6140|How Your Tax Bill or Refund May Be Different For the 2025 Tax Year
        P|6142|p6142|Additional Deduction for Seniors
        P|6143|p6143|Instructions for Form 4506-A, Request for Copy of Exempt or Political Organization IRS Form
        P|6144|p6144|One, Big, Beautiful Bill Act Provisions for SPEC Employees and Partners
        P|6147|p6147|ELECTRONIC WAYS: Individuals Can Pay Federal Taxes
        P|6147-A|p6147a|ELECTRONIC WAYS: Individuals Can Receive Tax Refunds
        P|6147-B|p6147b|Do you need to make estimated tax payments?
        P|6147-C|p6147c|How International Taxpayers Can Pay US Federal Taxes
        P|6149|p6149|Calendar Year Return Projections by State
        P|6154|p6154|Earned Income Tax Credit (EITC)
        P|6155|p6155|Amended Individual Income Tax Returns
        P|6160|p6160|IRS Tax Pro Account: The Shift To Paperless
        P|6164|p6164|Frequently asked questions for individuals who expatriate after June 16, 2008
        P|6165|p6165|Defined Benefit Listing of Required Modifications and Information Package (LRM)
        P|6167|p6167|Foreign Filer Transmitter Control Code (TCC) Registration - Quick Steps
        P|6169|p6169|Prevailing Wage and Apprenticeship (PWA) Payments - Interest Computation for Filing Season 2026
        P|6170|p6170|Foreign Filer Transmitter Control Code (TCC) Registration User Guide
        P|6171|p6171|Automatic Exemption from Penalty (AEP)
        P|6172|p6172|Federal Employee/Retiree Tax Compliance Guide
        P|6174|p6174|Statistics of Income, Estates and Trusts, 2019 and 2022
        P|6181|p6181|Understanding Trump Accounts: Working Families Tax Cuts (Handout Card)
        P|6185|p6185|Easier Access to IRS Services
        P|6186|p6186|Calendar Year Return Projections for the United States and IRS Campuses 2026 Update
        P|6186-A|p6186a|Calendar Year Projections for the United States and IRS Campuses
        P|6187|p6187|Calendar Year Projections of Individual Returns by Major Processing Categories
        P|6187-A|p6187a|Calendar Year Projections of Individual Returns by Major Processing Categories
        P|6188|p6188|Secure Access to IRS Services, When You Need Them
        P|6194|p6194|Access Your IRS information
        P|6195|p6195|Before You Download
        P|6196|p6196|Charitable Contribution Deduction Tips for Non-Itemizers
        P|6202|p6202|Tax Compliance Report Reference Guide
        P|6203|p6203|Employer-Provided Child Care Credit Expanded for Working Families Tax Cuts (WFTC)
        P|6206|p6206|Instruction for Form 4506-B, Request for a Copy of Exempt Organization IRS Application or Letter
        P|6209|p6209|Stay Alert. Protect Your Tax Information. Report Tax Fraud and Scams.
        P|6210|p6210|Key Working Families Tax Cuts Provisions
        P|6212|p6212|Estate Tax Returns, Year of Death 2022
        P|6215|p6215|Individual Information Return Form W-2 Income Category Expansion, Tax Years 2021 - 2023
        P|6292|p6292|Fiscal Year Return Projections for the United States: 2026 - 2033, Fall 2026
        P|6292-A|p6292a|Fiscal Year Return Projections for the United States: 2026 - 2033
        P|6388|p6388|Employee Benefit Plans: Explanation No. 1 Minimum Participation Standards
        P|6389|p6389|Employee Benefit Plans: Explanation No. 2 Minimum Vesting Standards Defined Contribution Plan
        P|6391|p6391|Employee Benefit Plans: Explanation No. 3 Joint and Survivor Determination of Qualification
        P|6392|p6392|Employee Benefit Plans: Explanation No. 4 Miscellaneous Provisions
        P|6393|p6393|Employee Benefit Plans: Explanation No. 5 Safe Harbor Nondiscrimination Requirements Defined Contribution Plans
        P|6511|p6511|Independent Office of Appeals Focus Guide
        P|6961|p6961|Calendar Year Projections of Information and Withholding Documents for the United States and IRS Campuses
        P|6961-A|p6961a|Calendar Year Projections of Information and Withholding Documents for the United States and IRS Campuses Statistics
        P|7001|p7001|Employee Benefit Plans: Explanation No. 6 Limitations on Contributions and Benefits
        P|7002|p7002|Employee Benefit Plans: Explanation No. 7 Top-Heavy Requirements
        P|7003|p7003|Employee Benefit Plans Explanation Number 8 Employee Leasing
        P|7004|p7004|Employee Benefit Plans Explanation Number 9 Required Distributions
        P|7005|p7005|Employee Benefit Plans: Explanation No. 10, Affiliated Service Groups
        P|721|p721|Tax Guide to U.S. Civil Service Retirement Benefits
        P|7334|p7334|Employee Benefit Plans Explanation Number 11 Employee and Matching Contributions
        P|7335|p7335|Employee Benefit Plans Explanation No. 12 Section 401(k) Requirements
        P|783|p783|Instructions on How to Apply for Certificate of Discharge from Federal Tax Lien
        P|784|p784|Instructions on How to Apply for a Certificate of Subordination of Federal Tax Lien
        P|785|p785|Purchase Money Mortgages and Subordination of the Federal Tax Lien
        P|786|p786|Instructions for Preparing Notice of Nonjudicial Sale of Property and Application for Consent to Sale
        P|794|p794|Favorable Determination Letter
        P|7950|p7950|Form 945 Filing Compliance for Withholding Reported on Non-Wage Information Returns
        P|7951|p7951|Backup Withholding Due To Missing Payee TIN
        P|850 (en-ht)|p850enht|English-Haitian Glossary of Words and Phrases
        P|850 (en-ko)|p850enkr|English-Korean Glossary of Words and Phrases
        P|850 (en-ru)|p850enru|English-Russian Glossary of Words and Phrases
        P|850 (en-vie)|p850envn|English-Vietnamese Glossary of Words and Phrases
        P|892|p892|How to Appeal an IRS Determination on Tax-Exempt Status
        P|901|p901|U.S. Tax Treaties
        P|904|p904|Estate & Gift Tax Interrelated Computations
        P|907|p907|Tax Highlights for Persons With Disabilities
        P|908|p908|Bankruptcy Tax Guide
        P|915|p915|Social Security Benefits and Equivalent Railroad Retirement Benefits
        P|925|p925|Passive Activity and At-Risk Rules
        P|926|p926|Household Employer's Tax Guide
        P|936|p936|Home Mortgage Interest Deduction
        P|938|p938|Real Estate Mortgage Investment Conduits (REMICs) Reporting Information
        P|939|p939|General Rule for Pensions and Annuities
        P|946|p946|How To Depreciate Property
        P|947|p947|Practice Before the IRS and Power of Attorney
        P|957|p957|Reporting Back Pay and Special Wage Payments to the Social Security Administration
        P|962|p962|Life's a little easier with EITC
        P|963|p963|Federal - State Reference Guide: A Federal-State Cooperative Publication
        P|966|p966|Electronic Choices to Pay All Your Federal Taxes
        P|969|p969|Health Savings Accounts and Other Tax-Favored Health Plans
        P|970|p970|Tax Benefits for Education
        P|971|p971|Innocent Spouse Relief
        P|972|p972|Child Tax Credit
        P|974|p974|Premium Tax Credit (PTC)
        P|976|p976|Disaster Relief
        P|TD CIR 230|pcir230|Regulations Governing Practice before the Internal Revenue Service
        """
}
