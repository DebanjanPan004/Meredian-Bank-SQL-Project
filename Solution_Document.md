# MERIDIAN CREST BANK · HUBBALLI ZONE
## One Loan Book, Two Answers — Solution Document

**Submission Format:** Google Drive folder link, submitted by the Scrum Master through the submission form sent to their SRM email ID  
**Team Name:** [Enter Team Name]  
**Team Members & Roles:** [Enter 4 Member Names – Roles – SRM Email IDs; mark Scrum Master]  
**Google Drive Folder Link:** [Paste Drive Link – Anyone with the link, Viewer]  
**Demo Video (15 min):** [Demo_Video.mp4 in the Drive folder]  
**Date of Submission:** 28/11/2026  
**Deadline:** 7:00 PM IST, Saturday, 28 November 2026  

---

## Submission Details

| Item | Details |
|---|---|
| Team Name | [Enter Team Name] |
| Google Drive Folder Link | [Paste Google Drive Folder Link – Anyone with the link, Viewer] |
| Date of Submission | 28/11/2026 |

### Team Members & Roles

| # | Role | Questions | Member Name | SRM Email ID | Scrum Master? |
|---|---|---|---|---|---|
| 1 | Data Build & Reconciliation | 0.1, 1.1, 1.2 | [Member 1 Name] | [member1@srmist.edu.in] | [Yes / No] |
| 2 | Data Cleaning & Identity | 1.3 – 1.8 | [Member 2 Name] | [member2@srmist.edu.in] | [Yes / No] |
| 3 | Loan Book Analysis | 2.1 – 2.4 | [Member 3 Name] | [member3@srmist.edu.in] | [Yes / No] |
| 4 | Model & Dashboard | 3.1 – 3.5 | [Member 4 Name] | [member4@srmist.edu.in] | [Yes / No] |

---

## 1. Executive Summary

| Item | Your answer |
|---|---|
| True gross NPA ratio (%) | 3.73 |
| True NPA amount (₹ crore) | 36.33 |
| Why Finance's figure was wrong | Finance copied stale CBS asset flags (understating by 1.59 crore net) and ignored the RBI borrower-wise contagion rule (missing 4.72 crore across co-loans). |
| Why Risk's figure was wrong | Risk ignored CASH, UPI, and NEFT catch-up payments after NACH bounces (+6.24 crore), trusted 15 false vendor name matches (+0.70 crore), and missed 113 true cross-bank duplicates (-0.19 crore). |
| Recommendation 1 | Deploy the 25 recovery officers proportionally by NPA + SMA-2 exposure across the top 14 branches (24.76 crore, 60.00% of at-risk book; 13 in Belagavi). |
| Recommendation 2 | Suspend local lending powers at 10 branches failing NPA >= 6.00%, 6M collection efficiency < 90.00%, or >= 10 over-limit approvals, and freeze month-end rush and Digital PL growth. |
| Recommendation 3 | Before 1 April 2027 (RBI ECL), rebuild the DWH ETL, deploy one daily borrower-wise FIFO DPD engine, convert 967 flat-rate PL records, and remediate 350 bad PANs and 152 uncollateralised MSME loans. |

---

## 2. Scrum Master Report

