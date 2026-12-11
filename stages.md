# Project Ekatra — Meridian Crest Bank (Hubballi Zone) Progress & Outcomes

> **Purpose:** Tracks each completed stage, the SQL artifacts produced, verified findings, cleaning rules applied, and reconciliation totals back to the bank's source delivery.

---

## Stage 0: Data Dictionary (Database & Raw Schema)

- **Status:** Completed
- **Deliverable:** [meridian_crest_stage0.sql](file:///e:/Meridian%20Bank/meridian_crest_stage0.sql) (also included as Part 1 of [meridian_crest_ekatra.sql](file:///e:/Meridian%20Bank/meridian_crest_ekatra.sql))
- **Database:** `meridian_crest_bank` (`utf8mb4` / `utf8mb4_unicode_ci`)
- **Outcomes:**
  - Created all **18 raw tables** (`regions`, `branches`, `products`, `officers`, `customers`, `customer_contacts`, `legacy_id_map`, `loan_accounts`, `disbursements`, `collateral`, `emi_schedule`, `repayments`, `nach_mandates`, `finance_npa_oct2026`, `risk_npa_oct2026`, `cbs_extract_oct2026`, `dw_snapshot_oct2026`, `load_manifest`) matching every column, data type, nullability (`NULL` / `NOT NULL`), and primary key (including composite `(loan_id, instalment_no)` on `emi_schedule`).
  - Declared the **4 foreign key constraints** (`fk_branches_region`, `fk_branches_merged_into`, `fk_officers_home_ifsc`, `fk_customer_contacts_customer`) and left all `LINK` columns unconstrained in the raw tables as instructed.
  - Excluded the 3 Stage 3 Excel files (`branch_targets.xlsx`, `delegation_matrix.xlsx`, `rbi_norms_reference.xlsx`) from MySQL.

---

## Stage 1: Can We Trust the Data? (Load, Audit, Clean & Reconcile)

- **Status:** Completed
- **Unified SQL Script:** [meridian_crest_ekatra.sql](file:///e:/Meridian%20Bank/meridian_crest_ekatra.sql) (runs end-to-end from Stage 0 through Stage 1 with zero errors/warnings)
- **Clean Output Tables Created for Stage 2:**
  - `clean_customers` (`7,645` rows) & `clean_customer_contacts` (`21,745` rows)
  - `borrower_identity_map` (`7,645` `customer_id`s -> `7,222` `borrower_id`s), `borrower_identity_pairs` (`423` merged pairs), `borrower_identity_refusals` (`22` refused pair entries)
  - `clean_disbursements` (`9,655` rows) & `clean_collateral` (`5,088` rows)
  - `clean_loan_accounts` (`8,266` rows, reconciling `₹9,745,135,816.49` to `cbs_extract_oct2026`)
  - `stage1_manifest_reconciliation`, `stage1_warehouse_audit`, `data_quality_log`

---

### Question 1.1 — Is Everything Here? (Manifest & Data Warehouse Audit)

#### 1. File-by-File Manifest Comparison (`stage1_manifest_reconciliation`)
17 of the 18 CSV files are listed in `load_manifest.csv` (`load_manifest.csv` does not list itself). **16 of 17 listed files match `expected_rows` and `control_total` exactly**, while **`loan_accounts.csv` fails reconciliation** on raw load:

| File | Source | Expected Rows | Loaded Rows | Control Column | Manifest Total (₹) | Raw Loaded Total (₹) | Status |
|---|---|---:|---:|---|---:|---:|---|
| `branches.csv` | CBS-M | 47 | 47 | — | — | — | Match |
| `cbs_extract_oct2026.csv` | CBS-M | 8,266 | 8,266 | `outstanding_principal` | 9,745,135,816.49 | 9,745,135,816.49 | Match |
| `collateral.csv` | CBS-M | 5,088 | 5,088 | — | — | — | Match |
| `customer_contacts.csv` | CBS-M | 21,745 | 21,745 | — | — | — | Match |
| `customers.csv` | CBS-M | 7,645 | 7,645 | — | — | — | Match |
| `disbursements.csv` | CBS-M | 9,655 | 9,655 | — | — | — | Match |
| `dw_snapshot_oct2026.csv` | DWH | 8,235 | 8,235 | `outstanding_principal` | 9,690,487,458.87 | 9,690,487,458.87 | Match (file vs manifest; see DWH audit below) |
| `emi_schedule.csv` | CBS-M | 161,224 | 161,224 | `emi_due` | 4,086,198,894.51 | 4,086,198,894.51 | Match |
| `finance_npa_oct2026.csv` | FIN-MIS | 8,266 | 8,266 | — | — | — | Match |
| `legacy_id_map.csv` | VENDOR | 325 | 325 | — | — | — | Match |
| **`loan_accounts.csv`** | **CBS-M** | **8,266** | **8,366** | `outstanding_principal` | **9,745,135,816.49** | **9,887,797,549.10** | **Mismatch (+100 rows, +₹142,661,732.61)** |
| `nach_mandates.csv` | CBS-M | 5,869 | 5,869 | — | — | — | Match |
| `officers.csv` | CBS-M | 122 | 122 | — | — | — | Match |
| `products.csv` | CBS-M | 6 | 6 | — | — | — | Match |
| `regions.csv` | CBS-M | 5 | 5 | — | — | — | Match |
| `repayments.csv` | CBS-M | 155,741 | 155,741 | `amount` | 3,911,978,694.66 | 3,911,978,694.66 | Match |
| `risk_npa_oct2026.csv` | RISK-MIS | 8,266 | 8,266 | — | — | — | Match |

**Explanation of `loan_accounts.csv` discrepancy (`8,366` raw rows vs `8,266` expected):**
1. **64 exact same-timestamp duplicates** in batch `B03` (`2026-10-31`).
2. **38 late update rows** in batch `B07` (`2026-11-01` — `26` `CBS-M` + `12` `CBS-P`) updating balances from earlier `2026-10-31` batches.
3. **2 active loans omitted** from `loan_accounts.csv` (`MCL0105074` = `₹117,610.91`, `MCL0105200` = `₹2,452,194.22`; combined `₹2,569,805.13`) even though both appear in `cbs_extract_oct2026`, `finance_npa_oct2026`, `risk_npa_oct2026`, `disbursements`, `emi_schedule`, `repayments`, and `nach_mandates` (plus `collateral` for `MCL0105200`).
4. **Net:** `8,366 - 64 - 38 = 8,264` distinct loans (`₹9,742,566,011.36`), plus the **2 recovered loans** (`₹2,569,805.13`) = **`8,266` loans totaling `₹9,745,135,816.49`** — reconciling to the paise with `cbs_extract_oct2026` and `load_manifest`.

#### 2. Data Warehouse Audit (`dw_snapshot_oct2026` vs `cbs_extract_oct2026`)
**No — the pipeline team's claim that October's data loaded fully into the warehouse is FALSE.**
- `cbs_extract_oct2026`: **8,266 loans**, `₹9,745,135,816.49`
- `dw_snapshot_oct2026`: **8,235 loans**, `₹9,690,487,458.87` (net shortfall: **31 loans**, **`₹54,648,357.62`**)
- Exact discrepancies in `stage1_warehouse_audit`:
  1. **37 loans missing from DWH** (`₹55,267,831.06`) — all 37 are former Pavanpur (`PUC`) `STD` loans across `HL` (12), `PL` (12), `VL` (7), `GL` (3), `MSME` (2), `LAP` (1).
  2. **6 extra/stale loans in DWH not in CBS extract** (`₹136,750.64`) — closed/settled accounts still lingering in DWH.
  3. **41 matched loans with value mismatches** (net `CBS - DW = -₹482,722.80`): **29** loans have stale higher `outstanding_principal` in DWH (total `₹482,722.80` overstated), and **12** `NPA` loans in CBS are still flagged as `STD` in DWH.

---

### Question 1.2 — How Bad Is It? (Pre-Cleaning Raw Audit Summary)

Problems span both systems, with legacy `CBS-P` (Pavanpur) accounting for the bulk of format/schema drift and `CBS-M` / `VENDOR` / `DWH` accounting for pipeline, duplicate, and reference issues:
- **`loan_accounts` (`CBS-M` & `CBS-P`):** 102 duplicate rows (`B03`/`B07`), 2 omitted loans, 3,526 non-ISO dates (`DD/MM/YYYY`, `MM/DD/YYYY`, `DD-Mon-YYYY`, Excel 5-digit serials), 2,711 `CBS-P` rows with `₹`/comma/`L` amounts, `%` rates, `Y`/`M` tenures, 19 unstandardized product names, 40 truncated 3-digit `CBS-P` branch codes, colliding branch codes (`1007`, `1012`, `1019`) across `CBS-M`/`CBS-P`, 712 loans under 7 closed branches, 110 missing `sanctioning_officer_id`s (+2 recovered = 112), 519 `CBS-P` rates stored as decimals (`< 1`), 967 `CBS-P` `PL` loans quoted at flat rates, and 20 `CBS-M` `emi_amount` typos.
- **`customers` & `customer_contacts` (`CBS-M` & `CBS-P`):** 2,739 formatted/dirty names (all 2,543 `CBS-P` `LAST, FIRST` with titles/dots + 196 `CBS-M` lowercase/double-space/LLP), 683 `CBS-P` fixable PANs (spaces/lowercase), 350 unfixable PANs (`326` NULL in `CBS-P`, `8` 9-char truncated, `6` `NA`, `6` `PANAPPLIED`, `4` dummy `XXXXX0000X` in `CBS-M`), 2,543 `CBS-P` `DD/MM/YYYY` DOB/created dates, `Male/Female` genders, and `KYC DONE`/`RE-KYC DUE` labels, 2,188 fixable `CBS-P` mobile strings, 30 9-digit truncated mobiles (22 customers with no valid mobile), and 3 shared agent/DSA mobile numbers across 22 `CBS-M` borrowers in Branch `1013`.
- **`legacy_id_map` (`VENDOR`):** 15 false `NAME`-only matches linking completely unrelated individuals; 113 genuine cross-bank duplicates missed (`78` exact PAN + `35` Name+DOB+Gender).
- **`disbursements` & `collateral` (`CBS-P` & `CBS-M`):** 3,224 `CBS-P` disbursements and 1,682 `CBS-P` collateral rows with `DD/MM/YYYY` dates and `₹`/comma/`L` amounts; 152 secured `MSME` loans with no collateral record.

---

### Question 1.3 — Clean the Customer Records

| Metric | CBS-M | CBS-P | Total |
|---|---:|---:|---:|
| Total customer records | 5,102 | 2,543 | **7,645** |
| Names normalized (`clean_customer_name`) | 196 | 2,543 | **2,739** |
| Valid PANs after cleaning (`clean_pan`) | 5,078 | 2,217 | **7,295** |
| — Fixed PAN format (spaces/case removed) | 0 | 683 | **683** |
| — Unfixable PANs (`clean_pan = NULL`) | 24 | 326 | **350** |
| Valid 10-digit mobiles (`clean_mobile`) | 5,086 | 2,537 | **7,623** |
| — Fixed mobile format (`+91`, `0`, spaces) | 0 | 1,869 | **1,869** |
| — Rescued from secondary contact row | 4 | 4 | **8** |
| — Unfixable mobiles (`clean_mobile = NULL`) | 16 | 6 | **22** |
| Shared agent/DSA mobile flag (`is_shared_agent_mobile`) | 22 | 0 | **22** |

**Unfixable items (with exact reasons):**
- **PAN (350 records):** `326` `NULL` in `CBS-P`; `8` truncated 9-character PANs in `CBS-M`; `6` `NA` placeholders in `CBS-M`; `6` `PANAPPLIED` placeholders in `CBS-M`; `4` dummy `XXXXX0000X` (invalid 4th holder-type char `X`, must be `P` or `C`) in `CBS-M`. *(Note: 2 of the `CBS-M` unfixable PANs—`MC30047257` and `MC30050988`—have valid PANs recovered at the borrower level via their matched `CBS-P` records.)*
- **Mobile (22 customers / 30 raw rows):** `30` mobile rows (`20` `CBS-M`, `10` `CBS-P`) are truncated to **9 digits**. 8 of those customers had another valid 10-digit mobile contact row; **22 customers** (`16` `CBS-M`, `6` `CBS-P`) have no valid 10-digit mobile number.
- **Shared agent/DSA mobiles (22 `CBS-M` customers):** `7572247436` (8 borrowers), `7883001001` (7 borrowers), and `8844709350` (7 borrowers) — all in Branch `1013`, kept as valid-format 10-digit numbers on record but flagged `has_shared_agent_mobile = 1`.

---

### Question 1.4 — One Borrower, One Identity (`borrower_identity_map`)

- **Total customer IDs:** `7,645`
- **Total true duplicate pairs merged:** `423` (`310` confirmed from `legacy_id_map` + `113` missed by vendor)
- **Number of real borrowers in the Hubballi Zone:** **`7,222`**

**Matches made (`423` pairs):**
1. **`MATCHED_VALID_PAN` (`294` pairs):** `216` in `legacy_id_map` + `78` missed by vendor. All 294 pairs agree on cleaned Name and DOB.
2. **`MATCHED_VENDOR_PAN_CONFIRMED_NAME_DOB` (`2` pairs):** `MC30047257`↔`PV214211` and `MC30050988`↔`PV221912`, where `CBS-M` had `NA`/`XXXXX0000X` but `Name + DOB + Gender` confirm the vendor's match.
3. **`MATCHED_VENDOR_NAME_DOB` (`92` pairs):** Vendor matches with `NULL` PAN on `CBS-P` where cleaned `Name + DOB + Gender` all agree.
4. **`MATCHED_RECOVERED_NAME_DOB_GENDER` (`35` pairs):** Unmapped `CBS-M` + `CBS-P` pairs with `NULL` PAN on `CBS-P` where cleaned `Name + DOB + Gender` match identically.

**Matches refused (`borrower_identity_refusals`):**
1. **15 vendor `NAME`-only matches (`REFUSED_VENDOR_NAME_ONLY`):** Every single `match_basis = 'NAME'` row in `legacy_id_map` joins two completely different people (different first names, DOBs, PANs, and often genders), representing `₹8,914,988.35` in `CBS-P` loans.
2. **1 same-Name+DOB pair with distinct valid PANs (`REFUSED_DIFFERENT_VALID_PANS`):** `MC30041650` (`XMMPT2948K`) and `MC30051576` (`FINPJ7831J`), both `Suresh Joshi` (`1968-11-23`), have two distinct valid PANs.
3. **Dummy PAN `XXXXX0000X` (4 customers / 6 pairs, `REFUSED_DUMMY_PAN_XXXXX0000X`):** Four unrelated individuals share placeholder PAN `XXXXX0000X`.
4. **Template company names & shared mobile numbers:** Companies sharing template names (e.g., `Navkar Hardware Pvt Ltd`) carry distinct corporate PANs (and 4 `CBS-P` `M/S` firms lack PANs); shared mobile numbers include father-son pairs (`6417579916`) and agent numbers (`7572247436`, `7883001001`, `8844709350`). Neither was used for merging.

---

### Question 1.5 — A Usable Loan Book (`clean_loan_accounts`)

- **Rows in `clean_loan_accounts`:** **`8,266`** (100% deduplicated + 2 missing loans recovered from `cbs_extract_oct2026`).
- **Reconciliation against `cbs_extract_oct2026`:** **`0` differences** across all 8,266 loans (`loan_id`, `orig_branch_code`, `product_code`, `emi_amount_clean`, `outstanding_principal_clean`, `cbs_asset_class`).
- **Total Sanctioned:** `₹12,292,978,000.00` | **Total Disbursed:** `₹11,634,402,000.00` | **Total Outstanding Principal:** **`₹9,745,135,816.49`**.
- **Standardizations:** All dates parsed to `DATE`, all rupee/lakh strings parsed to `DECIMAL(14,2)`, all tenures converted to integer months, and all 19 product strings mapped to `HL`, `LAP`, `VL`, `PL`, `GL`, `MSME`.

---

### Question 1.6 — Do the Loan Terms Add Up? (EMI Formula Audit)

Every single one of the **8,266** loans reconciles cleanly under these exact diagnoses:

| EMI Diagnosis | Source System | Loans | Outstanding Principal (₹) | Explanation |
|---|---|---:|---:|---|
| `OK_MATCHES_SANCTION_AMOUNT` | CBS-M / CBS-P | 6,291 | 7,198,848,663.93 | `5,188` CBS-M + `1,103` CBS-P match standard reducing EMI on `sanction_amount`. |
| `OK_PARTIAL_DISBURSAL_HL` | CBS-M / CBS-P | 467 | 1,381,085,954.18 | `357` CBS-M + `110` CBS-P staged Home Loans where EMI is calculated on `total_disbursed` instead of `sanction_amount`. |
| `FIXED_DECIMAL_RATE_FORMAT` | CBS-P | 481 | 767,766,354.50 | Non-PL loans where `interest_rate` was stored as a decimal fraction (e.g., `0.12` instead of `12.00%`); matches EMI once multiplied by `100`. |
| `FIXED_DECIMAL_RATE_AND_PARTIAL_DISB` | CBS-P | 38 | 115,845,049.02 | `CBS-P` Home Loans with both decimal-stored rate and staged partial disbursal. |
| `FLAT_RATE_QUOTED_CBS_P_PL` | CBS-P | 967 | 256,662,379.33 | All `CBS-P` Personal Loans quote a **flat rate** (`EMI = P × (1 + r·years) / n`); `emi_schedule` amortizes at the true effective reducing rate (`~16%–20%`). |
| `FIXED_EMI_TYPO_FROM_CBS_AND_SCHEDULE` | CBS-M | 20 | 22,357,610.40 | `loan_accounts.emi_amount` had digit-transposition typos (e.g., `13190` vs `13910`); corrected from `cbs_extract_oct2026` & `emi_schedule`. |
| `RECOVERED_MATCHES_SCHEDULE` | CBS-M | 2 | 2,569,805.13 | `MCL0105074` and `MCL0105200` recovered from `cbs_extract_oct2026`; implied rates (`14.10%`, `9.15%`) and tenures (`48m`, `120m`) match `emi_schedule` & EMI formula. |
| **Total** | | **8,266** | **9,745,135,816.49** | **0 unexplained mismatches** |

---

### Question 1.7 — The Right Branch and the Right Money

- **Branch code collisions & truncation fixed:** `CBS-M` and `CBS-P` share branch codes `1007`, `1012`, and `1019`, and 40 `CBS-P` loans had truncated 3-digit codes (`101`–`115`). Resolved via `(source_system, LPAD(branch_code, 4, '0'))`.
- **Closed branch transfers:** **712 loans** (`₹757,195,648.92` outstanding) sat under 7 closed branches (`1027`, `1028`, `1029`, `0113`, `0114`, `0115`, `1019`) and were mapped to their active successor branches (`current_branch_ifsc`) via `branches.merged_into_ifsc`.
- **Missing sanctioning officers:** **112 loans** (`110` in deduplicated `loan_accounts` + `2` recovered; `₹152,653,108.43` total) lack `sanctioning_officer_id` and remain flagged `NULL`.
- **Disbursements (`clean_disbursements`):** All `9,655` rows (`3,224` `CBS-P` date/rupee fixes) parsed cleanly; every active loan has at least 1 payout (`total_disbursed = ₹11,634,402,000.00`).
- **Collateral (`clean_collateral`):** All `5,088` rows (`1,682` `CBS-P` date/rupee fixes) parsed cleanly; all gold valuations fall within `₹6,400–₹9,600/gm`. However, **152 secured `MSME` loans** (`₹222,993,948.22` outstanding) have **no collateral record** (`missing_collateral_flag = 1`).

---

### Question 1.8 — Breaches of the Bank's Lending Rules (Flagged, Not Deleted)

A total of **296 distinct loans** (`₹828,003,699.93` outstanding — zero overlap across rules) breach at least one lending standard:

| Lending Rule Breach Flag | Rule | Loans Flagged | Outstanding Principal (₹) |
|---|---|---:|---:|
| `AGE_OVER_70_AT_MATURITY` | Final EMI date falls after borrower's 70th birthday | 224 | 778,203,961.18 |
| `OVER_DISBURSED_GT_SANCTION` | `total_disbursed > sanction_amount` (`₹29,241,000.00` excess disbursed) | 31 | 38,132,510.33 |
| `GOLD_LTV_BREACH` | Gold loan LTV > 85% (≤₹2.5L: 12), > 80% (₹2.5L–₹5L: 9), or > 75% (>₹5L: 1) | 22 | 1,684,856.97 |
| `FIRST_EMI_BEFORE_DISBURSEMENT` | `first_emi_date` precedes first disbursement date | 19 | 9,982,371.45 |
| **Total Breaching Loans** | **Retained in `clean_loan_accounts` (`any_breach_flag = 1`)** | **296** | **828,003,699.93** |

*(Note: `AGE_OVER_70_AT_MATURITY` counts 224 loans where `loan_end_date > DATE_ADD(dob, INTERVAL 70 YEAR)`; 192 of those are already ≥71 completed years at maturity and 32 are 70 years plus 1–11 months.)*


---

## Stage 2: How Bad Is the Loan Book, Really? (DPD, NPA Reconciliation & Diagnostics)

- **Status:** Completed
- **Unified SQL Script:** [meridian_crest_ekatra.sql](file:///e:/Meridian%20Bank/meridian_crest_ekatra.sql) (extended end-to-end through Stage 2)
- **Exported Stage 2 CSVs (`e:\Meridian Bank\stage2_exports\`):**
  - [stage2_loan_classification.csv](file:///e:/Meridian%20Bank/stage2_exports/stage2_loan_classification.csv) (`8,266` loans)
  - [stage2_npa_reconciliation_bridge.csv](file:///e:/Meridian%20Bank/stage2_exports/stage2_npa_reconciliation_bridge.csv) (`10` steps)
  - [stage2_book_migration_sep_oct.csv](file:///e:/Meridian%20Bank/stage2_exports/stage2_book_migration_sep_oct.csv) (`20` cells)
  - [stage2_vintage_and_claims.csv](file:///e:/Meridian%20Bank/stage2_exports/stage2_vintage_and_claims.csv) (`78` cohorts)
  - [stage2_branch_collection_efficiency.csv](file:///e:/Meridian%20Bank/stage2_exports/stage2_branch_collection_efficiency.csv) (`40` active branches)
  - [stage2_early_warning_watchlist.csv](file:///e:/Meridian%20Bank/stage2_exports/stage2_early_warning_watchlist.csv) (`1,474` flagged/watch loans)

### Pre-Calculation Estimate & Post-Stage 2 Reflection
- **Before Calculating Anything (Initial Estimate):** Finance reported `3.08%` (`3.1%`) using only binary `STANDARD`/`NPA` without DPD buckets, while Risk reported `4.42%` (`4.4%`) with loan-level `dpd` and `SMA-0/1/2` buckets. Risk's methodology looked closer to RBI's DPD-based framework, though neither department's handling of reversals, bounced NACH attempts, or cross-bank duplicate borrowers had been verified.
- **After Stage 2 (What We Learned):** **Both departments were wrong**, and the truth sits cleanly in the middle at **`3.73%` (`₹36,32,58,269.39`)**. Risk's DPD engine had a serious pipeline defect—ignoring non-NACH catch-up payments (`CASH`/`UPI`/`NEFT`) after NACH bounces (`+₹6.24 Cr` inflation)—and blindly trusted the 15 false `NAME`-only vendor matches (`+₹0.70 Cr`), while Finance simply copied stale `cbs_asset_class` flags (`-₹1.59 Cr` net) and omitted RBI borrower contagion (`-₹4.72 Cr`).

### Question 2.1 & 2.2 — True DPD, RBI Classification & Rupee-by-Rupee Bridge

- **Payments Counted vs. Excluded:** Counted `SUCCESS` payments on or before `as_of_date`, excluding any payment cancelled by a `REVERSED` entry (`1,192` rows, `₹3,05,51,308.00`) on or before `as_of_date`, and excluding all `BOUNCED` NACH attempts (`12,471` rows, `₹29,84,46,259.33`).
- **True Portfolio Breakdown (31 Oct 2026 — RBI Borrower-Wise):**
  - `Standard`: `6,425` loans (`₹773.40 Cr`) | `SMA-0`: `1,105` loans (`₹140.19 Cr`) | `SMA-1`: `151` loans (`₹19.65 Cr`) | `SMA-2`: `52` loans (`₹4.95 Cr`) | **`NPA`: `533` loans (`₹36.33 Cr` = `3.7276%`)**
  - Total Book: **`8,266` loans (`₹974,51,35,816.49`)**
- **Exact Waterfall Bridge (`stage2_npa_reconciliation_bridge`):**
  1. **Finance Reported (`finance_npa_oct2026`):** `413` loans · `₹30,02,11,953.77` (**3.0806%**)
  2. **(-) Cured loans still flagged NPA in CBS:** `2` loans · `-₹29,02,849.23` → `₹29,73,09,104.54`
  3. **(+) >90 DPD loans missed by CBS:** `52` loans · `+₹1,87,65,687.78` → `₹31,60,74,792.32`
  4. **(+) RBI Borrower-Rule contagion missed by Finance:** `70` loans · `+₹4,71,83,477.07` → **`₹36,32,58,269.39` (`3.7276%`, 533 loans)**
  5. **(+) Risk ignored `CASH`/`UPI`/`NEFT` catch-ups (Direct):** `40` loans · `+₹5,45,76,570.65` → `₹41,78,34,840.04`
  6. **(+) Risk ignored catch-ups (Borrower contagion):** `9` loans · `+₹78,36,955.85` → `₹42,56,71,795.89`
  7. **(+) Risk trusted 15 false `NAME`-only vendor matches:** `15` loans · `+₹69,52,925.64` → `₹43,26,24,721.53`
  8. **(-) Risk missed 113 unmapped duplicate borrowers:** `6` loans · `-₹18,90,598.29` → **`₹43,07,34,123.24` (`4.4200%`, 591 loans)**
  *(Also note Risk's DPD calculation used `DATEDIFF` without `+1`, putting `1,710` loans off by 1 day.)*

### Question 2.3 — Book Movement & Claim Tests

- **Sep 30 → Oct 31 Migration (`stage2_book_migration_sep_oct`):** Net NPA rose from `491` loans (`₹35.25 Cr`) to `533` loans (`₹36.33 Cr`), driven by **`37` `SMA-2 → NPA`** (`₹93.12L`), **`43` `SMA-1 → SMA-2`** (`₹3.94 Cr`), **`69` `SMA-0 → SMA-1`** (`₹6.82 Cr`), and **`220` `Standard → SMA-0`** (`₹26.05 Cr`). Only `1` NPA loan (`₹1.50L`) cured to Standard.
- **Claim 1 (Last Days of Month) — FALSE:** Last 3 days of the month account for **`2,426` loans** (`~4×` normal daily rate) and carry a **`4.85%` NPA rate** (`₹13.42 Cr` / `₹276.49 Cr`) vs **`3.28%`** (`₹22.91 Cr` / `₹698.02 Cr`) on earlier days — holding true inside both `CBS-M` (`4.22%` vs `3.06%`) and `CBS-P` (`6.15%` vs `3.73%`) at identical average loan ages.
- **Claim 2 (Digital Partners) — FALSE (Vintage Simpson's Paradox):** Overall `Digital Partner` (`479` `CBS-M` `PL` loans, avg age `8.7m`) is **`6.71%` NPA** vs `3.30%` for `CBS-M Branch`. Within `CBS-M PL`, Digital Partner looks lower at `0–6m` (`1.36%` vs `5.53%`) only due to seasoning lag; by `13–24m`, Digital Partner `PL` surges to **`14.08%` NPA** (`28.46%` stressed) vs **`9.12%`** (`23.27%` stressed) for Branch `PL`.

### Question 2.4 — Branch Risk, Collection Efficiency & Officer Audit

- **Zone Collection Efficiency (FIFO allocated against monthly dues):** Slid steadily from **`96.03%`** (May-26) → **`95.85%`** (Jun-26) → **`95.73%`** (Jul-26) → **`95.21%`** (Aug-26) → **`93.39%`** (Sep-26) → **`79.86%`** (Oct-26, partial cut-off as of Oct 31). Worst 6-month branches: `0106` Gokak PUCB (`85.08%`, `7.93%` NPA), `0109` Vijayapura PUCB (`86.25%`, `8.18%` NPA), `0105` Belagavi PUCB (`87.20%`, `₹92.0L` SMA-2), `0107` Chikkodi Main Rd PUCB (`88.00%`, `6.13%` NPA).
- **Product Concentration:** `PL` (`11.44%` NPA, `₹10.19 Cr`), `MSME` (`7.44%`, `₹5.14 Cr`), `GL` (`5.16%`, `₹0.55 Cr`), `VL` (`4.06%`, `₹4.12 Cr`), `HL` (`2.49%`, `₹13.67 Cr`), `LAP` (`1.72%`, `₹2.66 Cr`).
- **Early Trouble & Delegation:** `646` loans (`₹44.59 Cr` non-NPA) had `>=2` NACH bounces in Aug–Oct 2026. **40 loans** were approved above officer delegation limits (`14` officers), led by **`OF0038` Ravi Badiger (`Scale I`, `1013` Belagavi Stn Rd)** with **23 of 40** breaches (`₹1.37 Cr`), alongside the 22 shared agent mobiles in Branch `1013`.

---

## Stage 3: What Should the Board Do? (Model, Dashboard & One-Page Recommendation)

- **Status:** Completed
- **Deliverables:**
  - **Excel Workbook:** [Meridian_Crest_Board_Pack.xlsx](file:///e:/Meridian%20Bank/Meridian_Crest_Board_Pack.xlsx) (`9` sheets: `Dashboard`, `Inputs_Reference`, `Model_Loan_Book`, `Panel1_Provisioning`, `Panel2_Concentration_Limits`, `Panel3_Migration_Vintage`, `Panel4_NPA_Bridge`, `Watchlist_6M_Efficiency`, `Pivot_Analysis` with native PivotTables, `INDEX/MATCH` lookups, `SUMIFS`/`COUNTIFS` dynamic filters, and `0` formula errors).
  - **One-Page CRO Dashboard PDF:** [Meridian_Crest_CRO_Dashboard.pdf](file:///e:/Meridian%20Bank/Meridian_Crest_CRO_Dashboard.pdf)
  - **One-Page Board Recommendation:** [Meridian_Crest_Board_Recommendation.pdf](file:///e:/Meridian%20Bank/Meridian_Crest_Board_Recommendation.pdf) & [Meridian_Crest_Board_Recommendation.md](file:///e:/Meridian%20Bank/Meridian_Crest_Board_Recommendation.md)
- **Key Stage 3 Outcomes:**
  - **Provisioning & Stress Test:** Base RBI provisioning is **`₹10.22 Cr`** (`₹10,22,06,696.49`). Under a 50% `SMA-2 → NPA` slippage assumption, provisioning increases by **`+₹0.41 Cr`** to **`₹10.63 Cr`** (or **`+₹0.81 Cr`** to **`₹11.03 Cr`** at 100% slippage).
  - **25 Recovery Officers Split:** Allocated proportionally by `NPA + SMA-2` exposure across the top 14 branches (`₹24.76 Cr` = `60.0%` of zone `NPA+SMA-2`), led by `1013` Belagavi Stn Rd (4), `0102` Bailhongal PUCB (3), `1002` Dharwad Stn Rd (3), `0101` (2), `0105` (2), `1018` (2), `1008` (2), and 1 each at `0108`, `1016`, `0106`, `1020`, `1024`, `0107`, `1001`.
  - **Lending Power Suspension Test:** **10 branches** triggered for local sanctioning suspension (`NPA ≥ 6.0%` OR `6M CE < 90.0%` OR `Over-Limit ≥ 10`): `1013`, `1008`, `1020`, `0109`, `0106`, `0103`, `0107`, `0105`, `0104`, `0101`.
