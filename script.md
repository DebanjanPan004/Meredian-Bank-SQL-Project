# Demo Video Presentation Script — Debanjan Pan (Role 1)

**Team:** `TEAM ALGORIDERS`  
**Presenter:** Debanjan Pan (`dp2503@srmist.edu.in`)  
**Role 1:** Data Build & Reconciliation (`A0.1`, `A1.1`, `A1.2`)  
**Target Duration:** 5 minutes (full version below; see *Quick 3:30 Trim Guide* at bottom if matching Section 10's `1:00–4:30` slot)

---

## Files & Exact Locations to Open Before Recording

| Step | What to Show on Screen | Exact File Location / MySQL Query |
|---|---|---|
| 1 | End-to-end SQL script (Stage 0 schema + Stage 1 load & audit) | `e:\Meridian Bank\MeridianCrest_Solution.sql` ([open](file:///e:/Meridian%20Bank/MeridianCrest_Solution.sql)) — Stage 0: lines `15–270`, CSV load: lines `276–430`, Audit tables: lines `519–617` |
| 2 | Bank's source manifest control file (for comparison) | `e:\Meridian Bank\Meridian_Crest_Bank_Data_Pack\load_manifest.csv` ([open](file:///e:/Meridian%20Bank/Meridian_Crest_Bank_Data_Pack/load_manifest.csv)) |
| 3 | Master Data Quality Log (`Q1.1–Q1.8`, `28` issues) | `e:\Meridian Bank\Data_Quality_Log.csv` ([open](file:///e:/Meridian%20Bank/Data_Quality_Log.csv)) — Focus on rows `2–6` (`Q1.1`) and `7–29` (`Q1.3–Q1.8` preview) |
| 4 | Written answers & Load/Findings tables (`A0.1`, `A1.1`, `A1.2`) | `e:\Meridian Bank\Solution_Document.pdf` ([open](file:///e:/Meridian%20Bank/Solution_Document.pdf)) — Pages `5–8` (or `stages.md` at `e:\Meridian Bank\stages.md`) |
| 5 | Live MySQL verification queries (keep ready in MySQL Workbench / CLI) | Database `meridian_crest_bank` — run the 3 queries below live |

### Live MySQL Queries to Run During Your Segment
```sql
USE meridian_crest_bank;

-- Query 1 (at 0:45 — Stage 0 + A1.1 All 18 Tables, Row Counts & Control Totals):
SELECT m.file_name, m.source_system, m.expected_rows, m.actual_loaded_rows,
       (m.actual_loaded_rows - m.expected_rows) AS row_diff,
       ROUND(m.manifest_control_total / 1e7, 2) AS expected_cr,
       ROUND(m.raw_loaded_total / 1e7, 2) AS loaded_cr
FROM stage1_manifest_reconciliation m
UNION ALL
SELECT 'load_manifest.csv', 'BANK', 17, COUNT(*), COUNT(*) - 17, NULL, NULL FROM load_manifest;

-- Query 2 (at 2:10 — A1.1 Data Warehouse Failure Audit):
SELECT discrepancy_type, COUNT(*) AS loans,
       ROUND(SUM(COALESCE(cbs_outstanding, 0)) / 1e7, 2) AS cbs_cr,
       ROUND(SUM(COALESCE(dw_outstanding, 0)) / 1e7, 2) AS dw_cr,
       ROUND(SUM(net_cbs_minus_dw) / 1e7, 2) AS net_gap_cr
FROM stage1_warehouse_audit
GROUP BY discrepancy_type;

-- Query 3 (at 4:15 — Final Bank Control Tie-Back):
SELECT
  (SELECT COUNT(*) FROM loan_accounts) AS raw_rows,
  ROUND((SELECT SUM(fn_clean_amount(outstanding_principal)) FROM loan_accounts) / 1e7, 2) AS raw_cr,
  (SELECT COUNT(*) FROM clean_loan_accounts) AS clean_loans,
  (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts) AS clean_exact_inr,
  (SELECT SUM(outstanding_principal) FROM cbs_extract_oct2026) AS cbs_exact_inr,
  ((SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts) - (SELECT SUM(outstanding_principal) FROM cbs_extract_oct2026)) AS diff_inr;
```

*(Optional command to show `MeridianCrest_Solution.sql` executing cleanly in PowerShell/MySQL CLI before switching to Workbench:)*
```powershell
Get-Content "e:\Meridian Bank\MeridianCrest_Solution.sql" -Raw | & "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p<YOUR_MYSQL_PASSWORD> --local-infile=1
```

---

## 5-Minute Spoken Presentation Script

### 0:00 – 0:45 | Intro & Stage 0 Database Build (`A0.1`)
> **[ON SCREEN: Open `e:\Meridian Bank\MeridianCrest_Solution.sql` around lines `15–270`, and trigger execution in terminal / MySQL Workbench. Optionally flash Page 5 of `e:\Meridian Bank\Solution_Document.pdf` showing the 18-table Load Table.]**

"Thanks Aritra. Hi everyone, I'm **Debanjan Pan**, handling **Role 1 — Data Build and Reconciliation** covering Stage 0 (`A0.1`) and Stage 1 (`A1.1` and `A1.2`).

Before touching any NPA numbers, we needed one clean, reproducible MySQL foundation built directly from the bank's data dictionary and data pack. Right now on screen, you can see our single end-to-end script, **`MeridianCrest_Solution.sql`**, running from scratch.

In **Stage 0**, we created **18 tables** in MySQL (`meridian_crest_bank`) covering core reference tables (`regions`, `branches`, `products`, `officers`), customer and identity tables (`customers`, `customer_contacts`, `legacy_id_map`), loan-level transaction tables (`loan_accounts`, `disbursements`, `collateral`, `emi_schedule`, `repayments`, `nach_mandates`), and the four control and department files (`finance_npa_oct2026`, `risk_npa_oct2026`, `cbs_extract_oct2026`, `dw_snapshot_oct2026`, plus `load_manifest`).

We enforced strict **primary keys** on every table—for example `ifsc` on `branches`, `record_id` on raw `loan_accounts`, and composite `(loan_id, instalment_no)` on `emi_schedule`—along with **foreign keys** linking `branches` to `regions`, closed branches to `merged_into_ifsc`, `officers` to `branches`, and `customer_contacts` to `customers`. Notice that raw text fields from CBS-M and CBS-P were intentionally staged safely as `VARCHAR` first so we wouldn't silently corrupt mixed dates or rupee-formatted amounts during ingestion."

---

### 0:45 – 2:10 | Ingestion Check & `A1.1` Manifest Audit ("Is Everything Here?")
> **[ON SCREEN: Run **Query 1** (`stage1_manifest_reconciliation`) in MySQL and show `e:\Meridian Bank\Meridian_Crest_Bank_Data_Pack\load_manifest.csv` alongside `loan_accounts.csv` having `8366` vs `8266` rows.]**

"That brings us directly to **Question 1.1: Is everything here?** The short answer is **no**.

As our `stage1_manifest_reconciliation` output shows, **16 out of 17 manifest-listed CSV files matched expected row counts and control totals**—for example `7,645` customers, `161,224` EMI schedule rows, and `155,741` repayments.

However, **two major completeness failures** immediately stood out:

**First, `loan_accounts.csv` arrived with `8,366` rows against `8,266` expected**—a net difference of **+100 rows** and **₹14.27 crore** of raw balance inflation. When we audited batch-by-batch, we actually found **102 redundant rows** (`64` exact `B03` batch duplicates and `38` `B07` late balance updates where the old row wasn't overwritten—together accounting for **₹14.52 crore** of overstated principal). At the same time, **2 genuinely active loans—`MCL0105074` and `MCL0105200` worth ₹0.26 crore—were completely missing from `loan_accounts.csv`**, even though they appeared in `cbs_extract_oct2026`, schedules, disbursements, and NPA extracts. So `+102` duplicates minus `2` omitted loans gave that deceptive `+100` net row count."

---

### 2:10 – 3:05 | Data Warehouse Failure Audit (`stage1_warehouse_audit`)
> **[ON SCREEN: Run **Query 2** (`stage1_warehouse_audit`) in MySQL and briefly show Page 6 (`F-01` to `F-05`) of `e:\Meridian Bank\Solution_Document.pdf`.]**

"**Second, the Data Warehouse snapshot—`dw_snapshot_oct2026`—failed to load October data cleanly.**

Comparing `dw_snapshot_oct2026` (`8,235` rows, **₹969.05 crore**) against the authoritative core banking extract `cbs_extract_oct2026` (`8,266` rows, **₹974.51 crore**) revealed a net gap of **`-31` loans and `-₹5.46 crore`**. Specifically, our warehouse audit flagged three distinct defects:
1. **37 standard CBS-P (Pavanpur) loans worth ₹5.53 crore were completely dropped** by the DWH ETL pipeline.
2. **6 closed or settled loans worth ₹0.01 crore** were left behind as stale extra records.
3. **41 matched loans disagreed with CBS** (`29` stale balances overstated by `₹0.05 crore`, and `12` NPA loans wrongly tagged as `STD` in the warehouse).

Because of this, we flagged `dw_snapshot_oct2026` as unreliable in `stage1_warehouse_audit`, deduplicated `loan_accounts` by keeping the latest `load_timestamp` and `record_id`, and recovered the 2 omitted loans directly from `cbs_extract_oct2026`, schedules, and disbursements."

---

### 3:05 – 4:15 | `A1.2` Baseline Data Quality Audit ("How Bad Is It?")
> **[ON SCREEN: Switch to `e:\Meridian Bank\Data_Quality_Log.csv` and scroll through rows `2–29`, or show Findings `F-06` to `F-10` on Page 7 of `e:\Meridian Bank\Solution_Document.pdf`.]**

"Next, before cleaning a single record, we answered **Question 1.2: How bad is it?**—cataloguing every defect by table, column, source system, row count, and rupee exposure in **`Data_Quality_Log.csv`**.

What we found splits cleanly by source system:
- **CBS-P (legacy Pavanpur Co-operative Bank)** drives format, unit, and system-convention issues: `2,543` dirty `LAST, FIRST` customer names, `683` spaced/lowercase PANs, `2,188` `+91` or spaced mobile numbers, `2,711` text-formatted amounts (`₹` symbols and `L` for lakhs), `2,711` mixed dates (`DD/MM/YYYY`, `DD-Mon-YYYY`, and 5-digit Excel serials), **`519` loans worth ₹88.36 crore stored with decimal rates below 1** (`0.12` instead of `12.00%`), and **`967` Personal Loans worth ₹25.67 crore quoted on a flat-rate basis**. Even `disbursements` (`3,224` rows) and `collateral` (`1,682` rows) carried dirty CBS-P strings.
- Meanwhile, **CBS-M, Vendor, and DWH** drive structural and integrity gaps: `102` duplicates and `2` missing loans, **`815` `MM/DD/YYYY` dates**, `20` CBS-M EMI typos (`₹2.24 crore`), **`15` false vendor `NAME`-only identity matches (`₹0.89 crore`)**, `113` cross-bank duplicate borrowers missed by the vendor (`₹17.25 crore`), colliding branch codes (`1007`, `1012`, `1019`) across both banks, `712` loans still tagged to `7` closed branches (`₹75.72 crore`), `112` missing officer IDs (`₹15.27 crore`), and **`152` secured MSME loans (`₹22.30 crore`) missing collateral records**."

---

### 4:15 – 5:00 | Reconciliation Against the Bank's Totals & Handoff
> **[ON SCREEN: Run **Query 3** in MySQL showing `raw_rows = 8366` / `raw_cr = 988.78`, `clean_loans = 8266`, `clean_exact_inr = 9745135816.49`, and `cbs_exact_inr = 9745135816.49`.]**

"To prove our foundation is exact before moving to analytics, here is our **reconciliation against the bank's control totals**:
- Raw delivery in `loan_accounts.csv` totaled **`8,366` rows and `₹988.78 crore`**.
- Removing the `102` duplicate and superseded batch rows (`-₹14.52 crore`) and recovering the `2` omitted active loans (`+₹0.26 crore`) gives **`8,266` unique loans** and **`₹974.51 crore`**—specifically **`₹9,745,135,816.49`**.
- As you can see in this query output, `clean_loan_accounts` matches `cbs_extract_oct2026` and `load_manifest` to **0.00 paise** with **zero discrepancies**.

With a 100%-reconciled database and `Data_Quality_Log.csv` locked in, I'll hand over to **Jashwant** to walk through how we cleaned customer records, resolved cross-bank borrower identities, standardised loan terms, and flagged rule breaches in Stage 1."

---

## Quick 3:30 Trim Guide (For `1:00–4:30` Slot in Section 10)
If your team keeps strictly to the **3 min 30 sec** slot in `Solution_Document.pdf` Page 22:
- Shorten **3:05–4:15 (`A1.2`)** to just the 4 headline findings (`519` decimal rates, `967` flat-rate PLs, `15` false vendor matches vs `113` missed duplicates, and `152` uncollateralised MSME loans) and point viewers to `Data_Quality_Log.csv` (saving ~60s).
- Trim the FK enumeration in **0:00–0:45** by 2 sentences (saving ~30s).