- **Way of working:** The team split the pipeline sequentially across four owners aligned to the four stages—(1) database build, load, and manifest/warehouse reconciliation, (2) customer cleaning, cross-bank deduplication, loan standardisation, and breach flagging, (3) FIFO DPD computation, Finance/Risk bridge reconciliation, claim testing, and 6-month collection efficiency, and (4) the dynamic Excel provisioning model, 4-panel CRO dashboard, and one-page Board recommendation—with shared reconciliation checkpoints after each stage (`974.51` crore tie-back).
- **Blocker cleared:** Raw `loan_accounts.csv` and `disbursements.csv`/`collateral.csv` failed initial ingestion and numeric checks due to `local_infile` restrictions, mixed date formats (including 5-digit Excel serial dates and `MM/DD/YYYY` vs `DD/MM/YYYY`), UTF-8 `₹` / lakh (`L`) strings, colliding branch codes (`1007`, `1012`, `1019`) across `CBS-M` and `CBS-P`, and two active loans omitted from `loan_accounts.csv`. We unblocked this by building source-aware parsing functions (`fn_clean_amount`, `fn_clean_date`, `fn_title_case`), joining branches on `(source_system, LPAD(branch_code, 4, '0'))`, and recovering the two omitted loans from `cbs_extract_oct2026`.
- **Rehearsal:** [Enter rehearsal date/time and confirm each member's presentation segment from Section 10].

---

## 3. Stage 0: The Database

### A0.1 Build the bank's database

| Item | Your answer |
|---|---|
| Tables created | 18 (`regions`, `branches`, `products`, `officers`, `customers`, `customer_contacts`, `legacy_id_map`, `loan_accounts`, `disbursements`, `collateral`, `emi_schedule`, `repayments`, `nach_mandates`, `finance_npa_oct2026`, `risk_npa_oct2026`, `cbs_extract_oct2026`, `dw_snapshot_oct2026`, `load_manifest`) |
| Primary keys defined | `regions(region_id)`, `branches(ifsc)`, `products(product_code)`, `officers(officer_id)`, `customers(customer_id)`, `customer_contacts(contact_id)`, `legacy_id_map(pavanpur_customer_id)`, `loan_accounts(record_id)`, `disbursements(disbursement_id)`, `collateral(collateral_id)`, `emi_schedule(loan_id, instalment_no)`, `repayments(payment_id)`, `nach_mandates(mandate_id)`, `finance_npa_oct2026(loan_id)`, `risk_npa_oct2026(loan_id)`, `cbs_extract_oct2026(loan_id)`, `dw_snapshot_oct2026(loan_id)`, `load_manifest(file_name)` |
| Foreign keys defined | `branches(region_id) -> regions(region_id)`, `branches(merged_into_ifsc) -> branches(ifsc)`, `officers(home_ifsc) -> branches(ifsc)`, `customer_contacts(customer_id) -> customers(customer_id)` |

#### Load table (one row per file)

| File | Rows Expected | Rows Loaded | Difference |
|---|---:|---:|---:|
| regions.csv | 5 | 5 | 0 |
| branches.csv | 47 | 47 | 0 |
| products.csv | 6 | 6 | 0 |
| officers.csv | 122 | 122 | 0 |
| customers.csv | 7645 | 7645 | 0 |
| customer_contacts.csv | 21745 | 21745 | 0 |
| legacy_id_map.csv | 325 | 325 | 0 |
| loan_accounts.csv | 8266 | 8366 | 100 |
| disbursements.csv | 9655 | 9655 | 0 |
| collateral.csv | 5088 | 5088 | 0 |
| emi_schedule.csv | 161224 | 161224 | 0 |
| repayments.csv | 155741 | 155741 | 0 |
| nach_mandates.csv | 5869 | 5869 | 0 |
| finance_npa_oct2026.csv | 8266 | 8266 | 0 |
| risk_npa_oct2026.csv | 8266 | 8266 | 0 |
| cbs_extract_oct2026.csv | 8266 | 8266 | 0 |
| dw_snapshot_oct2026.csv | 8235 | 8235 | 0 |
| load_manifest.csv | 17 | 17 | 0 |

---

## 4. Stage 1: Can We Trust the Data?

### A1.1 Is everything here?

| Part | Your answer |
|---|---|
| Answer | No. While 16 of 17 manifest-listed CSVs matched expected row counts and control totals, `loan_accounts.csv` arrived with 100 excess rows (duplicates plus 2 missing loans), and the Data Warehouse (`dw_snapshot_oct2026`) failed to load October data completely. |
| Key figures | `loan_accounts`: 8366 loaded vs 8266 expected (+14.27 crore raw excess from 64 `B03` duplicates and 38 `B07` updates; 2 active loans `MCL0105074` and `MCL0105200` worth 0.26 crore omitted). `dw_snapshot_oct2026`: 8235 rows (969.05 crore) vs `cbs_extract_oct2026` 8266 rows (974.51 crore), net -31 loans and -5.46 crore due to 37 missing `CBS-P` loans (5.53 crore), 6 stale extra loans (0.01 crore), and 41 mismatched records (29 balances overstated by 0.05 crore, 12 NPAs marked `STD`). |
| Rule applied | Deduplicated `loan_accounts` by keeping latest `load_timestamp` / `record_id`, recovered the 2 omitted loans from `cbs_extract_oct2026` + schedules + disbursements, and flagged `dw_snapshot_oct2026` as unreliable in `stage1_warehouse_audit`. |
| Script reference | `STAGE 1` Sections `1.1A`, `1.1C` (`stage1_manifest_reconciliation`, `stage1_warehouse_audit`), and `1.5` (`clean_loan_accounts`) in `MeridianCrest_Solution.sql` (lines 276–615, 987–1065). |

#### Findings table for 1.1 and 1.2

| Finding ID | Table | Column | Rows Affected | Rupees (crore) | Cause | Action |
|---|---|---|---:|---:|---|---|
| F-01 | loan_accounts | loan_id, load_batch | 102 | 14.27 | 64 exact `B03` duplicates and 38 `B07` late balance updates retained alongside prior rows | Deduplicated keeping latest `load_timestamp` and `record_id` |
| F-02 | loan_accounts | loan_id | 2 | 0.26 | `MCL0105074` and `MCL0105200` present in `cbs_extract_oct2026` and schedules omitted from extract | Recovered from `cbs_extract_oct2026`, `disbursements`, and `emi_schedule`; flagged |
| F-03 | dw_snapshot_oct2026 | loan_id | 37 | 5.53 | 37 standard `CBS-P` (`PUC`) loans dropped in DWH ETL pipeline | Flagged DWH incomplete; used `cbs_extract_oct2026` and `clean_loan_accounts` |
| F-04 | dw_snapshot_oct2026 | loan_id | 6 | 0.01 | 6 closed/settled loans left stale in DWH snapshot | Flagged in `stage1_warehouse_audit`; excluded from active book |
| F-05 | dw_snapshot_oct2026 | outstanding_principal, cbs_asset_class | 41 | 0.05 | 29 stale balances (+0.05 crore overstated) and 12 NPAs marked `STD` in DWH | Flagged in `stage1_warehouse_audit`; superseded by CBS and Stage 2 DPD |
| F-06 | customers | pan, customer_name | 7645 | 0.00 | 2739 dirty names (`LAST, FIRST`, titles, lowercase, double spaces), 683 spaced/lowercase PANs, 350 unfixable PANs | Normalised names and PANs; set 350 invalid PANs to NULL with explicit reason flags |
| F-07 | customer_contacts | contact_value | 2240 | 0.00 | 2188 `+91`/leading-`0`/spaced mobiles (`CBS-P`), 30 truncated 9-digit mobiles, 22 borrowers sharing 3 agent mobiles | Stripped prefixes/punctuation; flagged 22 customers with no valid mobile and 22 agent-shared numbers |
| F-08 | legacy_id_map | pavanpur_customer_id, meridian_customer_id | 128 | 18.14 | 15 false `NAME`-only vendor matches (0.89 crore) and 113 cross-bank duplicates missed by vendor (17.25 crore) | Refused 15 false matches; recovered 113 true matches via PAN and Name+DOB+Gender |
| F-09 | loan_accounts | sanction_date, first_emi_date, interest_rate, emi_amount | 3526 | 116.26 | Mixed `DD/MM/YYYY`, `MM/DD/YYYY`, `DD-Mon-YYYY`, Excel serial dates; `₹`/`L` text; 519 decimal rates (`88.36` cr); 967 flat-rate PL (`25.67` cr); 20 EMI typos (`2.24` cr) | Standardised dates/amounts/products; scaled 519 decimal rates ×100; flagged 967 flat rates; fixed 20 EMI typos |
| F-10 | loan_accounts | branch_code, sanctioning_officer_id | 864 | 113.28 | 40 truncated 3-digit `CBS-P` codes, colliding codes (`1007`/`1012`/`1019`), 712 closed-branch loans (`75.72` cr), 112 missing officer IDs (`15.27` cr), 152 uncollateralised MSME (`22.30` cr) | Padded codes and joined on `(source_system, branch_code)`; mapped closed branches via `merged_into_ifsc`; flagged missing officer/collateral |

### A1.2 How bad is it?

| Part | Your answer |
|---|---|
| Answer | Data quality problems affect every major table across both core systems: `CBS-P` drives format, unit, date, and flat-rate inconsistencies, while `CBS-M`, `VENDOR`, and `DWH` drive duplicates, missing loans, dummy KYC values, and ETL drops. |
| Key figures | `customers`: 2739 dirty names (`2543` `CBS-P`, `196` `CBS-M`), 683 fixable PANs (`CBS-P`), 350 unfixable PANs (`326` `CBS-P`, `24` `CBS-M`). `customer_contacts`: 2188 dirty mobiles (`CBS-P`), 30 9-digit mobiles (`20` `CBS-M`, `10` `CBS-P`). `loan_accounts`: 102 dupes, 2 omitted, 3526 non-ISO dates (`815` `CBS-M`, `2711` `CBS-P`), 519 decimal rates (`CBS-P`), 967 flat rates (`CBS-P`), 20 EMI typos (`CBS-M`), 112 missing officers (`CBS-M`/`CBS-P`), 712 closed-branch loans. `disbursements` & `collateral`: 3224 and 1682 dirty `CBS-P` rows; 152 MSME loans missing collateral. |
| Rule applied | Catalogued every anomaly by table, column, source system, row count, and rupee exposure before modification inside `data_quality_log`. |
| Script reference | `STAGE 1` Sections `1.1C`–`1.9` in `MeridianCrest_Solution.sql` (lines 519–1419). |

### A1.3 Clean the customer records

| Part | Your answer |
|---|---|
| Answer | Standardised all 7645 customer names, validated PANs and mobile numbers against statutory patterns, fixed all recoverable formatting errors, and isolated unfixable records with explicit reason codes. |
| Key figures | 2739 names cleaned (`2543` `CBS-P`, `196` `CBS-M`). 7295 valid PANs retained (`683` `CBS-P` spaces/case fixed); 350 unfixable PANs (`326` `NULL` in `CBS-P`, `8` truncated 9-char, `6` `NA`, `6` `PANAPPLIED`, `4` dummy `XXXXX0000X` in `CBS-M`). 7623 customers hold valid 10-digit mobiles (`1869` `+91`/`0`/space fixed, `8` rescued from secondary contacts); 22 customers (`16` `CBS-M`, `6` `CBS-P`; 30 raw rows) have unfixable 9-digit numbers; 22 `CBS-M` Branch `1013` customers share 3 agent mobiles. |
| Rule applied | Reordered `CBS-P` `LAST, FIRST`, removed prefixes (`MR./MRS./SMT.`) and trailing dots, and applied Title Case; uppercased and stripped spaces from PANs validating `^[A-Z]{5}[0-9]{4}[A-Z]$` with 4th char `P`/`C`; stripped non-digits and leading `0`/`91` on 11/12-digit mobiles validating `^[6-9][0-9]{9}$`. |
| Script reference | `STAGE 1` Sections `1.1B` (`fn_title_case`) and `1.3` (`clean_customer_contacts`, `clean_customers`) in `MeridianCrest_Solution.sql` (lines 481–783). |

### A1.4 One borrower, one identity

| Part | Your answer |
|---|---|
| Answer | Unified 7645 customer IDs into 7222 real borrowers in the Hubballi Zone by merging 423 verified cross-bank duplicate pairs while refusing 15 false vendor `NAME`-only matches and coincidental collisions. |
| Key figures | 7645 customer IDs -> 7222 real borrowers (`423` duplicate pairs merged: `294` exact valid PAN matches [`216` vendor + `78` missed], `2` vendor PAN matches confirmed by Name+DOB+Gender where `CBS-M` had `NA`/`XXXXX0000X`, `92` vendor Name+DOB matches, and `35` unmapped Name+DOB+Gender matches). Refused: `15` vendor `NAME`-only false matches (`0.89` crore), `1` same-Name+DOB pair with distinct valid PANs, and `4` dummy `XXXXX0000X` customers (`6` pairs). |
| Rule applied | Merged only on identical valid PAN (excluding `XXXXX0000X`) or identical normalised `Name + DOB + Gender` where one PAN is missing; refused `NAME`-only links, conflicting valid PANs, template company names, and shared agent/family mobile numbers, logging every decision in `borrower_identity_pairs` and `borrower_identity_refusals`. |
| Script reference | `STAGE 1` Section `1.4` (`borrower_identity_pairs`, `borrower_identity_refusals`, `borrower_identity_map`) in `MeridianCrest_Solution.sql` (lines 785–947). |

### A1.5 A usable loan book

| Part | Your answer |
|---|---|
| Answer | Built `clean_loan_accounts` with every active loan appearing exactly once, all amounts, rates, tenures, and dates parsed into numeric/`DATE` types, and 100% reconciliation to `cbs_extract_oct2026`. |
| Key figures | 8266 unique loans (8264 deduplicated from `loan_accounts` + 2 recovered from `cbs_extract_oct2026`), `974.51` crore outstanding principal (`₹9,745,135,816.49`), `1229.30` crore sanctioned, `1163.44` crore disbursed; 0 mismatches vs `cbs_extract_oct2026`. |
| Rule applied | Ranked `loan_accounts` by `(load_timestamp DESC, record_id DESC)` keeping `rn = 1`, recovered `MCL0105074` and `MCL0105200` from `cbs_extract_oct2026` + schedules + disbursements, parsed mixed date formats via `fn_clean_date`, rupee/lakh text via `fn_clean_amount`, tenures (`Y`/`M`) to integer months, and 19 product names to 6 codes (`HL`, `LAP`, `VL`, `PL`, `GL`, `MSME`). |
| Script reference | `STAGE 1` Sections `1.1B` and `1.5` (`clean_loan_accounts`) in `MeridianCrest_Solution.sql` (lines 432–479, 987–1065). |

### A1.6 Do the loan terms add up?

| Part | Your answer |
|---|---|
| Answer | Yes, once four systematic anomalies are accounted for: partial disbursements on staged Home Loans, decimal-stored `CBS-P` rates, flat-rate quoting on `CBS-P` Personal Loans, and 20 `CBS-M` EMI digit-transposition typos. |
| Key figures | Out of 8266 loans: `6291` (`719.88` cr) match sanction-amount EMI directly; `467` (`138.11` cr) match staged partial `HL` disbursal; `519` `CBS-P` loans (`88.36` cr, incl. `38` partial `HL`) had decimal rates `< 1` (`0.12` vs `12.00`); `967` `CBS-P` `PL` loans (`25.67` cr) used flat-rate quoting; `20` `CBS-M` loans (`2.24` cr) had EMI typos; `2` recovered loans (`0.26` cr) match `emi_schedule`; `0` unexplained mismatches. |
| Rule applied | Scaled rates `< 1` by `100`, flagged `CBS-P` `PL` as `rate_type = 'FLAT'` with `effective_annual_rate` derived from month-1 `emi_schedule` interest, and corrected the 20 `CBS-M` EMI typos from authoritative `cbs_extract_oct2026` and `emi_schedule`. |
| Script reference | `STAGE 1` Section `1.6` (`clean_loan_accounts` EMI diagnosis logic) in `MeridianCrest_Solution.sql` (lines 1085–1160). |

### A1.7 The right branch and the right money

| Part | Your answer |
|---|---|
| Answer | All 8266 loans map cleanly to the 40 active holding branches, all 9655 payouts and 5088 collateral items are parsed and usable, and 152 secured MSME loans lacking collateral plus 112 loans lacking officer IDs are flagged. |
| Key figures | `712` loans (`75.72` crore) transferred from 7 closed branches (`1027`–`1029`, `0113`–`0115`, `1019`) to active successor branches; `40` `CBS-P` truncated 3-digit branch codes padded; `3224` `disbursements` (`290.36` crore) and `1682` `collateral` rows formatted cleanly; `152` secured `MSME` loans (`22.30` crore) have no collateral record; `112` loans (`15.27` crore) lack `sanctioning_officer_id`. |
| Rule applied | Left-padded branch codes to 4 digits and joined `branches` on `(source_system, branch_code)` to resolve `1007`/`1012`/`1019` collisions, then followed `merged_into_ifsc` for closed branches; parsed payouts/valuations into `clean_disbursements` and `clean_collateral`; flagged `missing_collateral_flag = 1` on unsecured `MSME` loans. |
| Script reference | `STAGE 1` Sections `1.7A` and `1.7B` in `MeridianCrest_Solution.sql` (lines 949–1130). |

### A1.8 Breaches of the bank's lending rules

| Part | Your answer |
|---|---|
| Answer | Flagged 296 distinct loans (`82.80` crore outstanding) that violate at least one bank or RBI lending rule; all 296 were retained in `clean_loan_accounts` with breach flags (`any_breach_flag = 1`). |
| Key figures | Borrower age > 70 at loan maturity: `224` loans (`77.82` crore); Total paid out > amount sanctioned: `31` loans (`3.81` crore, `2.92` crore excess disbursed); Gold loan RBI LTV breach: `22` loans (`0.17` crore; `12` at <=2.5L >85%, `9` at 2.5–5L >80%, `1` at >5L >75%); First EMI due before first payout: `19` loans (`1.00` crore). |
| Rule applied | Evaluated each rule against `borrower_dob`, `loan_end_date`, `total_disbursed`, `sanction_amount_clean`, `first_disb_date`, and `total_valuation_amount`, writing explicit boolean flags and `breach_reasons` without deleting any row. |
| Script reference | `STAGE 1` Section `1.8` in `MeridianCrest_Solution.sql` (lines 1161–1215). |

---

## 5. Data Quality Log Summary

| Table | Problem | Rule Applied | Rows | Rupees (crore) | Fixed / Flagged |
|---|---|---|---:|---:|---|
| loan_accounts | 64 `B03` dupes, 38 `B07` updates, 2 omitted active loans | Deduplicate latest `load_timestamp`/`record_id`; recover 2 from CBS extract | 104 | 14.52 | Fixed |
| dw_snapshot_oct2026 | 37 missing `PUC` loans, 6 stale loans, 41 value/class mismatches | Audit in `stage1_warehouse_audit`; supersede DWH with CBS + Stage 2 DPD | 84 | 5.59 | Flagged |
| customers & contacts | 2739 dirty names, 683 dirty PANs, 350 bad PANs, 2188 dirty + 30 9-digit mobiles, 22 agent-shared | Standardise names, PANs, mobiles; NULL unfixable; flag 22 shared agent mobiles | 5990 | 0.00 | Fixed & Flagged |
| legacy_id_map | 15 false `NAME` matches; 113 cross-bank duplicates missed by vendor | Refuse 15 `NAME`-only matches; merge 113 via PAN and Name+DOB+Gender | 128 | 18.14 | Fixed & Flagged |
| loan_accounts (terms) | 3526 non-ISO dates, 2711 `CBS-P` text fields, 519 decimal rates, 967 flat PL, 20 EMI typos | Parse dates/amounts; scale decimal rates ×100; flag flat PL; fix 20 EMI typos | 3526 | 116.26 | Fixed & Flagged |
| loan_accounts & collateral | 40 3-digit branch codes, 712 closed-branch loans, 112 missing officers, 152 missing MSME coll. | Pad & resolve `(source_system, branch_code)` + `merged_into_ifsc`; flag missing coll./officer | 1016 | 113.28 | Fixed & Flagged |
| disbursements & collateral | 3224 `CBS-P` disbursements and 1682 collaterals with `DD/MM/YYYY` and `₹`/`L` text | Parse to `DATE` and `DECIMAL(14,2)` in `clean_disbursements` & `clean_collateral` | 4906 | 290.36 | Fixed |
| clean_loan_accounts | 4 lending rule breaches (224 age>70, 31 over-disb, 22 gold LTV, 19 pre-disb EMI) | Flag in `any_breach_flag` and `breach_reasons`; retain all rows | 296 | 82.80 | Flagged |

### Reconciliation

| | Loans | Rupees (crore) |
|---|---:|---:|
| Raw delivery (`loan_accounts.csv`) | 8366 | 988.78 |
| After cleaning (`clean_loan_accounts`) | 8266 | 974.51 |
| Difference, and why | -100 | -14.27 (removed 64 `B03` duplicates and 38 superseded prior rows before `B07` updates [-14.52 crore], plus recovered 2 omitted active loans `MCL0105074` & `MCL0105200` [+0.26 crore], matching `cbs_extract_oct2026` to the paise at `9745135816.49`). |

---

## 6. Stage 2: How Bad Is the Loan Book, Really?

### A2.1 How late is every loan, really?

| Category | 30 Sep: Loans | 30 Sep: ₹ crore | 31 Oct: Loans | 31 Oct: ₹ crore |
|---|---:|---:|---:|---:|
| Standard | 6506 | 783.45 | 6425 | 773.40 |
| SMA-0 | 1080 | 133.88 | 1105 | 140.19 |
| SMA-1 | 141 | 19.90 | 151 | 19.65 |
| SMA-2 | 48 | 2.04 | 52 | 4.95 |
| NPA | 491 | 35.25 | 533 | 36.33 |
| Total | 8266 | 974.51 | 8266 | 974.51 |

*(Note: 30 Sep `Standard` includes `277` loans whose first EMI fell due in Oct 2026 and were `0` DPD on 30 Sep.)*

**How you calculated days past due (which payments you counted, which you left out, and why):**
We counted only `SUCCESS` payments made on or before the reporting date (`2026-09-30` or `2026-10-31`) and excluded all `12471` `BOUNCED` NACH attempts (`298.45` crore, failed debits) as well as all `1192` `REVERSED` rows (`30.55` crore) together with their linked original `SUCCESS` payments where the reversal occurred on or before the reporting date. Valid payments were allocated FIFO against `emi_schedule.emi_due` from `instalment_no = 1` upward; DPD equals `DATEDIFF(as_of_date, oldest_unpaid_due_date) + 1` (because an unpaid EMI is 1 day past due at the end of its due date) or `0` if fully paid/not yet due. Finally, per the RBI borrower rule, if any loan of a unified `borrower_id` (`7222` borrowers) had `DPD > 90`, all loans of that borrower were classified `NPA`.

### A2.2 Which number is right?

| Item | Your answer |
|---|---|
| True gross NPA ratio (%) | 3.73 |
| True NPA amount (₹ crore) | 36.33 |
| True NPA loans | 533 |

#### Bridge from Finance's figure to the true figure

| Step | Loans | ₹ crore |
|---|---:|---:|
| Finance reported | 413 | 30.02 |
| (-) Cured loans still flagged NPA in CBS | -2 | -0.29 |
| (+) Over-90 DPD loans missed by CBS (`STD` flag stale) | 52 | 1.88 |
| (+) RBI Borrower-Rule contagion missed by Finance | 70 | 4.72 |
| (All steps tie out to exact paise: `300211953.77 - 2902849.23 + 18765687.78 + 47183477.07`) | — | — |
| True figure | 533 | 36.33 |

#### Bridge from the true figure to Risk's figure

| Step | Loans | ₹ crore |
|---|---:|---:|
| True figure | 533 | 36.33 |
| (+) Risk ignored CASH/UPI/NEFT catch-up payments (direct loans) | 40 | 5.46 |
| (+) Risk ignored catch-up contagion on co-loans | 9 | 0.78 |
| (+) Risk trusted 15 false `NAME`-only vendor matches | 15 | 0.70 |
| (-) Risk missed 113 unmapped cross-bank duplicate borrowers | -6 | -0.19 |
| Risk reported | 591 | 43.07 |

**Recommended method for the bank (3 lines):**
Compute DPD daily directly from `emi_schedule` and all unreversed `SUCCESS` `repayments` (across NACH, UPI, NEFT, CASH, and CHEQUE) using FIFO allocation and `DATEDIFF(as_of_date, oldest_unpaid_due_date) + 1`. Aggregate NPA status across the unified `borrower_identity_map` (`7222` verified borrowers) before publishing any MIS or Board figure. Retire stale `cbs_asset_class` manual flags and rebuild the broken `dw_snapshot` ETL so Finance, Risk, and CBS report one identical RBI-compliant number.

### A2.3 Is the bank lending itself into trouble?

#### Movement, September to October (number of loans; rows = category on 30 Sep, columns = category on 31 Oct)

| Sep \ Oct | Standard | SMA-0 | SMA-1 | SMA-2 | NPA |
|---|---:|---:|---:|---:|---:|
| Standard | 6277 | 224 | 0 | 0 | 5 |
| SMA-0 | 143 | 867 | 69 | 0 | 1 |
| SMA-1 | 3 | 14 | 81 | 43 | 0 |
| SMA-2 | 1 | 0 | 1 | 9 | 37 |
| NPA | 1 | 0 | 0 | 0 | 490 |

*(Note: 30 Sep `Standard` combines `6229` active-due Standard loans and `277` loans not yet due by 30 Sep; of those `277`, `270` remained Standard, `4` moved to `SMA-0`, and `3` became `NPA` via borrower contagion.)*

| Claim | Verdict | Evidence |
|---|---|---|
| Month-end lending | Fails | Loans sanctioned in the last 3 days of a month (`2426` loans, ~4x normal daily pace) have `4.85`% NPA (`13.42` crore / `276.49` crore) vs `3.28`% earlier in the month (`22.91` crore / `698.02` crore); the gap holds inside both `CBS-M` (`4.22` vs `3.06`) and `CBS-P` (`6.15` vs `3.73`) at identical average age. |
| Digital-partner lending | Fails | Overall Digital Partner (`479` `CBS-M` `PL` loans, avg age `8.7`m) has `6.71`% NPA vs `3.30`% for `CBS-M` Branch. Within `CBS-M PL`, Digital Partner looks lower at `0-6m` (`1.36` vs `5.53`) due to seasoning lag, then surges to **`14.08`**% NPA (`28.46`% stressed) at `13-24m` vs `9.12`% (`23.27`% stressed) for Branch `PL`. |

### A2.4 Who should the committee worry about?

#### Branches (top five by rupees at stake)

| Branch | Region | Outstanding (₹ crore) | NPA (₹ crore) | Gross NPA % |
|---|---|---:|---:|---:|
| 1013 Belagavi Station Road | Belagavi | 55.07 | 3.31 | 6.01 |
| 0102 Bailhongal Pavanpur Branch | Belagavi | 59.11 | 2.61 | 4.42 |
| 1002 Dharwad Station Road | Hubballi-Dharwad | 58.64 | 2.56 | 4.37 |
| 0101 Chikkodi Pavanpur Branch | Belagavi | 42.95 | 1.64 | 3.81 |
| 1008 Kalghatgi Court Circle | Hubballi-Dharwad | 20.37 | 1.56 | 7.64 |

#### Products

| Product | Outstanding (₹ crore) | NPA (₹ crore) | Gross NPA % |
|---|---:|---:|---:|
| PL | 89.10 | 10.19 | 11.44 |
| MSME | 69.06 | 5.14 | 7.44 |
| GL | 10.73 | 0.55 | 5.16 |
| VL | 101.42 | 4.12 | 4.06 |
| HL | 550.04 | 13.67 | 2.49 |
| LAP | 154.16 | 2.66 | 1.72 |

#### Loans to watch (top five)

| Loan ID | Branch | Product | Days Past Due | Category | Outstanding (₹ crore) |
|---|---|---|---:|---|---:|
| MCL0107678 | 1008 Kalghatgi Court Circle | HL | 200 | NPA | 0.83 |
| MCL0110055 | 1002 Dharwad Station Road | HL | 392 | NPA | 0.80 |
| MCL0103634 | 1013 Belagavi Station Road | HL | 200 | NPA | 0.79 |
| MCL0106209 | 1020 Ron Bus Stand | HL | 139 | NPA | 0.70 |
| MCL0103919 | 1010 Bailhongal Nehru Nagar | HL | 601 | NPA | 0.70 |

*(Largest near-NPA `SMA-2` exposures: `MCL0105195` [1018 Jamkhandi, LAP, 88 DPD, `0.46` cr], `PUC503786` [0105 Belagavi PUCB, HL, 78 DPD, `0.46` cr], `MCL0105109` [1006 Hubballi Old Town, HL, 78 DPD, `0.45` cr], `PUC500538` [0105 Belagavi PUCB, HL, 83 DPD, `0.43` cr], `PUC503213` [0102 Bailhongal PUCB, MSME, 83 DPD, `0.34` cr].)*

**Anything that looks wrong rather than unlucky:**
Three governance red flags point to control failure rather than borrower bad luck: (1) **Branch `1013` Belagavi Station Road & Officer `OF0038` Ravi Badiger**: `OF0038` (`Scale I`) approved **23 of the zone's 40 over-limit loans**, and **22 unrelated `CBS-M` borrowers in Branch `1013`** share just **3 agent/DSA mobile numbers** (`7572247436`, `7883001001`, `8844709350`); (2) **152 secured MSME loans (`22.30` crore)** carry zero collateral records; and (3) **296 loans (`82.80` crore)** violate lending limits (`224` borrowers >70 at maturity, `31` over-disbursed by `2.92` crore, `22` Gold LTV breaches, `19` pre-disbursal EMIs).

**Collection efficiency by branch, last six months:**
Zone-wide collection efficiency slid from `96.03` (May-26) -> `95.85` (Jun-26) -> `95.73` (Jul-26) -> `95.21` (Aug-26) -> `93.39` (Sep-26) -> `79.86` (Oct-26 partial month). The weakest branches over the 6-month window are **`0106` Gokak Pavanpur (`85.08`, Oct `68.63`)**, **`0109` Vijayapura Pavanpur (`86.25`, Oct `67.71`)**, **`0105` Belagavi Pavanpur (`87.20`, Oct `68.87`)**, **`0107` Chikkodi Main Road PUCB (`88.00`, Oct `65.05`)**, **`0104` Nippani Pavanpur (`88.70`)**, and **`0101` Chikkodi Pavanpur (`89.05`)**—all concentrated in legacy `CBS-P` Belagavi/Vijayapura clusters. Full 40-branch table is exported in `Results/stage2_branch_collection_efficiency.csv` and included in `Stage3_Workbook.xlsx` (`Watchlist_6M_Efficiency`).

#### CSV files exported

| File Name | What It Holds | Rows |
|---|---|---:|
| stage2_loan_classification.csv | Full 30 Sep & 31 Oct DPD, loan/borrower RBI class, breach & term fields | 8266 |
| stage2_npa_reconciliation_bridge.csv | Exact 10-step rupee waterfall from Finance (3.08) to True (3.73) to Risk (4.42) | 10 |
| stage2_book_migration_sep_oct.csv | Sep 30 to Oct 31 borrower-level migration counts and rupees | 20 |
| stage2_vintage_and_claims.csv | Vintage, channel, month-end, and product risk aggregates | 78 |
| stage2_branch_collection_efficiency.csv | All 40 branches: NPA/SMA exposure, FY27 YTD disbursals, and May–Oct 2026 CE% | 40 |
| stage2_early_warning_watchlist.csv | Priority NPA, SMA-1/2, multi-bounce, and rule-breach watchlist loans | 1474 |

---

## 7. Stage 3: What Should the Board Do?

### A3.1 Provision with a stress test

| Item | Your answer |
|---|---|
| Provision needed today (₹ crore) | 10.22 |
| Stress assumption used | 50.00% of today's SMA-2 book (4.95 crore across 52 loans) assumed to turn NPA next month (also tested at 100.00% = +0.81 crore) |
| Provision under stress (₹ crore) | 10.63 |

### A3.2 Where are the bad loans, and who approved them?

| Item | Your answer |
|---|---|
| Where the bad loans are concentrated | Regions: Belagavi (`15.01` cr, `4.32`%), Hubballi-Dharwad (`8.21` cr, `3.38`%), Vijayapura-Bagalkot (`7.04` cr, `3.41`%), Gadag-Haveri (`5.15` cr, `3.78`%), Uttara Kannada (`0.91` cr, `2.22`%). Top branches: `1013` Belagavi Stn Rd (`3.31` cr), `0102` Bailhongal PUCB (`2.61` cr), `1002` Dharwad Stn Rd (`2.56` cr). Products: `HL` (`13.67` cr, `2.49`%), `PL` (`10.19` cr, `11.44`%), `MSME` (`5.14` cr, `7.44`%). |
| Loans approved above the officer's limit | 40 |
| Rupees sanctioned on those loans (₹ crore) | 3.78 (`3.27` crore outstanding) |
| Officers involved | `OF0038` Ravi Badiger (23), `OF0005` Anand Pawar (4), `OF0010` Kaveri Mathad (2), `OF0029` Prashant Naik (1), `OF0033` Deepak Kammar (1), `OF0041` Nandini Angadi (1), `OF0042` Basavaraj Patil (1), `OF0047` Ayesha Kattimani (1), `OF0066` Jyoti Kammar (1), `OF0107` Shrikant Angadi (1), `OF0108` Sharanappa Madar (1), `OF0109` Sharanappa Kotagi (1), `OF0118` Mallikarjun Pawar (1), `OF0120` Joseph Pujari (1) |

### A3.3 Where is the book heading?

**Movement finding:** The book is deteriorating downstream—between 30 Sep and 31 Oct, 220 Standard loans slipped into `SMA-0` (`26.05` crore), 69 into `SMA-1` (`6.82` crore), 43 into `SMA-2` (`3.94` crore), and 37 `SMA-2` loans crossed into `NPA` (`0.93` crore) while only 1 NPA loan cured (`0.02` crore).  
**How loans behave as they age:** NPA climbs steadily with age across the zone (`0.62`% at 0–6m -> `2.13`% at 7–12m -> `3.31`% at 13–24m -> `6.42`% at 25m+), but `Digital Partner PL` accelerates sharply after 12 months, jumping from `1.36`% (`0–6m`) -> `7.83`% (`7–12m`) -> **`14.08`**% at `13–24m` (vs `9.12`% for `Branch PL`).

### A3.4 Two numbers become one

![Panel 4 NPA Bridge Waterfall](file:///C:/Users/DEBANJAN/.gemini/antigravity/brain/b84c83d2-6daa-4ad1-9941-49796900d76f/scratch/panel4_bridge.png)

### A3.5 The dashboard and the decision

![CRO Dashboard Screenshot](file:///C:/Users/DEBANJAN/.gemini/antigravity/brain/b84c83d2-6daa-4ad1-9941-49796900d76f/scratch/dashboard_full.png)

#### Recovery officers: the split of 25 by region

| Region | Officers | Reason |
|---|---:|---|
| Hubballi-Dharwad | 6 | `1002` Dharwad Stn Rd (`3`), `1008` Kalghatgi Ct (`2`), `1001` Hubballi Main (`1`) — `5.23` crore `NPA+SMA-2` across these 3 hubs. |
| Belagavi | 13 | Largest distress cluster (`15.01` cr NPA, `CBS-P` 6M CE `85–89`%): `1013` (`4`), `0102` (`3`), `0101` (`2`), `0105` (`2`), `0106` (`1`), `0107` (`1`). |
| Vijayapura-Bagalkot | 4 | `1018` Jamkhandi (`2`), `0108` Mudhol PUCB (`1`), `1016` Vijayapura (`1`) — `4.48` crore `NPA+SMA-2` across absorbed closed-branch books. |
| Gadag-Haveri | 2 | `1020` Ron Bus Stand (`1`, `6.20`% NPA) and `1024` Savanur Stn Rd (`1`, `1.14` crore `NPA+SMA-2`). |
| Uttara Kannada | 0 | Lowest NPA region (`2.22`%, `0.91` crore across 2 branches); handled via existing branch staff. |
| Total | 25 | Covers `24.76` crore (`60.00`%) of zone `NPA+SMA-2` exposure across top 14 branches. |

#### Decisions for the committee

| Decision | What We Recommend | Test Used | Cost | Who Is Affected | What Would Prove Us Wrong |
|---|---|---|---|---|---|
| Recovery officers | Deploy 25 officers proportionally across top 14 branches by `NPA+SMA-2` exposure (`13` Belagavi, `6` Hubballi-Dharwad, `4` Vijayapura-Bagalkot, `2` Gadag-Haveri). | Largest-remainder proportional share of `NPA + SMA-2` rupees across top 14 branches (`60.00`% of risk). | Travel & field allowance only; zero new headcount; 26 smaller branches remain on BAU follow-up. | 14 branch managers & 25 field recovery officers. | If unstaffed high-rate branches (`0109` at `8.18`% NPA) worsen faster or `SMA-2` cures organically without visits. |
| Branches losing lending powers | Suspend local sanctioning at 10 branches (`1013`, `1008`, `1020`, `0109`, `0106`, `0103`, `0107`, `0105`, `0104`, `0101`), revoke `OF0038` powers, freeze last-3-day rush & Digital PL expansion. | `True NPA >= 6.00%` OR `6M Avg CE < 90.00%` OR `Over-Limit Approvals >= 10`. | 2–5 day approval TAT delay & ~`10–15` crore Q4 FY27 disbursals deferred across `1013`/`1008`/`1020` + Digital PL fee drop. | 10 branch heads, `OF0038`, Digital Partner desk, and month-end sales incentives. | If post-Oct cohorts from `1013`/`1020` or `0–6m` Digital PL (`1.36`%) hold low loss rates after seasoning. |
| Data to fix before April 2027 | Rebuild DWH ETL (37 dropped PUC loans), deploy daily borrower-wise FIFO DPD engine, fix 967 flat-rate PL & 519 decimal rates, close 350 bad PANs, 152 missing MSME collaterals & 112 missing officers. | Completeness & RBI ECL readiness audit (`100`% reconciliation to CBS and collateral/KYC perfection). | ~`0.35–0.50` crore IT/ETL & KYC remediation spend; higher interim ECL LGD on 152 MSME loans. | Data Platform, DWH/MIS, Credit Ops, 152 MSME & 350 PAN-incomplete borrowers. | If RBI grants transitional ECL LGD waivers for merged co-ops or 152 MSME loans carry off-system CGTMSE cover. |

---

## 8. Tie-Back Check

| # | Figure | Dashboard | CSV File & Value | SQL Output | Source File |
|---|---|---|---|---|---|
| 1 | Total Loan Book | `974.51` Cr (`8266` loans) | `stage2_loan_classification.csv`: `9745135816.49` (`8266` rows) | `SUM(outstanding_principal) = 9745135816.49` | `cbs_extract_oct2026.csv` (`9745135816.49`) & `load_manifest.csv` (`8266`) |
| 2 | True Gross NPA | `3.73`% (`36.33` Cr, `533` loans) | `stage2_npa_reconciliation_bridge.csv`: `363258269.39` (`3.7276%`) | `stage2_npa_reconciliation_bridge` step 5 = `363258269.39` | `emi_schedule.csv` + `repayments.csv` + `customers.csv` + `legacy_id_map.csv` |
| 3 | Finance vs Risk NPA | `3.08`% (`30.02` Cr) vs `4.42`% (`43.07` Cr) | `stage2_npa_reconciliation_bridge.csv`: `300211953.77` & `430734123.24` | `stage2_npa_reconciliation_bridge` steps 1 & 10 | `finance_npa_oct2026.csv` (`300211953.77`) & `risk_npa_oct2026.csv` (`430734123.24`) |
| 4 | Base & Stressed Provision | `10.22` Cr base / `10.63` Cr at 50% slip | `stage2_loan_classification.csv` (`NPA`: `26.14` sec / `10.19` unsec; `SMA-2`: `4.08` sec / `0.88` unsec) | `stage2_branch_collection_efficiency` + `clean_loan_accounts` | `rbi_norms_reference.xlsx` (`0.4%`, `15%`, `25%`) & `cbs_extract_oct2026.csv` |
| 5 | Branch 1013 NPA & Over-Limit | `3.31` Cr (`6.01`%, `23` over-limit) | `stage2_branch_collection_efficiency.csv`: `33113557.23` (`6.01%`) | `stage2_branch_collection_efficiency` (`1013` Belagavi) | `loan_accounts.csv` + `delegation_matrix.xlsx` + `officers.csv` |

---

## 9. One Challenge We Faced & Next Steps

### 9.1 One Challenge
- **The problem:** Raw data from `CBS-M` and `CBS-P` failed both ingestion and branch/EMI joins: `loan_accounts` held 102 duplicate rows while dropping 2 active loans, `CBS-P` stored amounts as `₹12,10,000` / `33.17 L` and dates in `DD/MM/YYYY`, `DD-Mon-YYYY`, and Excel 5-digit serials (while `CBS-M` mixed ISO and `MM/DD/YYYY`), and both banks shared branch codes `1007`, `1012`, and `1019` for completely different physical branches.
- **What we tried:** Initial naive parsing stripped `91` from 10-digit mobile numbers starting with `91` (corrupting valid mobiles), `CHAR(1)` in MySQL `fn_title_case` dropped spaces between first and last names (`NaveenMulla`), and joining `loan_accounts.branch_code` directly to `branches.branch_code` caused cross-bank collisions.
- **How we solved it:** We constrained `91`/`0` prefix stripping strictly to 12-digit and 11-digit numbers, switched `fn_title_case` to `VARCHAR(1)`, created deterministic `fn_clean_date(val, source_system)` and `fn_clean_amount(val)` functions, joined `branches` on `(source_system, LPAD(branch_code, 4, '0'))`, and recovered the 2 omitted loans directly from `cbs_extract_oct2026` to achieve a 0.00-paise reconciliation.

### 9.2 Key Decisions

| Decision | Options Considered | What We Chose | Why |
|---|---|---|---|
| Borrower deduplication rules | (1) Trust `legacy_id_map` blindly; (2) Strict PAN-only; (3) Verified PAN + Name+DOB+Gender | Verified PAN + Name+DOB+Gender | Caught 113 true duplicates missed by the vendor and refused 15 false `NAME`-only matches (`0.89` cr) and 1 same-Name+DOB PAN conflict. |
| Recovering 2 omitted loans | (1) Exclude `MCL0105074` & `MCL0105200`; (2) Recover from `cbs_extract_oct2026` | Recover from `cbs_extract_oct2026` & schedules | Ensures `clean_loan_accounts` ties 100% (`8266` loans, `974.51` crore) to `cbs_extract_oct2026` and `load_manifest`. |
| Lending power suspension rule | (1) Suspend all `CBS-P` branches; (2) Objective 3-metric trigger (`NPA>=6%`, `CE<90%`, `Breach>=10`) | Objective 3-metric trigger | Fairly targets 10 high-risk branches (`3` `CBS-M`, `7` `CBS-P`) on measurable risk/control metrics without penalising healthy `CBS-P` branches like `0110` (`2.25`% NPA). |

### 9.3 Next Steps
1. Issue immediate suspension & recovery deployment orders on 14 December 2026 (`25` officers to 14 branches; local sanctioning freeze at 10 branches and `OF0038` revocation).
2. Decommission the faulty `dw_snapshot` pipeline and switch January 2027 regulatory reporting to the unified daily FIFO borrower-wise DPD engine.
3. Launch a 90-day Q4 FY27 remediation sprint before 1 April 2027 to perfect the `152` missing MSME collaterals (`22.30` cr), `350` invalid PANs, `967` flat-rate PL records, and `112` missing officer IDs.

---

## 10. Demo Video (15 Minutes)

| Time | Presenter | What to Show | Presenter Name |
|---|---|---|---|
| 0:00 – 1:00 | Scrum Master | The problem, and the team's headline answer | [Scrum Master Name] |
| 1:00 – 4:30 | Role 1 | Building and loading the database; the reconciliation against the bank's totals | [Member 1 Name] |
| 4:30 – 8:00 | Role 2 | Cleaning, identity matching and the data quality log | [Member 2 Name] |
| 8:00 – 11:30 | Role 3 | The true figure, the bridge to both reports, and the claims tested | [Member 3 Name] |
| 11:30 – 14:30 | Role 4 | The dashboard with filters used live, and the recommendation | [Member 4 Name] |
| 14:30 – 15:00 | Scrum Master | Close: the one decision the Board should take | [Scrum Master Name] |

| Item | Details |
|---|---|
| Video file | Demo_Video.mp4 in the Drive folder |
| Length | [mm:ss] |

---

## 11. Declarations

- **Data:** We confirm that only the supplied `Meridian_Crest_Bank_Data_Pack` (18 CSV files, 3 Excel reference files, and official case PDFs) was used.
- **Originality:** We confirm that `MeridianCrest_Solution.sql`, `Data_Quality_Log.csv`, `Results/` CSV exports, `Stage3_Workbook.xlsx`, `Recommendation.pdf`, and this Solution Document are the team's own verified work.

