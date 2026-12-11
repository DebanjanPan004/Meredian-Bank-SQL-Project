# Meredian Bank - SQL Project

End-to-end MySQL data engineering, reconciliation, borrower identity resolution, RBI NPA audit, and Board Risk Committee analytics package for **Meridian Crest Bank (Hubballi Zone · Project Ekatra)**.

## Key Deliverables

- **`MeridianCrest_Solution.sql`** (`meridian_crest_ekatra.sql`): End-to-end reproducible MySQL 8.0 pipeline covering Stage 0 (18-table schema & CSV ingestion), Stage 1 (manifest/warehouse audits, helper parsers `fn_clean_date`/`fn_clean_amount`/`fn_title_case`, cross-bank `borrower_identity_map`, `clean_loan_accounts`, rule breaches), and Stage 2 (FIFO DPD calculation, RBI borrower-wise contagion, 10-step Finance-to-True-to-Risk NPA bridge, Sep→Oct migration, vintage/channel/month-end claim tests, 6-month branch collection efficiency, and watchlist).
- **`Data_Quality_Log.csv`**: Complete audit log of all `28` anomaly categories across `CBS-M`, `CBS-P`, `VENDOR`, and `DWH`.
- **`Results/`** (and `stage2_exports/`): All `6` verified Stage 2 CSV analytical outputs.
- **`Stage3_Workbook.xlsx`** (`Meridian_Crest_Board_Pack.xlsx`): Dynamic `SUMIFS`/`COUNTIFS` filterable CRO provisioning & governance model with 4 executive panels and PivotTables.
- **`Recommendation.pdf`** (`Meridian_Crest_Board_Recommendation.pdf`), **`Meridian_Crest_CRO_Dashboard.pdf`**, **`A3_5_Dashboard_and_Decision.pdf`**, and **`Solution_Document.pdf`**: Board Risk Committee deliverables and complete case documentation.

## Verified Headline Metrics (As at 31 Oct 2026)

| Metric | Value | Notes |
|---|---|---|
| Active Loan Book | `₹974.51 Cr` (`8,266` loans) | Matches `cbs_extract_oct2026.csv` (`₹9,745,135,816.49`) to `₹0.00` |
| Unified Borrowers | `7,222` | `7,645` customer IDs deduplicated (`423` merges, `15` false vendor matches refused) |
| True Gross NPA | `3.73%` (`₹36.33 Cr`, `533` loans) | Reconciles Finance (`3.08%` / `₹30.02 Cr`) and Risk (`4.42%` / `₹43.07 Cr`) |
| Base / Stressed Provision | `₹10.22 Cr` / `₹10.63 Cr` | `+₹0.41 Cr` at `50%` SMA-2 slip (`+₹0.81 Cr` at `100%`) |
| Governance Breaches | `296` loans (`₹82.80 Cr`) | `40` over-limit approvals (`23` by `OF0038`), `152` uncollateralised MSME loans |
| Board Actions | `25` officers · `10` suspensions | `25` recovery officers to `14` hubs (`13` Belagavi); freeze local lending at `10` failing branches |

## Repository Structure

```text
├── MeridianCrest_Solution.sql          # Full Stage 0-2 MySQL pipeline
├── Data_Quality_Log.csv                # 28-row master data quality catalogue
├── Results/                            # Stage 2 exported CSV tables (6 files)
├── Stage3_Workbook.xlsx                # Interactive CRO Excel model & dashboard
├── Meridian_Crest_CRO_Dashboard.pdf    # 1-page interactive CRO dashboard export
├── A3_5_Dashboard_and_Decision.pdf     # Expanded 5-page Landscape A4 A3.5 brief
├── Recommendation.pdf                  # 1-page Board Risk Committee recommendation
├── Solution_Document.pdf               # Full team solution report
├── stages.md                           # Stage-by-stage technical verification log
├── script.md                           # Demo presentation script & SQL queries
└── Meridian_Crest_Bank_Data_Pack/      # Source CSVs, manifest & Excel references
```
