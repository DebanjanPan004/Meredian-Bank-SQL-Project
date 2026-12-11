-- ============================================================================
-- Meridian Crest Bank · Hubballi Zone · Project Ekatra
-- Complete SQL Script: Stage 0 (Schema) + Stage 1 (Load, Audit & Clean)
-- ============================================================================
-- Execution note:
--   Run with UTF-8 and local_infile enabled:
--   mysql --local-infile=1 --default-character-set=utf8mb4 -u root -p < meridian_crest_ekatra.sql
-- ============================================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET GLOBAL local_infile = 1;
SET SQL_SAFE_UPDATES = 0;

-- ============================================================================
-- STAGE 0: DATABASE AND RAW TABLE CREATION (DATA DICTIONARY)
-- ============================================================================

DROP DATABASE IF EXISTS meridian_crest_bank;
CREATE DATABASE meridian_crest_bank
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE meridian_crest_bank;

-- ----------------------------------------------------------------------------
-- REFERENCE DATA
-- ----------------------------------------------------------------------------

-- T1: regions (regions.csv)
CREATE TABLE regions (
    region_id       VARCHAR(4)  NOT NULL,
    region_name     VARCHAR(40) NOT NULL,
    region_hq_city  VARCHAR(40) NOT NULL,
    PRIMARY KEY (region_id)
) ENGINE=InnoDB;

-- T2: branches (branches.csv)
CREATE TABLE branches (
    ifsc              CHAR(11)    NOT NULL,
    branch_code       VARCHAR(6)  NOT NULL,
    source_system     VARCHAR(5)  NOT NULL,
    branch_name       VARCHAR(60) NOT NULL,
    city              VARCHAR(40) NOT NULL,
    district          VARCHAR(40) NOT NULL,
    region_id         VARCHAR(4)  NOT NULL,
    branch_status     VARCHAR(10) NOT NULL,
    opened_on         DATE        NOT NULL,
    closed_on         DATE        NULL,
    merged_into_ifsc  CHAR(11)    NULL,
    PRIMARY KEY (ifsc),
    CONSTRAINT fk_branches_region
        FOREIGN KEY (region_id) REFERENCES regions (region_id),
    CONSTRAINT fk_branches_merged_into
        FOREIGN KEY (merged_into_ifsc) REFERENCES branches (ifsc)
) ENGINE=InnoDB;

-- T3: products (products.csv)
CREATE TABLE products (
    product_code       VARCHAR(6)   NOT NULL,
    product_name       VARCHAR(40)  NOT NULL,
    secured_flag       CHAR(1)      NOT NULL,
    max_tenure_months  SMALLINT     NOT NULL,
    min_rate           DECIMAL(5,2) NOT NULL,
    max_rate           DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (product_code)
) ENGINE=InnoDB;

-- T4: officers (officers.csv)
CREATE TABLE officers (
    officer_id      VARCHAR(10) NOT NULL,
    officer_name    VARCHAR(60) NOT NULL,
    grade           VARCHAR(10) NOT NULL,
    home_ifsc       CHAR(11)    NOT NULL,
    joined_on       DATE        NOT NULL,
    officer_status  VARCHAR(10) NOT NULL,
    PRIMARY KEY (officer_id),
    CONSTRAINT fk_officers_home_ifsc
        FOREIGN KEY (home_ifsc) REFERENCES branches (ifsc)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- CUSTOMERS
-- ----------------------------------------------------------------------------

-- T5: customers (customers.csv)
CREATE TABLE customers (
    customer_id    VARCHAR(15) NOT NULL,
    source_system  VARCHAR(5)  NULL,
    customer_name  VARCHAR(80) NULL,
    pan            VARCHAR(12) NULL,
    date_of_birth  VARCHAR(20) NULL,
    gender         VARCHAR(10) NULL,
    occupation     VARCHAR(30) NULL,
    kyc_status     VARCHAR(12) NULL,
    created_on     VARCHAR(20) NULL,
    PRIMARY KEY (customer_id)
) ENGINE=InnoDB;

-- T6: customer_contacts (customer_contacts.csv)
CREATE TABLE customer_contacts (
    contact_id     INT          NOT NULL,
    customer_id    VARCHAR(15)  NOT NULL,
    contact_type   VARCHAR(10)  NOT NULL,
    contact_value  VARCHAR(150) NULL,
    is_primary     CHAR(1)      NOT NULL,
    updated_on     DATE         NULL,
    PRIMARY KEY (contact_id),
    CONSTRAINT fk_customer_contacts_customer
        FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
) ENGINE=InnoDB;

-- T7: legacy_id_map (legacy_id_map.csv)
CREATE TABLE legacy_id_map (
    pavanpur_customer_id  VARCHAR(15) NOT NULL,
    meridian_customer_id  VARCHAR(15) NOT NULL,
    match_basis           VARCHAR(20) NOT NULL,
    mapped_on             DATE        NOT NULL,
    PRIMARY KEY (pavanpur_customer_id)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- LOANS AND PAYMENTS
-- ----------------------------------------------------------------------------

-- T8: loan_accounts (loan_accounts.csv)
CREATE TABLE loan_accounts (
    record_id               INT         NOT NULL,
    loan_id                 VARCHAR(20) NULL,
    source_system           VARCHAR(5)  NULL,
    load_batch              VARCHAR(12) NULL,
    load_timestamp          DATETIME    NULL,
    customer_id             VARCHAR(15) NULL,
    branch_code             VARCHAR(6)  NULL,
    product                 VARCHAR(30) NULL,
    sourcing_channel        VARCHAR(15) NULL,
    sanctioning_officer_id  VARCHAR(10) NULL,
    sanction_date           VARCHAR(20) NULL,
    sanction_amount         VARCHAR(20) NULL,
    interest_rate           VARCHAR(10) NULL,
    tenure                  VARCHAR(10) NULL,
    emi_amount              VARCHAR(20) NULL,
    first_emi_date          VARCHAR(20) NULL,
    outstanding_principal   VARCHAR(20) NULL,
    cbs_asset_class         VARCHAR(10) NULL,
    PRIMARY KEY (record_id)
) ENGINE=InnoDB;

-- T9: disbursements (disbursements.csv)
CREATE TABLE disbursements (
    disbursement_id    VARCHAR(16) NOT NULL,
    loan_id            VARCHAR(20) NOT NULL,
    tranche_no         SMALLINT    NOT NULL,
    disbursement_date  VARCHAR(20) NULL,
    amount             VARCHAR(20) NULL,
    payment_mode       VARCHAR(10) NULL,
    PRIMARY KEY (disbursement_id)
) ENGINE=InnoDB;

-- T10: collateral (collateral.csv)
CREATE TABLE collateral (
    collateral_id      VARCHAR(16)  NOT NULL,
    loan_id            VARCHAR(20)  NOT NULL,
    collateral_type    VARCHAR(20)  NULL,
    description        VARCHAR(100) NULL,
    gold_weight_grams  DECIMAL(8,2) NULL,
    valuation_amount   VARCHAR(20)  NULL,
    valuation_date     VARCHAR(20)  NULL,
    PRIMARY KEY (collateral_id)
) ENGINE=InnoDB;

-- T11: emi_schedule (emi_schedule.csv)
CREATE TABLE emi_schedule (
    loan_id              VARCHAR(20)   NOT NULL,
    instalment_no        SMALLINT      NOT NULL,
    due_date             DATE          NOT NULL,
    emi_due              DECIMAL(12,2) NOT NULL,
    principal_component  DECIMAL(12,2) NOT NULL,
    interest_component   DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (loan_id, instalment_no)
) ENGINE=InnoDB;

-- T12: repayments (repayments.csv)
CREATE TABLE repayments (
    payment_id      VARCHAR(16)   NOT NULL,
    loan_id         VARCHAR(20)   NOT NULL,
    payment_date    DATE          NOT NULL,
    amount          DECIMAL(12,2) NOT NULL,
    payment_mode    VARCHAR(10)   NOT NULL,
    payment_status  VARCHAR(10)   NOT NULL,
    reversal_of     VARCHAR(16)   NULL,
    PRIMARY KEY (payment_id)
) ENGINE=InnoDB;

-- T13: nach_mandates (nach_mandates.csv)
CREATE TABLE nach_mandates (
    mandate_id      VARCHAR(16)   NOT NULL,
    loan_id         VARCHAR(20)   NOT NULL,
    debit_bank      VARCHAR(40)   NOT NULL,
    account_last4   CHAR(4)       NOT NULL,
    max_amount      DECIMAL(12,2) NOT NULL,
    start_date      DATE          NOT NULL,
    end_date        DATE          NULL,
    mandate_status  VARCHAR(10)   NOT NULL,
    PRIMARY KEY (mandate_id)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- REPORTS AND PIPELINE
-- ----------------------------------------------------------------------------

-- T14: finance_npa_oct2026 (finance_npa_oct2026.csv)
CREATE TABLE finance_npa_oct2026 (
    loan_id                VARCHAR(20)   NOT NULL,
    customer_id            VARCHAR(15)   NOT NULL,
    branch_code            VARCHAR(6)    NOT NULL,
    outstanding_principal  DECIMAL(14,2) NOT NULL,
    asset_class            VARCHAR(10)   NOT NULL,
    report_date            DATE          NOT NULL,
    PRIMARY KEY (loan_id)
) ENGINE=InnoDB;

-- T15: risk_npa_oct2026 (risk_npa_oct2026.csv)
CREATE TABLE risk_npa_oct2026 (
    loan_id                VARCHAR(20)   NOT NULL,
    customer_id            VARCHAR(15)   NOT NULL,
    branch_code            VARCHAR(6)    NOT NULL,
    outstanding_principal  DECIMAL(14,2) NOT NULL,
    dpd                    INT           NOT NULL,
    asset_class            VARCHAR(10)   NOT NULL,
    report_date            DATE          NOT NULL,
    PRIMARY KEY (loan_id)
) ENGINE=InnoDB;

-- T16: cbs_extract_oct2026 (cbs_extract_oct2026.csv)
CREATE TABLE cbs_extract_oct2026 (
    loan_id                VARCHAR(20)   NOT NULL,
    branch_code            VARCHAR(6)    NOT NULL,
    product_code           VARCHAR(6)    NOT NULL,
    outstanding_principal  DECIMAL(14,2) NOT NULL,
    emi_amount             DECIMAL(12,2) NOT NULL,
    cbs_asset_class        VARCHAR(10)   NOT NULL,
    extract_date           DATE          NOT NULL,
    PRIMARY KEY (loan_id)
) ENGINE=InnoDB;

-- T17: dw_snapshot_oct2026 (dw_snapshot_oct2026.csv)
CREATE TABLE dw_snapshot_oct2026 (
    loan_id                VARCHAR(20)   NOT NULL,
    branch_code            VARCHAR(6)    NOT NULL,
    product_code           VARCHAR(6)    NOT NULL,
    outstanding_principal  DECIMAL(14,2) NOT NULL,
    emi_amount             DECIMAL(12,2) NOT NULL,
    cbs_asset_class        VARCHAR(10)   NOT NULL,
    dw_load_date           DATE          NOT NULL,
    PRIMARY KEY (loan_id)
) ENGINE=InnoDB;

-- T18: load_manifest (load_manifest.csv)
CREATE TABLE load_manifest (
    file_name       VARCHAR(60)   NOT NULL,
    source_system   VARCHAR(10)   NOT NULL,
    extract_date    DATE          NOT NULL,
    expected_rows   INT           NOT NULL,
    control_column  VARCHAR(40)   NULL,
    control_total   DECIMAL(16,2) NULL,
    delivered_on    DATETIME      NOT NULL,
    PRIMARY KEY (file_name)
) ENGINE=InnoDB;


-- ============================================================================
-- STAGE 1: LOAD RAW DATA, AUDIT COMPLETENESS, CLEAN & RECONCILE
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1.1A Load all 18 CSV files into raw Stage 0 tables
-- ----------------------------------------------------------------------------

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/regions.csv'
INTO TABLE regions CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(region_id, region_name, region_hq_city);

SET FOREIGN_KEY_CHECKS = 0;
LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/branches.csv'
INTO TABLE branches CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(ifsc, branch_code, source_system, branch_name, city, district, region_id, branch_status, opened_on, @v_closed_on, @v_merged_into_ifsc)
SET closed_on = NULLIF(@v_closed_on, ''),
    merged_into_ifsc = NULLIF(@v_merged_into_ifsc, '');
SET FOREIGN_KEY_CHECKS = 1;

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/products.csv'
INTO TABLE products CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(product_code, product_name, secured_flag, max_tenure_months, min_rate, max_rate);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/officers.csv'
INTO TABLE officers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(officer_id, officer_name, grade, home_ifsc, joined_on, officer_status);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/customers.csv'
INTO TABLE customers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(customer_id, @v_source_system, @v_customer_name, @v_pan, @v_date_of_birth, @v_gender, @v_occupation, @v_kyc_status, @v_created_on)
SET source_system = NULLIF(@v_source_system, ''),
    customer_name = NULLIF(@v_customer_name, ''),
    pan           = NULLIF(@v_pan, ''),
    date_of_birth = NULLIF(@v_date_of_birth, ''),
    gender        = NULLIF(@v_gender, ''),
    occupation    = NULLIF(@v_occupation, ''),
    kyc_status    = NULLIF(@v_kyc_status, ''),
    created_on    = NULLIF(@v_created_on, '');

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/customer_contacts.csv'
INTO TABLE customer_contacts CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(contact_id, customer_id, contact_type, @v_contact_value, is_primary, @v_updated_on)
SET contact_value = NULLIF(@v_contact_value, ''),
    updated_on    = NULLIF(@v_updated_on, '');

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/legacy_id_map.csv'
INTO TABLE legacy_id_map CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(pavanpur_customer_id, meridian_customer_id, match_basis, mapped_on);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/loan_accounts.csv'
INTO TABLE loan_accounts CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(record_id, @v_loan_id, @v_source_system, @v_load_batch, @v_load_timestamp, @v_customer_id, @v_branch_code, @v_product, @v_sourcing_channel, @v_sanctioning_officer_id, @v_sanction_date, @v_sanction_amount, @v_interest_rate, @v_tenure, @v_emi_amount, @v_first_emi_date, @v_outstanding_principal, @v_cbs_asset_class)
SET loan_id                = NULLIF(@v_loan_id, ''),
    source_system          = NULLIF(@v_source_system, ''),
    load_batch             = NULLIF(@v_load_batch, ''),
    load_timestamp         = NULLIF(@v_load_timestamp, ''),
    customer_id            = NULLIF(@v_customer_id, ''),
    branch_code            = NULLIF(@v_branch_code, ''),
    product                = NULLIF(@v_product, ''),
    sourcing_channel       = NULLIF(@v_sourcing_channel, ''),
    sanctioning_officer_id = NULLIF(@v_sanctioning_officer_id, ''),
    sanction_date          = NULLIF(@v_sanction_date, ''),
    sanction_amount        = NULLIF(@v_sanction_amount, ''),
    interest_rate          = NULLIF(@v_interest_rate, ''),
    tenure                 = NULLIF(@v_tenure, ''),
    emi_amount             = NULLIF(@v_emi_amount, ''),
    first_emi_date         = NULLIF(@v_first_emi_date, ''),
    outstanding_principal  = NULLIF(@v_outstanding_principal, ''),
    cbs_asset_class        = NULLIF(@v_cbs_asset_class, '');

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/disbursements.csv'
INTO TABLE disbursements CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(disbursement_id, loan_id, tranche_no, @v_disbursement_date, @v_amount, @v_payment_mode)
SET disbursement_date = NULLIF(@v_disbursement_date, ''),
    amount            = NULLIF(@v_amount, ''),
    payment_mode      = NULLIF(@v_payment_mode, '');

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/collateral.csv'
INTO TABLE collateral CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(collateral_id, loan_id, @v_collateral_type, @v_description, @v_gold_weight_grams, @v_valuation_amount, @v_valuation_date)
SET collateral_type   = NULLIF(@v_collateral_type, ''),
    description       = NULLIF(@v_description, ''),
    gold_weight_grams = NULLIF(@v_gold_weight_grams, ''),
    valuation_amount  = NULLIF(@v_valuation_amount, ''),
    valuation_date    = NULLIF(@v_valuation_date, '');

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/emi_schedule.csv'
INTO TABLE emi_schedule CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(loan_id, instalment_no, due_date, emi_due, principal_component, interest_component);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/repayments.csv'
INTO TABLE repayments CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(payment_id, loan_id, payment_date, amount, payment_mode, payment_status, @v_reversal_of)
SET reversal_of = NULLIF(@v_reversal_of, '');

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/nach_mandates.csv'
INTO TABLE nach_mandates CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(mandate_id, loan_id, debit_bank, account_last4, max_amount, start_date, @v_end_date, mandate_status)
SET end_date = NULLIF(@v_end_date, '');

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/finance_npa_oct2026.csv'
INTO TABLE finance_npa_oct2026 CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(loan_id, customer_id, branch_code, outstanding_principal, asset_class, report_date);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/risk_npa_oct2026.csv'
INTO TABLE risk_npa_oct2026 CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(loan_id, customer_id, branch_code, outstanding_principal, dpd, asset_class, report_date);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/cbs_extract_oct2026.csv'
INTO TABLE cbs_extract_oct2026 CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(loan_id, branch_code, product_code, outstanding_principal, emi_amount, cbs_asset_class, extract_date);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/dw_snapshot_oct2026.csv'
INTO TABLE dw_snapshot_oct2026 CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(loan_id, branch_code, product_code, outstanding_principal, emi_amount, cbs_asset_class, dw_load_date);

LOAD DATA LOCAL INFILE 'e:/Meridian Bank/Meridian_Crest_Bank_Data_Pack/load_manifest.csv'
INTO TABLE load_manifest CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(file_name, source_system, extract_date, expected_rows, @v_control_column, @v_control_total, delivered_on)
SET control_column = NULLIF(@v_control_column, ''),
    control_total  = NULLIF(@v_control_total, '');


-- ----------------------------------------------------------------------------
-- 1.1B Helper Functions for Cleaning Dates, Amounts, and Names
-- ----------------------------------------------------------------------------

DROP FUNCTION IF EXISTS fn_clean_amount;
DROP FUNCTION IF EXISTS fn_clean_date;
DROP FUNCTION IF EXISTS fn_title_case;

DELIMITER $$

-- Parses raw rupee strings ("₹12,10,000", "33.17 L", "1003000.00") to DECIMAL(14,2)
CREATE FUNCTION fn_clean_amount(raw_val VARCHAR(40))
RETURNS DECIMAL(14,2)
DETERMINISTIC
BEGIN
    DECLARE v VARCHAR(40);
    IF raw_val IS NULL OR TRIM(raw_val) = '' THEN
        RETURN NULL;
    END IF;
    SET v = TRIM(REPLACE(REPLACE(raw_val, '₹', ''), ',', ''));
    IF RIGHT(UPPER(v), 1) = 'L' THEN
        RETURN ROUND(CAST(TRIM(LEFT(v, LENGTH(v) - 1)) AS DECIMAL(16,4)) * 100000, 2);
    END IF;
    RETURN ROUND(CAST(v AS DECIMAL(14,2)), 2);
END$$

-- Parses ISO (YYYY-MM-DD), DD-Mon-YYYY, Excel 5-digit serial, or slash dates (source-aware)
CREATE FUNCTION fn_clean_date(raw_val VARCHAR(20), src_sys VARCHAR(5))
RETURNS DATE
DETERMINISTIC
BEGIN
    IF raw_val IS NULL OR TRIM(raw_val) = '' THEN
        RETURN NULL;
    END IF;
    IF raw_val REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN
        RETURN STR_TO_DATE(raw_val, '%Y-%m-%d');
    ELSEIF raw_val REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$' THEN
        RETURN STR_TO_DATE(raw_val, '%d-%b-%Y');
    ELSEIF raw_val REGEXP '^[0-9]{5}$' THEN
        RETURN DATE_ADD('1899-12-30', INTERVAL CAST(raw_val AS UNSIGNED) DAY);
    ELSEIF raw_val REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$' THEN
        IF src_sys = 'CBS-M' THEN
            RETURN STR_TO_DATE(raw_val, '%m/%d/%Y');
        ELSE
            RETURN STR_TO_DATE(raw_val, '%d/%m/%Y');
        END IF;
    END IF;
    RETURN NULL;
END$$

-- Converts ASCII name text to Title Case while preserving spaces and apostrophes
CREATE FUNCTION fn_title_case(s VARCHAR(100))
RETURNS VARCHAR(100)
DETERMINISTIC
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE len INT;
    DECLARE c VARCHAR(1);
    DECLARE prev VARCHAR(1) DEFAULT ' ';
    DECLARE out_str VARCHAR(100) DEFAULT '';

    IF s IS NULL THEN
        RETURN NULL;
    END IF;

    SET s = LOWER(TRIM(s));
    SET len = CHAR_LENGTH(s);

    WHILE i <= len DO
        SET c = SUBSTRING(s, i, 1);
        IF c = ' ' THEN
            SET out_str = CONCAT(out_str, ' ');
        ELSEIF prev IN (' ', '''', '-') THEN
            SET out_str = CONCAT(out_str, UPPER(c));
        ELSE
            SET out_str = CONCAT(out_str, c);
        END IF;
        SET prev = c;
        SET i = i + 1;
    END WHILE;

    RETURN out_str;
END$$

DELIMITER ;


-- ----------------------------------------------------------------------------
-- 1.1C Manifest Reconciliation & Data Warehouse Audit Views/Tables
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS stage1_manifest_reconciliation;
CREATE TABLE stage1_manifest_reconciliation AS
SELECT
    m.file_name,
    m.source_system,
    m.expected_rows,
    CASE m.file_name
        WHEN 'branches.csv'            THEN (SELECT COUNT(*) FROM branches)
        WHEN 'cbs_extract_oct2026.csv' THEN (SELECT COUNT(*) FROM cbs_extract_oct2026)
        WHEN 'collateral.csv'          THEN (SELECT COUNT(*) FROM collateral)
        WHEN 'customer_contacts.csv'   THEN (SELECT COUNT(*) FROM customer_contacts)
        WHEN 'customers.csv'           THEN (SELECT COUNT(*) FROM customers)
        WHEN 'disbursements.csv'       THEN (SELECT COUNT(*) FROM disbursements)
        WHEN 'dw_snapshot_oct2026.csv' THEN (SELECT COUNT(*) FROM dw_snapshot_oct2026)
        WHEN 'emi_schedule.csv'        THEN (SELECT COUNT(*) FROM emi_schedule)
        WHEN 'finance_npa_oct2026.csv' THEN (SELECT COUNT(*) FROM finance_npa_oct2026)
        WHEN 'legacy_id_map.csv'       THEN (SELECT COUNT(*) FROM legacy_id_map)
        WHEN 'loan_accounts.csv'       THEN (SELECT COUNT(*) FROM loan_accounts)
        WHEN 'nach_mandates.csv'       THEN (SELECT COUNT(*) FROM nach_mandates)
        WHEN 'officers.csv'            THEN (SELECT COUNT(*) FROM officers)
        WHEN 'products.csv'            THEN (SELECT COUNT(*) FROM products)
        WHEN 'regions.csv'             THEN (SELECT COUNT(*) FROM regions)
        WHEN 'repayments.csv'          THEN (SELECT COUNT(*) FROM repayments)
        WHEN 'risk_npa_oct2026.csv'    THEN (SELECT COUNT(*) FROM risk_npa_oct2026)
    END AS actual_loaded_rows,
    m.control_column,
    m.control_total AS manifest_control_total,
    CASE m.file_name
        WHEN 'cbs_extract_oct2026.csv' THEN (SELECT SUM(outstanding_principal) FROM cbs_extract_oct2026)
        WHEN 'dw_snapshot_oct2026.csv' THEN (SELECT SUM(outstanding_principal) FROM dw_snapshot_oct2026)
        WHEN 'emi_schedule.csv'        THEN (SELECT SUM(emi_due) FROM emi_schedule)
        WHEN 'loan_accounts.csv'       THEN (SELECT SUM(fn_clean_amount(outstanding_principal)) FROM loan_accounts)
        WHEN 'repayments.csv'          THEN (SELECT SUM(amount) FROM repayments)
        ELSE NULL
    END AS raw_loaded_total
FROM load_manifest m
ORDER BY m.file_name;

DROP TABLE IF EXISTS stage1_warehouse_audit;
CREATE TABLE stage1_warehouse_audit AS
SELECT
    '1_MISSING_FROM_DW' AS discrepancy_type,
    c.loan_id,
    c.branch_code AS cbs_branch,
    NULL AS dw_branch,
    c.product_code AS cbs_product,
    NULL AS dw_product,
    c.outstanding_principal AS cbs_outstanding,
    NULL AS dw_outstanding,
    c.cbs_asset_class AS cbs_asset_class,
    NULL AS dw_asset_class,
    c.outstanding_principal AS net_cbs_minus_dw
FROM cbs_extract_oct2026 c
LEFT JOIN dw_snapshot_oct2026 d ON c.loan_id = d.loan_id
WHERE d.loan_id IS NULL

UNION ALL

SELECT
    '2_EXTRA_IN_DW_NOT_IN_CBS' AS discrepancy_type,
    d.loan_id,
    NULL,
    d.branch_code,
    NULL,
    d.product_code,
    NULL,
    d.outstanding_principal,
    NULL,
    d.cbs_asset_class,
    -d.outstanding_principal
FROM dw_snapshot_oct2026 d
LEFT JOIN cbs_extract_oct2026 c ON d.loan_id = c.loan_id
WHERE c.loan_id IS NULL

UNION ALL

SELECT
    '3_VALUE_MISMATCH_IN_DW' AS discrepancy_type,
    c.loan_id,
    c.branch_code,
    d.branch_code,
    c.product_code,
    d.product_code,
    c.outstanding_principal,
    d.outstanding_principal,
    c.cbs_asset_class,
    d.cbs_asset_class,
    c.outstanding_principal - d.outstanding_principal
FROM cbs_extract_oct2026 c
JOIN dw_snapshot_oct2026 d ON c.loan_id = d.loan_id
WHERE c.branch_code <> d.branch_code
   OR c.product_code <> d.product_code
   OR c.outstanding_principal <> d.outstanding_principal
   OR c.emi_amount <> d.emi_amount
   OR c.cbs_asset_class <> d.cbs_asset_class;


-- ----------------------------------------------------------------------------
-- 1.3 Clean Customer Contacts & Customer Records
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS clean_customer_contacts;
CREATE TABLE clean_customer_contacts AS
WITH parsed AS (
    SELECT
        cc.contact_id,
        cc.customer_id,
        cc.contact_type,
        cc.contact_value AS raw_contact_value,
        cc.is_primary,
        cc.updated_on,
        CASE
            WHEN cc.contact_type = 'MOBILE' THEN REGEXP_REPLACE(IFNULL(cc.contact_value, ''), '[^0-9]', '')
            ELSE NULL
        END AS digits_only
    FROM customer_contacts cc
),
normalized AS (
    SELECT
        p.*,
        CASE
            WHEN p.contact_type <> 'MOBILE' THEN CAST(TRIM(p.raw_contact_value) AS CHAR(150))
            WHEN LENGTH(p.digits_only) = 10 AND p.digits_only REGEXP '^[6-9][0-9]{9}$' THEN CAST(p.digits_only AS CHAR(150))
            WHEN LENGTH(p.digits_only) = 11 AND p.digits_only REGEXP '^0[6-9][0-9]{9}$' THEN CAST(SUBSTRING(p.digits_only, 2) AS CHAR(150))
            WHEN LENGTH(p.digits_only) = 12 AND p.digits_only REGEXP '^91[6-9][0-9]{9}$' THEN CAST(SUBSTRING(p.digits_only, 3) AS CHAR(150))
            ELSE NULL
        END AS clean_contact_value,
        CASE
            WHEN p.contact_type <> 'MOBILE' THEN 'NON_MOBILE'
            WHEN p.raw_contact_value IS NULL OR TRIM(p.raw_contact_value) = '' THEN 'UNFIXABLE_NULL'
            WHEN p.raw_contact_value REGEXP '^[6-9][0-9]{9}$' THEN 'VALID_AS_IS'
            WHEN (LENGTH(p.digits_only) = 10 AND p.digits_only REGEXP '^[6-9][0-9]{9}$')
              OR (LENGTH(p.digits_only) = 11 AND p.digits_only REGEXP '^0[6-9][0-9]{9}$')
              OR (LENGTH(p.digits_only) = 12 AND p.digits_only REGEXP '^91[6-9][0-9]{9}$') THEN 'FIXED_FORMAT'
            WHEN LENGTH(p.digits_only) = 9 THEN 'UNFIXABLE_9_DIGIT_TRUNCATED'
            ELSE 'UNFIXABLE_INVALID_MOBILE'
        END AS mobile_status
    FROM parsed p
),
mob_counts AS (
    SELECT clean_contact_value, COUNT(DISTINCT customer_id) AS shared_customer_count
    FROM normalized
    WHERE contact_type = 'MOBILE' AND clean_contact_value IS NOT NULL
    GROUP BY clean_contact_value
)
SELECT
    n.contact_id,
    n.customer_id,
    n.contact_type,
    n.raw_contact_value,
    n.clean_contact_value,
    n.is_primary,
    n.updated_on,
    n.mobile_status,
    CASE WHEN n.contact_type = 'MOBILE' AND n.clean_contact_value IS NOT NULL THEN 1 ELSE 0 END AS is_valid_mobile,
    COALESCE(mc.shared_customer_count, 0) AS shared_customer_count,
    CASE WHEN mc.shared_customer_count >= 3 THEN 1 ELSE 0 END AS is_shared_agent_mobile
FROM normalized n
LEFT JOIN mob_counts mc ON n.clean_contact_value = mc.clean_contact_value AND n.contact_type = 'MOBILE';

CREATE INDEX idx_ccc_cust ON clean_customer_contacts (customer_id, contact_type);

DROP TABLE IF EXISTS clean_customers;
CREATE TABLE clean_customers AS
WITH name_step AS (
    SELECT
        c.*,
        CASE
            WHEN c.source_system = 'CBS-P' AND c.customer_name LIKE '%,%' THEN
                TRIM(REGEXP_REPLACE(
                    CONCAT(
                        TRIM(TRAILING '.' FROM TRIM(SUBSTRING_INDEX(c.customer_name, ',', -1))),
                        ' ',
                        TRIM(REGEXP_REPLACE(SUBSTRING_INDEX(c.customer_name, ',', 1), '^(MR\\.?|MRS\\.?|MS\\.?|DR\\.?|SHRI|SMT\\.?)\\s*', ''))
                    ),
                    '\\s+', ' '
                ))
            ELSE TRIM(REGEXP_REPLACE(c.customer_name, '\\s+', ' '))
        END AS stripped_name
    FROM customers c
),
pan_step AS (
    SELECT
        ns.*,
        REPLACE(UPPER(TRIM(ns.pan)), ' ', '') AS pan_no_spaces
    FROM name_step ns
),
best_mob AS (
    SELECT
        customer_id,
        MAX(CASE WHEN is_primary = 'Y' AND is_valid_mobile = 1 THEN clean_contact_value END) AS primary_valid_mob,
        MAX(CASE WHEN is_valid_mobile = 1 THEN clean_contact_value END) AS any_valid_mob,
        MAX(CASE WHEN is_primary = 'Y' THEN mobile_status END) AS primary_mob_status,
        MAX(CASE WHEN is_primary = 'Y' THEN raw_contact_value END) AS primary_mob_raw,
        MAX(is_shared_agent_mobile) AS has_shared_agent_mobile
    FROM clean_customer_contacts
    WHERE contact_type = 'MOBILE'
    GROUP BY customer_id
)
SELECT
    ps.customer_id,
    ps.source_system,
    ps.customer_name AS raw_customer_name,
    CAST(CASE
        WHEN ps.stripped_name REGEXP '^(M/S|M/s) ' THEN
            CONCAT('M/S ', fn_title_case(SUBSTRING(ps.stripped_name, 5)))
        ELSE fn_title_case(ps.stripped_name)
    END AS CHAR(100)) AS clean_customer_name,
    CAST(LOWER(TRIM(TRAILING '.' FROM ps.stripped_name)) AS CHAR(100)) AS match_name_key,
    ps.pan AS raw_pan,
    CAST(CASE
        WHEN ps.pan_no_spaces REGEXP '^[A-Z]{5}[0-9]{4}[A-Z]$'
             AND ps.pan_no_spaces <> 'XXXXX0000X'
             AND SUBSTRING(ps.pan_no_spaces, 4, 1) IN ('P', 'C')
        THEN ps.pan_no_spaces
        ELSE NULL
    END AS CHAR(12)) AS clean_pan,
    CASE
        WHEN ps.pan IS NULL THEN 'UNFIXABLE_NULL'
        WHEN ps.pan_no_spaces = 'XXXXX0000X' THEN 'UNFIXABLE_DUMMY_XXXXX0000X'
        WHEN ps.pan_no_spaces IN ('NA', 'PANAPPLIED') THEN CONCAT('UNFIXABLE_PLACEHOLDER_', ps.pan_no_spaces)
        WHEN LENGTH(ps.pan_no_spaces) = 9 AND ps.pan_no_spaces REGEXP '^[A-Z]{5}[0-9]{4}$' THEN 'UNFIXABLE_TRUNCATED_9_CHAR'
        WHEN ps.pan_no_spaces REGEXP '^[A-Z]{5}[0-9]{4}[A-Z]$' AND SUBSTRING(ps.pan_no_spaces, 4, 1) NOT IN ('P', 'C') THEN 'UNFIXABLE_INVALID_HOLDER_TYPE'
        WHEN BINARY ps.pan <> BINARY ps.pan_no_spaces THEN 'FIXED_FORMAT'
        WHEN ps.pan_no_spaces REGEXP '^[A-Z]{5}[0-9]{4}[A-Z]$' THEN 'VALID_AS_IS'
        ELSE 'UNFIXABLE_OTHER'
    END AS pan_status,
    CASE
        WHEN SUBSTRING(ps.pan_no_spaces, 4, 1) = 'C' OR ps.date_of_birth IS NULL THEN 1
        ELSE 0
    END AS is_company,
    fn_clean_date(ps.date_of_birth, ps.source_system) AS dob_clean,
    CASE
        WHEN ps.gender IN ('M', 'Male') THEN 'M'
        WHEN ps.gender IN ('F', 'Female') THEN 'F'
        ELSE NULL
    END AS gender_clean,
    ps.occupation,
    CASE
        WHEN ps.kyc_status IN ('VERIFIED', 'KYC DONE') THEN 'VERIFIED'
        WHEN ps.kyc_status = 'PENDING' THEN 'PENDING'
        WHEN ps.kyc_status IN ('EXPIRED', 'RE-KYC DUE') THEN 'REKYC_DUE'
        ELSE ps.kyc_status
    END AS kyc_status_clean,
    fn_clean_date(ps.created_on, ps.source_system) AS created_on_clean,
    bm.primary_mob_raw AS raw_primary_mobile,
    COALESCE(bm.primary_valid_mob, bm.any_valid_mob) AS clean_mobile,
    CASE
        WHEN bm.primary_valid_mob IS NOT NULL AND bm.primary_mob_status = 'VALID_AS_IS' THEN 'VALID_AS_IS'
        WHEN bm.primary_valid_mob IS NOT NULL THEN 'FIXED_FORMAT'
        WHEN bm.any_valid_mob IS NOT NULL THEN 'RECOVERED_FROM_SECONDARY'
        ELSE COALESCE(bm.primary_mob_status, 'UNFIXABLE_MISSING')
    END AS mobile_status,
    COALESCE(bm.has_shared_agent_mobile, 0) AS has_shared_agent_mobile
FROM pan_step ps
LEFT JOIN best_mob bm ON ps.customer_id = bm.customer_id;

ALTER TABLE clean_customers ADD PRIMARY KEY (customer_id);
CREATE INDEX idx_cc_pan ON clean_customers (clean_pan);
CREATE INDEX idx_cc_namedob ON clean_customers (match_name_key, dob_clean);


-- ----------------------------------------------------------------------------
-- 1.4 One Borrower, One Identity (Borrower Deduplication & Audit)
-- ----------------------------------------------------------------------------
-- Matching rules:
--   1. Exact valid PAN match across CBS-M and CBS-P (294 pairs).
--   2. Vendor map PAN match where MC had invalid/dummy PAN and Name+DOB+Gender match (2 pairs).
--   3. Verified Name + DOB + Gender match from legacy_id_map (92 pairs).
--   4. Unmapped Name + DOB + Gender match where PV PAN is NULL (31 pairs).
-- Refused matches:
--   - All 15 vendor legacy_id_map rows with match_basis='NAME' (different first name/DOB/PAN/gender).
--   - 1 CBS-M pair sharing Name+DOB ('suresh joshi', 1968-11-23) with two distinct valid PANs.
--   - All 31 template company-name pairs (different valid PANs or NULL PANs).
--   - Dummy PAN XXXXX0000X (4 distinct individuals).
--   - Shared agent/family mobile numbers (not used as a merge key).
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS borrower_identity_pairs;
CREATE TABLE borrower_identity_pairs AS
-- Tier 1: Exact valid PAN match
SELECT
    a.customer_id AS primary_customer_id,
    b.customer_id AS secondary_customer_id,
    'MATCHED_VALID_PAN' AS match_rule,
    CASE WHEN m.pavanpur_customer_id IS NOT NULL THEN 1 ELSE 0 END AS in_vendor_map
FROM clean_customers a
JOIN clean_customers b
  ON a.clean_pan = b.clean_pan
 AND a.customer_id < b.customer_id
LEFT JOIN legacy_id_map m
  ON m.meridian_customer_id = a.customer_id AND m.pavanpur_customer_id = b.customer_id
WHERE a.clean_pan IS NOT NULL

UNION ALL

-- Tier 2: Vendor PAN match where MC had NA / XXXXX0000X, confirmed by Name+DOB+Gender
SELECT
    m.meridian_customer_id AS primary_customer_id,
    m.pavanpur_customer_id AS secondary_customer_id,
    'MATCHED_VENDOR_PAN_CONFIRMED_NAME_DOB' AS match_rule,
    1 AS in_vendor_map
FROM legacy_id_map m
JOIN clean_customers a ON m.meridian_customer_id = a.customer_id
JOIN clean_customers b ON m.pavanpur_customer_id = b.customer_id
WHERE m.match_basis = 'PAN'
  AND (a.clean_pan IS NULL OR b.clean_pan IS NULL)
  AND a.match_name_key = b.match_name_key
  AND a.dob_clean = b.dob_clean
  AND a.gender_clean = b.gender_clean

UNION ALL

-- Tier 3 & 4: Name + DOB + Gender match where one PAN is NULL (92 in vendor map + 31 missed by vendor)
SELECT
    a.customer_id AS primary_customer_id,
    b.customer_id AS secondary_customer_id,
    CASE
        WHEN m.pavanpur_customer_id IS NOT NULL THEN 'MATCHED_VENDOR_NAME_DOB'
        ELSE 'MATCHED_RECOVERED_NAME_DOB_GENDER'
    END AS match_rule,
    CASE WHEN m.pavanpur_customer_id IS NOT NULL THEN 1 ELSE 0 END AS in_vendor_map
FROM clean_customers a
JOIN clean_customers b
  ON a.match_name_key = b.match_name_key
 AND a.dob_clean = b.dob_clean
 AND a.gender_clean = b.gender_clean
 AND a.customer_id < b.customer_id
LEFT JOIN legacy_id_map m
  ON m.meridian_customer_id = a.customer_id AND m.pavanpur_customer_id = b.customer_id
WHERE a.dob_clean IS NOT NULL
  AND (a.clean_pan IS NULL OR b.clean_pan IS NULL)
  AND NOT EXISTS (
      SELECT 1 FROM legacy_id_map m2
      WHERE m2.meridian_customer_id = a.customer_id
        AND m2.pavanpur_customer_id = b.customer_id
        AND m2.match_basis = 'PAN'
  );

-- Audit table for refused candidate matches
DROP TABLE IF EXISTS borrower_identity_refusals;
CREATE TABLE borrower_identity_refusals AS
SELECT
    m.meridian_customer_id AS customer_id_1,
    m.pavanpur_customer_id AS customer_id_2,
    'REFUSED_VENDOR_NAME_ONLY' AS refusal_reason,
    CONCAT('Vendor matched on NAME only; actual records differ in first name, DOB (',
           IFNULL(a.dob_clean, 'NULL'), ' vs ', IFNULL(b.dob_clean, 'NULL'),
           '), PAN (', IFNULL(a.clean_pan, 'NULL'), ' vs ', IFNULL(b.clean_pan, 'NULL'),
           '), and/or gender') AS evidence
FROM legacy_id_map m
JOIN clean_customers a ON m.meridian_customer_id = a.customer_id
JOIN clean_customers b ON m.pavanpur_customer_id = b.customer_id
WHERE m.match_basis = 'NAME'

UNION ALL

SELECT
    a.customer_id,
    b.customer_id,
    'REFUSED_DIFFERENT_VALID_PANS' AS refusal_reason,
    CONCAT('Same Name+DOB (', a.clean_customer_name, ', ', a.dob_clean,
           ') but distinct valid PANs: ', a.clean_pan, ' vs ', b.clean_pan) AS evidence
FROM clean_customers a
JOIN clean_customers b
  ON a.match_name_key = b.match_name_key
 AND a.dob_clean = b.dob_clean
 AND a.customer_id < b.customer_id
WHERE a.clean_pan IS NOT NULL
  AND b.clean_pan IS NOT NULL
  AND a.clean_pan <> b.clean_pan

UNION ALL

SELECT
    a.customer_id,
    b.customer_id,
    'REFUSED_DUMMY_PAN_XXXXX0000X' AS refusal_reason,
    CONCAT('Shared placeholder PAN XXXXX0000X across distinct borrowers: ',
           a.clean_customer_name, ' vs ', b.clean_customer_name) AS evidence
FROM clean_customers a
JOIN clean_customers b
  ON a.raw_pan = 'XXXXX0000X' AND b.raw_pan = 'XXXXX0000X' AND a.customer_id < b.customer_id;

-- Map every customer_id -> canonical borrower_id (419 secondary IDs collapse into primary IDs)
DROP TABLE IF EXISTS borrower_identity_map;
CREATE TABLE borrower_identity_map AS
WITH resolved AS (
    SELECT
        c.customer_id,
        COALESCE(p.primary_customer_id, c.customer_id) AS canonical_customer_id,
        COALESCE(p.match_rule, 'UNIQUE_SINGLE_RECORD') AS match_rule,
        COALESCE(p.in_vendor_map, 0) AS in_vendor_map
    FROM clean_customers c
    LEFT JOIN borrower_identity_pairs p
      ON c.customer_id = p.secondary_customer_id
),
borrower_nums AS (
    SELECT
        canonical_customer_id,
        CONCAT('BRW', LPAD(DENSE_RANK() OVER (ORDER BY canonical_customer_id), 5, '0')) AS borrower_id
    FROM (SELECT DISTINCT canonical_customer_id FROM resolved) d
)
SELECT
    r.customer_id,
    bn.borrower_id,
    r.canonical_customer_id,
    c_canon.source_system AS canonical_source_system,
    c_canon.clean_customer_name AS borrower_name,
    COALESCE(c_canon.clean_pan, c_sec.clean_pan) AS borrower_pan,
    c_canon.dob_clean AS borrower_dob,
    c_canon.gender_clean AS borrower_gender,
    c_canon.is_company,
    COALESCE(c_canon.clean_mobile, c_sec.clean_mobile) AS borrower_mobile,
    r.match_rule,
    r.in_vendor_map
FROM resolved r
JOIN borrower_nums bn ON r.canonical_customer_id = bn.canonical_customer_id
JOIN clean_customers c_canon ON r.canonical_customer_id = c_canon.customer_id
LEFT JOIN clean_customers c_sec
  ON r.customer_id = c_sec.customer_id AND r.customer_id <> r.canonical_customer_id;

ALTER TABLE borrower_identity_map ADD PRIMARY KEY (customer_id);
CREATE INDEX idx_bim_borrower ON borrower_identity_map (borrower_id);


-- ----------------------------------------------------------------------------
-- 1.7A Clean Disbursements & Collateral
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS clean_disbursements;
CREATE TABLE clean_disbursements AS
SELECT
    disbursement_id,
    loan_id,
    tranche_no,
    disbursement_date AS raw_disbursement_date,
    fn_clean_date(disbursement_date, CASE WHEN loan_id LIKE 'PUC%' THEN 'CBS-P' ELSE 'CBS-M' END) AS disbursement_date_clean,
    amount AS raw_amount,
    fn_clean_amount(amount) AS amount_clean,
    payment_mode
FROM disbursements;

ALTER TABLE clean_disbursements ADD PRIMARY KEY (disbursement_id);
CREATE INDEX idx_cd_loan ON clean_disbursements (loan_id);

DROP TABLE IF EXISTS clean_collateral;
CREATE TABLE clean_collateral AS
SELECT
    collateral_id,
    loan_id,
    collateral_type,
    description,
    gold_weight_grams,
    valuation_amount AS raw_valuation_amount,
    fn_clean_amount(valuation_amount) AS valuation_amount_clean,
    valuation_date AS raw_valuation_date,
    fn_clean_date(valuation_date, CASE WHEN loan_id LIKE 'PUC%' THEN 'CBS-P' ELSE 'CBS-M' END) AS valuation_date_clean
FROM collateral;

ALTER TABLE clean_collateral ADD PRIMARY KEY (collateral_id);
CREATE INDEX idx_ccoll_loan ON clean_collateral (loan_id);


-- ----------------------------------------------------------------------------
-- 1.5, 1.6, 1.7B, 1.8 Clean Loan Accounts + Lending Rule Breach Flags
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS clean_loan_accounts;
CREATE TABLE clean_loan_accounts AS
WITH ranked_loans AS (
    SELECT
        l.*,
        ROW_NUMBER() OVER (PARTITION BY l.loan_id ORDER BY l.load_timestamp DESC, l.record_id DESC) AS rn
    FROM loan_accounts l
),
dedup_loans AS (
    SELECT
        loan_id,
        source_system,
        load_batch,
        load_timestamp,
        customer_id,
        LPAD(branch_code, 4, '0') AS orig_branch_code,
        CASE
            WHEN product IN ('HL','Home Loan','HOME LN','HOUSING LOAN') THEN 'HL'
            WHEN product IN ('LAP','Loan Against Property','MORTGAGE LOAN') THEN 'LAP'
            WHEN product IN ('VL','Vehicle Loan','VEHICLE','2W/4W LOAN') THEN 'VL'
            WHEN product IN ('PL','Personal Loan','PERS LOAN','PERSONAL') THEN 'PL'
            WHEN product IN ('GL','Gold Loan','GOLD','JEWEL LOAN') THEN 'GL'
            WHEN product IN ('MSME','MSME TL','BUSINESS LOAN') THEN 'MSME'
        END AS product_code,
        sourcing_channel,
        sanctioning_officer_id,
        fn_clean_date(sanction_date, source_system) AS sanction_date_clean,
        fn_clean_amount(sanction_amount) AS sanction_amount_clean,
        CAST(TRIM(REPLACE(interest_rate, '%', '')) AS DECIMAL(10,6)) AS rate_raw_num,
        CASE
            WHEN tenure LIKE '%Y%' THEN CAST(TRIM(REPLACE(tenure, 'Y', '')) AS UNSIGNED) * 12
            ELSE CAST(TRIM(REPLACE(tenure, 'M', '')) AS UNSIGNED)
        END AS tenure_months,
        fn_clean_amount(emi_amount) AS emi_amount_raw_num,
        fn_clean_date(first_emi_date, source_system) AS first_emi_date_clean,
        fn_clean_amount(outstanding_principal) AS outstanding_principal_clean,
        cbs_asset_class,
        'LOAN_ACCOUNTS_DEDUP' AS record_source
    FROM ranked_loans
    WHERE rn = 1

    UNION ALL

    -- Recover the 2 active loans present in cbs_extract_oct2026 & schedules but omitted from loan_accounts.csv
    SELECT
        c.loan_id,
        'CBS-M' AS source_system,
        'RECOVERED' AS load_batch,
        CAST(CONCAT(c.extract_date, ' 23:59:59') AS DATETIME) AS load_timestamp,
        f.customer_id,
        LPAD(c.branch_code, 4, '0') AS orig_branch_code,
        c.product_code,
        NULL AS sourcing_channel,
        NULL AS sanctioning_officer_id,
        (SELECT MIN(cd.disbursement_date_clean) FROM clean_disbursements cd WHERE cd.loan_id = c.loan_id) AS sanction_date_clean,
        (SELECT SUM(cd.amount_clean) FROM clean_disbursements cd WHERE cd.loan_id = c.loan_id) AS sanction_amount_clean,
        ROUND((SELECT e.interest_component FROM emi_schedule e WHERE e.loan_id = c.loan_id AND e.instalment_no = 1) * 1200.0
              / (SELECT SUM(cd.amount_clean) FROM clean_disbursements cd WHERE cd.loan_id = c.loan_id), 2) AS rate_raw_num,
        ROUND(
            LOG(c.emi_amount / (c.emi_amount - (SELECT e.interest_component FROM emi_schedule e WHERE e.loan_id = c.loan_id AND e.instalment_no = 1)))
            / LOG(1 + (ROUND((SELECT e.interest_component FROM emi_schedule e WHERE e.loan_id = c.loan_id AND e.instalment_no = 1) * 1200.0
              / (SELECT SUM(cd.amount_clean) FROM clean_disbursements cd WHERE cd.loan_id = c.loan_id), 2) / 1200.0))
        , 0) AS tenure_months,
        c.emi_amount AS emi_amount_raw_num,
        (SELECT e.due_date FROM emi_schedule e WHERE e.loan_id = c.loan_id AND e.instalment_no = 1) AS first_emi_date_clean,
        c.outstanding_principal AS outstanding_principal_clean,
        c.cbs_asset_class,
        'RECOVERED_FROM_CBS_EXTRACT' AS record_source
    FROM cbs_extract_oct2026 c
    JOIN finance_npa_oct2026 f ON c.loan_id = f.loan_id
    LEFT JOIN loan_accounts la ON c.loan_id = la.loan_id
    WHERE la.loan_id IS NULL
),
disb_agg AS (
    SELECT
        loan_id,
        COUNT(*) AS disbursement_count,
        MIN(disbursement_date_clean) AS first_disb_date,
        MAX(disbursement_date_clean) AS last_disb_date,
        SUM(amount_clean) AS total_disbursed
    FROM clean_disbursements
    GROUP BY loan_id
),
coll_agg AS (
    SELECT
        loan_id,
        COUNT(*) AS collateral_count,
        MAX(collateral_type) AS collateral_type,
        SUM(gold_weight_grams) AS gold_weight_grams,
        SUM(valuation_amount_clean) AS total_valuation_amount
    FROM clean_collateral
    GROUP BY loan_id
),
enriched AS (
    SELECT
        dl.loan_id,
        dl.source_system,
        dl.load_batch,
        dl.load_timestamp,
        dl.record_source,
        dl.customer_id,
        bim.borrower_id,
        bim.borrower_name,
        bim.borrower_dob,
        bim.is_company,
        -- Branch resolution (must match source_system + padded code, then follow merged_into_ifsc if Closed)
        b_orig.ifsc AS orig_branch_ifsc,
        dl.orig_branch_code,
        b_orig.branch_status AS orig_branch_status,
        COALESCE(b_curr.ifsc, b_orig.ifsc) AS current_branch_ifsc,
        COALESCE(b_curr.branch_code, b_orig.branch_code) AS current_branch_code,
        COALESCE(b_curr.branch_name, b_orig.branch_name) AS current_branch_name,
        COALESCE(b_curr.region_id, b_orig.region_id) AS region_id,
        CASE WHEN b_orig.branch_status = 'Closed' THEN 1 ELSE 0 END AS branch_transferred_flag,
        dl.product_code,
        p.secured_flag,
        dl.sourcing_channel,
        dl.sanctioning_officer_id,
        dl.sanction_date_clean,
        dl.sanction_amount_clean,
        CASE WHEN dl.rate_raw_num < 1 THEN ROUND(dl.rate_raw_num * 100, 2) ELSE ROUND(dl.rate_raw_num, 2) END AS stated_interest_rate,
        CASE WHEN dl.rate_raw_num < 1 THEN 1 ELSE 0 END AS rate_was_decimal_flag,
        CASE WHEN dl.source_system = 'CBS-P' AND dl.product_code = 'PL' THEN 'FLAT' ELSE 'REDUCING' END AS rate_type,
        CASE
            WHEN dl.source_system = 'CBS-P' AND dl.product_code = 'PL'
            THEN ROUND(e1.interest_component * 1200.0 / da.total_disbursed, 2)
            WHEN dl.rate_raw_num < 1 THEN ROUND(dl.rate_raw_num * 100, 2)
            ELSE ROUND(dl.rate_raw_num, 2)
        END AS effective_annual_rate,
        dl.tenure_months,
        dl.emi_amount_raw_num AS emi_amount_raw,
        -- Clean EMI: use cbs_extract_oct2026 / emi_schedule when loan_accounts had a typo
        COALESCE(cbs.emi_amount, e1.emi_due, dl.emi_amount_raw_num) AS emi_amount_clean,
        e1.emi_due AS schedule_emi_due,
        dl.first_emi_date_clean,
        DATE_ADD(dl.first_emi_date_clean, INTERVAL dl.tenure_months - 1 MONTH) AS loan_end_date,
        dl.outstanding_principal_clean,
        dl.cbs_asset_class,
        da.disbursement_count,
        da.first_disb_date,
        da.last_disb_date,
        da.total_disbursed,
        COALESCE(ca.collateral_count, 0) AS collateral_count,
        ca.collateral_type,
        ca.gold_weight_grams,
        ca.total_valuation_amount,
        CASE WHEN p.secured_flag = 'Y' AND COALESCE(ca.collateral_count, 0) = 0 THEN 1 ELSE 0 END AS missing_collateral_flag,
        -- Expected reducing-balance EMI on sanction_amount and on total_disbursed (using stated % rate)
        ROUND(dl.sanction_amount_clean
              * ((CASE WHEN dl.rate_raw_num < 1 THEN dl.rate_raw_num * 100 ELSE dl.rate_raw_num END) / 1200.0)
              * POW(1 + (CASE WHEN dl.rate_raw_num < 1 THEN dl.rate_raw_num * 100 ELSE dl.rate_raw_num END) / 1200.0, dl.tenure_months)
              / (POW(1 + (CASE WHEN dl.rate_raw_num < 1 THEN dl.rate_raw_num * 100 ELSE dl.rate_raw_num END) / 1200.0, dl.tenure_months) - 1), 0) AS calc_emi_on_sanc,
        ROUND(da.total_disbursed
              * ((CASE WHEN dl.rate_raw_num < 1 THEN dl.rate_raw_num * 100 ELSE dl.rate_raw_num END) / 1200.0)
              * POW(1 + (CASE WHEN dl.rate_raw_num < 1 THEN dl.rate_raw_num * 100 ELSE dl.rate_raw_num END) / 1200.0, dl.tenure_months)
              / (POW(1 + (CASE WHEN dl.rate_raw_num < 1 THEN dl.rate_raw_num * 100 ELSE dl.rate_raw_num END) / 1200.0, dl.tenure_months) - 1), 0) AS calc_emi_on_disb,
        ROUND(dl.sanction_amount_clean
              * (1 + ((CASE WHEN dl.rate_raw_num < 1 THEN dl.rate_raw_num * 100 ELSE dl.rate_raw_num END) / 100.0) * (dl.tenure_months / 12.0))
              / dl.tenure_months, 0) AS calc_emi_flat
    FROM dedup_loans dl
    JOIN borrower_identity_map bim ON dl.customer_id = bim.customer_id
    JOIN branches b_orig ON b_orig.source_system = dl.source_system AND b_orig.branch_code = dl.orig_branch_code
    LEFT JOIN branches b_curr ON b_orig.merged_into_ifsc = b_curr.ifsc
    JOIN products p ON dl.product_code = p.product_code
    LEFT JOIN cbs_extract_oct2026 cbs ON dl.loan_id = cbs.loan_id
    LEFT JOIN emi_schedule e1 ON dl.loan_id = e1.loan_id AND e1.instalment_no = 1
    LEFT JOIN disb_agg da ON dl.loan_id = da.loan_id
    LEFT JOIN coll_agg ca ON dl.loan_id = ca.loan_id
)
SELECT
    e.*,
    CASE
        WHEN e.record_source = 'RECOVERED_FROM_CBS_EXTRACT' THEN 'RECOVERED_MATCHES_SCHEDULE'
        WHEN ABS(e.emi_amount_raw - e.calc_emi_on_sanc) <= 2 AND e.rate_was_decimal_flag = 0 THEN 'OK_MATCHES_SANCTION_AMOUNT'
        WHEN ABS(e.emi_amount_raw - e.calc_emi_on_disb) <= 2 AND e.rate_was_decimal_flag = 0 THEN 'OK_PARTIAL_DISBURSAL_HL'
        WHEN e.rate_was_decimal_flag = 1 AND ABS(e.emi_amount_raw - e.calc_emi_on_sanc) <= 2 THEN 'FIXED_DECIMAL_RATE_FORMAT'
        WHEN e.rate_was_decimal_flag = 1 AND ABS(e.emi_amount_raw - e.calc_emi_on_disb) <= 2 THEN 'FIXED_DECIMAL_RATE_AND_PARTIAL_DISB'
        WHEN e.rate_type = 'FLAT' AND ABS(e.emi_amount_raw - e.calc_emi_flat) <= 2 THEN 'FLAT_RATE_QUOTED_CBS_P_PL'
        WHEN ABS(e.emi_amount_raw - e.emi_amount_clean) > 2 AND (ABS(e.emi_amount_clean - e.calc_emi_on_sanc) <= 2 OR ABS(e.emi_amount_clean - e.calc_emi_on_disb) <= 2) THEN 'FIXED_EMI_TYPO_FROM_CBS_AND_SCHEDULE'
        ELSE 'UNEXPLAINED_MISMATCH'
    END AS emi_diagnosis,
    -- Question 1.8 Lending rule breach flags (flag only; do not delete)
    CASE
        WHEN e.borrower_dob IS NOT NULL
         AND e.loan_end_date > DATE_ADD(e.borrower_dob, INTERVAL 70 YEAR)
        THEN 1 ELSE 0
    END AS breach_age_gt_70,
    CASE
        WHEN e.total_disbursed > e.sanction_amount_clean
        THEN 1 ELSE 0
    END AS breach_over_disbursed,
    CASE
        WHEN e.first_emi_date_clean < e.first_disb_date
        THEN 1 ELSE 0
    END AS breach_first_emi_before_disb,
    CASE
        WHEN e.product_code = 'GL' AND (
            (e.sanction_amount_clean <= 250000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.85)
         OR (e.sanction_amount_clean > 250000 AND e.sanction_amount_clean <= 500000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.80)
         OR (e.sanction_amount_clean > 500000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.75)
        )
        THEN 1 ELSE 0
    END AS breach_gold_ltv,
    CASE
        WHEN (e.borrower_dob IS NOT NULL AND e.loan_end_date > DATE_ADD(e.borrower_dob, INTERVAL 70 YEAR))
          OR (e.total_disbursed > e.sanction_amount_clean)
          OR (e.first_emi_date_clean < e.first_disb_date)
          OR (e.product_code = 'GL' AND (
                (e.sanction_amount_clean <= 250000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.85)
             OR (e.sanction_amount_clean > 250000 AND e.sanction_amount_clean <= 500000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.80)
             OR (e.sanction_amount_clean > 500000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.75)
             ))
        THEN 1 ELSE 0
    END AS any_breach_flag,
    NULLIF(TRIM(BOTH '; ' FROM CONCAT_WS('; ',
        CASE WHEN e.borrower_dob IS NOT NULL AND e.loan_end_date > DATE_ADD(e.borrower_dob, INTERVAL 70 YEAR) THEN 'AGE_OVER_70_AT_MATURITY' END,
        CASE WHEN e.total_disbursed > e.sanction_amount_clean THEN 'OVER_DISBURSED_GT_SANCTION' END,
        CASE WHEN e.first_emi_date_clean < e.first_disb_date THEN 'FIRST_EMI_BEFORE_DISBURSEMENT' END,
        CASE WHEN e.product_code = 'GL' AND (
                (e.sanction_amount_clean <= 250000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.85)
             OR (e.sanction_amount_clean > 250000 AND e.sanction_amount_clean <= 500000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.80)
             OR (e.sanction_amount_clean > 500000 AND (e.sanction_amount_clean / e.total_valuation_amount) > 0.75)
             ) THEN 'GOLD_LTV_BREACH' END
    )), '') AS breach_reasons
FROM enriched e;

ALTER TABLE clean_loan_accounts ADD PRIMARY KEY (loan_id);
CREATE INDEX idx_cla_borrower ON clean_loan_accounts (borrower_id);
CREATE INDEX idx_cla_branch ON clean_loan_accounts (current_branch_ifsc);
CREATE INDEX idx_cla_prod ON clean_loan_accounts (product_code);


-- ----------------------------------------------------------------------------
-- 1.9 Data Quality Log (Every Problem Found, Rule Applied, Rows & Rupees)
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS data_quality_log;
CREATE TABLE data_quality_log (
    dq_id            INT AUTO_INCREMENT PRIMARY KEY,
    stage_ref        VARCHAR(10)   NOT NULL,
    table_name       VARCHAR(40)   NOT NULL,
    source_system    VARCHAR(20)   NOT NULL,
    issue_category   VARCHAR(60)   NOT NULL,
    issue_detail     VARCHAR(255)  NOT NULL,
    rule_applied     VARCHAR(255)  NOT NULL,
    rows_affected    INT           NOT NULL,
    rupees_involved  DECIMAL(18,2) NULL
) ENGINE=InnoDB;

INSERT INTO data_quality_log (stage_ref, table_name, source_system, issue_category, issue_detail, rule_applied, rows_affected, rupees_involved)
-- Q1.1 Manifest & Warehouse
SELECT 'Q1.1', 'loan_accounts', 'CBS-M / CBS-P', 'Manifest vs CSV row count excess',
       'loan_accounts.csv has 8,366 rows vs manifest expected_rows 8,266 (+100 net): 64 exact B03 duplicates, 38 B07 late updates, and 2 active loans omitted',
       'Deduplicate on loan_id keeping latest load_timestamp/record_id (removing 102 duplicate rows) and recover 2 omitted loans from cbs_extract_oct2026',
       102,
       (SELECT SUM(fn_clean_amount(outstanding_principal)) FROM loan_accounts) - (SELECT SUM(outstanding_principal) FROM cbs_extract_oct2026)
UNION ALL
SELECT 'Q1.1', 'loan_accounts', 'CBS-M', 'Active loans omitted from extract',
       '2 active loans (MCL0105074, MCL0105200) present in cbs_extract_oct2026, schedules, disbursements, and NPA reports were missing from loan_accounts.csv',
       'Recovered both loans from cbs_extract_oct2026 + finance_npa_oct2026 + disbursements + emi_schedule and flagged record_source = RECOVERED_FROM_CBS_EXTRACT',
       2,
       (SELECT SUM(c.outstanding_principal) FROM cbs_extract_oct2026 c LEFT JOIN loan_accounts l ON c.loan_id = l.loan_id WHERE l.loan_id IS NULL)
UNION ALL
SELECT 'Q1.1', 'dw_snapshot_oct2026', 'DWH', 'Incomplete DW load: missing CBS loans',
       '37 CBS-P (PUC) standard loans in cbs_extract_oct2026 are missing from dw_snapshot_oct2026',
       'Flagged DW snapshot as incomplete/unreliable; downstream analysis uses cbs_extract_oct2026 & clean_loan_accounts instead of DWH',
       (SELECT COUNT(*) FROM stage1_warehouse_audit WHERE discrepancy_type = '1_MISSING_FROM_DW'),
       (SELECT SUM(cbs_outstanding) FROM stage1_warehouse_audit WHERE discrepancy_type = '1_MISSING_FROM_DW')
UNION ALL
SELECT 'Q1.1', 'dw_snapshot_oct2026', 'DWH', 'Stale/extra loans in DW',
       '6 loans present in dw_snapshot_oct2026 do not exist in cbs_extract_oct2026 (closed/removed before month-end)',
       'Flagged in stage1_warehouse_audit; excluded from active October loan book',
       (SELECT COUNT(*) FROM stage1_warehouse_audit WHERE discrepancy_type = '2_EXTRA_IN_DW_NOT_IN_CBS'),
       (SELECT SUM(dw_outstanding) FROM stage1_warehouse_audit WHERE discrepancy_type = '2_EXTRA_IN_DW_NOT_IN_CBS')
UNION ALL
SELECT 'Q1.1', 'dw_snapshot_oct2026', 'DWH', 'Stale balances & asset classes in DW',
       '41 matched loans in dw_snapshot_oct2026 disagree with cbs_extract_oct2026 (29 outstanding_principal diffs, 12 NPA classified as STD in DW)',
       'Flagged in stage1_warehouse_audit; use CBS-M / clean_loan_accounts as authoritative source',
       (SELECT COUNT(*) FROM stage1_warehouse_audit WHERE discrepancy_type = '3_VALUE_MISMATCH_IN_DW'),
       (SELECT SUM(ABS(net_cbs_minus_dw)) FROM stage1_warehouse_audit WHERE discrepancy_type = '3_VALUE_MISMATCH_IN_DW')

-- Q1.3 Customer records
UNION ALL
SELECT 'Q1.3', 'customers', 'CBS-M / CBS-P', 'Dirty customer name formatting',
       'CBS-P names in uppercase LAST, FIRST with titles (MR./MRS./SMT.) and trailing dots; CBS-M mixed case/double spaces',
       'Removed titles/trailing dots, reordered LAST, FIRST to First Last, collapsed spaces, and applied Title Case',
       (SELECT COUNT(*) FROM clean_customers WHERE BINARY raw_customer_name <> BINARY clean_customer_name),
       NULL
UNION ALL
SELECT 'Q1.3', 'customers', 'CBS-P', 'Fixable PAN format (spaces/lowercase)',
       'PANs with embedded spaces or lowercase characters (e.g., VFGPF 1009 J, uwppb4121p)',
       'Stripped spaces and converted to uppercase; validated against ^[A-Z]{5}[0-9]{4}[A-Z]$',
       (SELECT COUNT(*) FROM clean_customers WHERE pan_status = 'FIXED_FORMAT'),
       NULL
UNION ALL
SELECT 'Q1.3', 'customers', 'CBS-M / CBS-P', 'Unfixable missing or invalid PAN',
       '326 NULL (CBS-P), 8 truncated 9-char (CBS-M), 6 NA (CBS-M), 6 PANAPPLIED (CBS-M), 4 dummy XXXXX0000X (CBS-M)',
       'Set clean_pan = NULL and retained explicit pan_status reason; 2 CBS-M records recovered borrower PAN from matched CBS-P profile',
       (SELECT COUNT(*) FROM clean_customers WHERE clean_pan IS NULL),
       NULL
UNION ALL
SELECT 'Q1.3', 'customers', 'CBS-P', 'Non-standard DOB, gender, KYC, created_on',
       'CBS-P uses DD/MM/YYYY dates, Male/Female genders, and KYC DONE/RE-KYC DUE labels',
       'Normalized dates to DATE, genders to M/F, and KYC statuses to VERIFIED/PENDING/REKYC_DUE',
       (SELECT COUNT(*) FROM customers WHERE source_system = 'CBS-P'),
       NULL
UNION ALL
SELECT 'Q1.3', 'customer_contacts', 'CBS-P', 'Fixable mobile formatting (+91, 0, spaces)',
       '2,188 CBS-P mobile rows contain +91-, spaces, hyphens, or leading 0',
       'Stripped non-digits and leading 0 (11-digit) or 91 (12-digit); validated ^[6-9][0-9]{9}$',
       (SELECT COUNT(*) FROM clean_customer_contacts WHERE contact_type = 'MOBILE' AND mobile_status = 'FIXED_FORMAT'),
       NULL
UNION ALL
SELECT 'Q1.3', 'customer_contacts', 'CBS-M / CBS-P', 'Unfixable 9-digit truncated mobiles',
       '30 mobile rows (20 CBS-M, 10 CBS-P) have only 9 digits; 22 customers have no valid mobile at all',
       'Set clean_contact_value = NULL and flagged UNFIXABLE_9_DIGIT_TRUNCATED; used valid secondary mobile where available (8 customers)',
       (SELECT COUNT(*) FROM clean_customer_contacts WHERE contact_type = 'MOBILE' AND mobile_status = 'UNFIXABLE_9_DIGIT_TRUNCATED'),
       NULL
UNION ALL
SELECT 'Q1.3', 'customer_contacts', 'CBS-M', 'Shared agent/DSA mobile numbers',
       '3 mobile numbers (7572247436, 7883001001, 8844709350) are shared across 7-8 unrelated borrowers in Branch 1013',
       'Flagged is_shared_agent_mobile = 1; excluded mobile numbers from identity matching',
       (SELECT COUNT(*) FROM clean_customer_contacts WHERE is_shared_agent_mobile = 1),
       NULL

-- Q1.4 Identity Resolution
UNION ALL
SELECT 'Q1.4', 'legacy_id_map', 'VENDOR', 'False vendor NAME-only matches refused',
       '15 vendor matches with match_basis = NAME point to completely different people (different first name, DOB, PAN, gender)',
       'Refused all 15 matches and logged in borrower_identity_refusals',
       15,
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE customer_id IN (SELECT customer_id_2 FROM borrower_identity_refusals WHERE refusal_reason = 'REFUSED_VENDOR_NAME_ONLY'))
UNION ALL
SELECT 'Q1.4', 'customers', 'CBS-M / CBS-P', 'Cross-bank duplicate borrowers missed by vendor',
       '109 valid cross-bank duplicate pairs (78 exact PAN + 31 Name+DOB+Gender with NULL PAN) were missed by legacy_id_map',
       'Merged all 419 true duplicate pairs (310 vendor-confirmed + 109 recovered) into 7,226 canonical borrower_ids',
       (SELECT COUNT(*) FROM borrower_identity_pairs WHERE in_vendor_map = 0),
       (SELECT SUM(cla.outstanding_principal_clean) FROM clean_loan_accounts cla JOIN borrower_identity_pairs bip ON cla.customer_id = bip.secondary_customer_id WHERE bip.in_vendor_map = 0)

-- Q1.5 & Q1.6 Loan formatting, EMI & Rates
UNION ALL
SELECT 'Q1.5', 'loan_accounts', 'CBS-M / CBS-P', 'Mixed date formats & Excel serial dates',
       'CBS-P uses DD/MM/YYYY, DD-Mon-YYYY, and Excel serials; CBS-M uses ISO, MM/DD/YYYY (815), and Excel serials',
       'Converted all sanction_date and first_emi_date values to ISO DATE using source-aware parsing',
       (SELECT COUNT(*) FROM loan_accounts WHERE sanction_date NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' OR first_emi_date NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
       NULL
UNION ALL
SELECT 'Q1.5', 'loan_accounts', 'CBS-P', 'Dirty text in amounts, rates, tenures, products',
       'Amounts formatted with ₹, commas, and L (lakhs); rates with %; tenures in Y/M; 19 unstandardized product names',
       'Parsed amounts to DECIMAL(14,2), tenures to integer months, and mapped product names to 6 standard codes',
       (SELECT COUNT(*) FROM loan_accounts WHERE source_system = 'CBS-P'),
       NULL
UNION ALL
SELECT 'Q1.6', 'loan_accounts', 'CBS-P', 'Interest rate stored as decimal (< 1)',
       '519 CBS-P non-PL loans stored annual rate as a decimal fraction (e.g., 0.12 instead of 12.00%)',
       'Multiplied stated_interest_rate by 100; EMI math matches emi_schedule once scaled',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE rate_was_decimal_flag = 1),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE rate_was_decimal_flag = 1)
UNION ALL
SELECT 'Q1.6', 'loan_accounts', 'CBS-P', 'Personal loans quoted at flat interest rate',
       'All 967 CBS-P PL loans quote flat annual rates (8.5-11.5%) while EMI & schedule amortize at ~16-20% effective reducing rate',
       'Flagged rate_type = FLAT and computed effective_annual_rate from emi_schedule month-1 interest',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE rate_type = 'FLAT'),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE rate_type = 'FLAT')
UNION ALL
SELECT 'Q1.6', 'loan_accounts', 'CBS-M', 'EMI amount digit-transposition typos',
       '20 CBS-M loans have transposed digits in loan_accounts.emi_amount vs cbs_extract_oct2026 & emi_schedule',
       'Replaced emi_amount_clean with authoritative value from cbs_extract_oct2026 / emi_schedule',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE emi_diagnosis = 'FIXED_EMI_TYPO_FROM_CBS_AND_SCHEDULE'),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE emi_diagnosis = 'FIXED_EMI_TYPO_FROM_CBS_AND_SCHEDULE')

-- Q1.7 Branches, Disbursements, Collateral
UNION ALL
SELECT 'Q1.7', 'loan_accounts', 'CBS-P', 'Truncated 3-digit branch codes & colliding codes',
       '45 CBS-P loans had 3-digit branch codes (101-115 instead of 0101-0115); codes 1007/1012/1019 exist in BOTH CBS-M and CBS-P',
       'Left-padded branch_code to 4 digits and joined branches on (source_system, branch_code) before resolving IFSC',
       (SELECT COUNT(*) FROM loan_accounts WHERE source_system = 'CBS-P' AND LENGTH(branch_code) = 3),
       NULL
UNION ALL
SELECT 'Q1.7', 'loan_accounts', 'CBS-M / CBS-P', 'Loans still tagged to 7 closed branches',
       'Loans sit under closed branches (1027-1029, 0113-0115, 1019) that merged into active branches',
       'Mapped current_branch_ifsc via branches.merged_into_ifsc while retaining orig_branch_ifsc',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE branch_transferred_flag = 1),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE branch_transferred_flag = 1)
UNION ALL
SELECT 'Q1.7', 'loan_accounts', 'CBS-M / CBS-P', 'Missing sanctioning_officer_id',
       '114 active loans (112 in deduplicated loan_accounts + 2 recovered) have NULL sanctioning_officer_id',
       'Retained NULL and flagged for governance audit; cannot assign officer delegation check without officer ID',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE sanctioning_officer_id IS NULL),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE sanctioning_officer_id IS NULL)
UNION ALL
SELECT 'Q1.7', 'disbursements', 'CBS-P', 'Dirty disbursement dates & rupee amounts',
       '3,224 CBS-P disbursement rows have DD/MM/YYYY dates and 2,401 have ₹/comma/L lakh formatted amounts',
       'Standardized into clean_disbursements (DATE and DECIMAL(14,2))',
       (SELECT COUNT(*) FROM disbursements WHERE disbursement_date NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' OR amount NOT REGEXP '^[0-9]+(\\.[0-9]+)?$'),
       (SELECT SUM(amount_clean) FROM clean_disbursements WHERE raw_amount NOT REGEXP '^[0-9]+(\\.[0-9]+)?$')
UNION ALL
SELECT 'Q1.7', 'collateral', 'CBS-P / CBS-M', 'Dirty collateral formats & missing MSME security',
       '1,682 CBS-P collateral rows have DD/MM/YYYY dates & ₹/comma/L amounts; 152 secured MSME loans have no collateral record',
       'Standardized into clean_collateral and flagged missing_collateral_flag = 1 on the 152 MSME loans',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE missing_collateral_flag = 1),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE missing_collateral_flag = 1)

-- Q1.8 Lending Rule Breaches
UNION ALL
SELECT 'Q1.8', 'clean_loan_accounts', 'CBS-M / CBS-P', 'Breach: Borrower older than 70 at loan maturity',
       'Loan maturity date (last EMI) falls after the borrower turns 70 years old',
       'Flagged breach_age_gt_70 = 1 (retained in loan book, not deleted)',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE breach_age_gt_70 = 1),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE breach_age_gt_70 = 1)
UNION ALL
SELECT 'Q1.8', 'clean_loan_accounts', 'CBS-M / CBS-P', 'Breach: Total paid out exceeds sanctioned amount',
       'Sum of disbursement tranches exceeds sanction_amount_clean',
       'Flagged breach_over_disbursed = 1 (retained in loan book, not deleted)',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE breach_over_disbursed = 1),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE breach_over_disbursed = 1)
UNION ALL
SELECT 'Q1.8', 'clean_loan_accounts', 'CBS-M / CBS-P', 'Breach: First EMI due before first payout',
       'first_emi_date_clean precedes first_disb_date',
       'Flagged breach_first_emi_before_disb = 1 (retained in loan book, not deleted)',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE breach_first_emi_before_disb = 1),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE breach_first_emi_before_disb = 1)
UNION ALL
SELECT 'Q1.8', 'clean_loan_accounts', 'CBS-M / CBS-P', 'Breach: Gold loan exceeds RBI LTV ceiling',
       'Gold loan sanction_amount / collateral valuation exceeds 85% (<=2.5L), 80% (2.5L-5L), or 75% (>5L)',
       'Flagged breach_gold_ltv = 1 (retained in loan book, not deleted)',
       (SELECT COUNT(*) FROM clean_loan_accounts WHERE breach_gold_ltv = 1),
       (SELECT SUM(outstanding_principal_clean) FROM clean_loan_accounts WHERE breach_gold_ltv = 1);


-- ============================================================================
-- STAGE 2: HOW BAD IS THE LOAN BOOK, REALLY?
-- ============================================================================
-- Methodology & Payment Inclusion Rules (RBI IRAC Circular):
--   1. Only SUCCESS payments on or before the as-of date are counted, EXCLUDING
--      any SUCCESS payment cancelled by a REVERSED row on or before that date.
--   2. BOUNCED NACH attempts (12,471 rows, ₹298.45 Cr) and REVERSED rows
--      (1,192 rows, ₹30.55 Cr) are excluded.
--   3. FIFO allocation: cumulative valid payments clear earliest EMIs first;
--      partial payments do not stop the clock.
--   4. DPD = DATEDIFF(as_of_date, oldest_unpaid_due_date) + 1 (0 if up to date
--      or not yet due).
--   5. RBI Borrower Rule: if any loan of a unified borrower_id (from Stage 1
--      borrower_identity_map) has DPD > 90 (NPA), ALL loans of that borrower
--      are classified as NPA.
-- ============================================================================

-- Drop temporary diagnostic tables if present
DROP TABLE IF EXISTS _diag_dpd_oct;
DROP TABLE IF EXISTS _diag_dpd_sep;

-- ----------------------------------------------------------------------------
-- 2.1 Compute True DPD & RBI Categories on 30 Sept 2026 and 31 Oct 2026
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS stage2_loan_classification;
CREATE TABLE stage2_loan_classification AS
WITH valid_paid_sep AS (
    SELECT r.loan_id, SUM(r.amount) AS total_paid
    FROM repayments r
    WHERE r.payment_status = 'SUCCESS'
      AND r.payment_date <= '2026-09-30'
      AND NOT EXISTS (
          SELECT 1 FROM repayments rev
          WHERE rev.reversal_of = r.payment_id
            AND rev.payment_status = 'REVERSED'
            AND rev.payment_date <= '2026-09-30'
      )
    GROUP BY r.loan_id
),
valid_paid_oct AS (
    SELECT r.loan_id, SUM(r.amount) AS total_paid
    FROM repayments r
    WHERE r.payment_status = 'SUCCESS'
      AND r.payment_date <= '2026-10-31'
      AND NOT EXISTS (
          SELECT 1 FROM repayments rev
          WHERE rev.reversal_of = r.payment_id
            AND rev.payment_status = 'REVERSED'
            AND rev.payment_date <= '2026-10-31'
      )
    GROUP BY r.loan_id
),
sched_sep AS (
    SELECT loan_id, due_date,
           SUM(emi_due) OVER (PARTITION BY loan_id ORDER BY instalment_no) AS cum_due
    FROM emi_schedule
    WHERE due_date <= '2026-09-30'
),
sched_oct AS (
    SELECT loan_id, due_date,
           SUM(emi_due) OVER (PARTITION BY loan_id ORDER BY instalment_no) AS cum_due
    FROM emi_schedule
    WHERE due_date <= '2026-10-31'
),
unpaid_sep AS (
    SELECT s.loan_id, MIN(s.due_date) AS oldest_unpaid_due_date
    FROM sched_sep s
    LEFT JOIN valid_paid_sep vp ON s.loan_id = vp.loan_id
    WHERE s.cum_due > COALESCE(vp.total_paid, 0)
    GROUP BY s.loan_id
),
unpaid_oct AS (
    SELECT s.loan_id, MIN(s.due_date) AS oldest_unpaid_due_date
    FROM sched_oct s
    LEFT JOIN valid_paid_oct vp ON s.loan_id = vp.loan_id
    WHERE s.cum_due > COALESCE(vp.total_paid, 0)
    GROUP BY s.loan_id
),
due_flags AS (
    SELECT loan_id,
           MAX(CASE WHEN due_date <= '2026-09-30' THEN 1 ELSE 0 END) AS due_by_sep,
           MAX(CASE WHEN due_date <= '2026-10-31' THEN 1 ELSE 0 END) AS due_by_oct
    FROM emi_schedule
    GROUP BY loan_id
),
bounce_3m AS (
    SELECT loan_id,
           SUM(CASE WHEN payment_status = 'BOUNCED' AND payment_date BETWEEN '2026-08-01' AND '2026-10-31' THEN 1 ELSE 0 END) AS bounces_last_3m,
           SUM(CASE WHEN payment_status = 'BOUNCED' THEN 1 ELSE 0 END) AS bounces_lifetime
    FROM repayments
    GROUP BY loan_id
),
base_dpd AS (
    SELECT
        cla.loan_id,
        cla.borrower_id,
        cla.customer_id,
        cla.borrower_name,
        cla.source_system,
        COALESCE(cla.sourcing_channel, 'Branch') AS sourcing_channel,
        cla.product_code,
        cla.secured_flag,
        cla.current_branch_ifsc,
        cla.current_branch_code,
        cla.current_branch_name,
        b_curr.source_system AS branch_origin,
        cla.region_id,
        reg.region_name,
        cla.sanctioning_officer_id,
        off.officer_name,
        off.grade AS officer_grade,
        cla.sanction_date_clean AS sanction_date,
        cla.sanction_amount_clean AS sanction_amount,
        cla.outstanding_principal_clean AS outstanding_principal,
        cla.emi_amount_clean AS emi_amount,
        cla.tenure_months,
        cla.stated_interest_rate,
        cla.effective_annual_rate,
        cla.rate_type,
        TIMESTAMPDIFF(MONTH, cla.sanction_date_clean, '2026-10-31') AS loan_age_months,
        CASE
            WHEN TIMESTAMPDIFF(MONTH, cla.sanction_date_clean, '2026-10-31') <= 6 THEN '0-6m'
            WHEN TIMESTAMPDIFF(MONTH, cla.sanction_date_clean, '2026-10-31') <= 12 THEN '7-12m'
            WHEN TIMESTAMPDIFF(MONTH, cla.sanction_date_clean, '2026-10-31') <= 24 THEN '13-24m'
            ELSE '25m+'
        END AS vintage_band,
        CASE
            WHEN DAY(cla.sanction_date_clean) >= DAY(LAST_DAY(cla.sanction_date_clean)) - 2 THEN 'Last 3 Days'
            ELSE 'Rest of Month'
        END AS eom_sanction_flag,
        COALESCE(df.due_by_sep, 0) AS due_by_sep,
        CASE
            WHEN COALESCE(df.due_by_sep, 0) = 0 OR us.oldest_unpaid_due_date IS NULL THEN 0
            ELSE DATEDIFF('2026-09-30', us.oldest_unpaid_due_date) + 1
        END AS dpd_sep,
        COALESCE(df.due_by_oct, 0) AS due_by_oct,
        CASE
            WHEN COALESCE(df.due_by_oct, 0) = 0 OR uo.oldest_unpaid_due_date IS NULL THEN 0
            ELSE DATEDIFF('2026-10-31', uo.oldest_unpaid_due_date) + 1
        END AS dpd_oct,
        f.asset_class AS finance_class_oct,
        r.dpd AS risk_dpd_oct,
        r.asset_class AS risk_class_oct,
        COALESCE(b3.bounces_last_3m, 0) AS bounces_last_3m,
        COALESCE(b3.bounces_lifetime, 0) AS bounces_lifetime,
        cla.any_breach_flag,
        cla.breach_reasons,
        cla.missing_collateral_flag,
        cc.has_shared_agent_mobile
    FROM clean_loan_accounts cla
    JOIN branches b_curr ON cla.current_branch_ifsc = b_curr.ifsc
    JOIN regions reg ON cla.region_id = reg.region_id
    LEFT JOIN officers off ON cla.sanctioning_officer_id = off.officer_id
    JOIN clean_customers cc ON cla.customer_id = cc.customer_id
    LEFT JOIN due_flags df ON cla.loan_id = df.loan_id
    LEFT JOIN unpaid_sep us ON cla.loan_id = us.loan_id
    LEFT JOIN unpaid_oct uo ON cla.loan_id = uo.loan_id
    LEFT JOIN bounce_3m b3 ON cla.loan_id = b3.loan_id
    JOIN finance_npa_oct2026 f ON cla.loan_id = f.loan_id
    JOIN risk_npa_oct2026 r ON cla.loan_id = r.loan_id
),
loan_classes AS (
    SELECT
        bd.*,
        CASE
            WHEN bd.due_by_sep = 0 THEN 'NOT_YET_DUE'
            WHEN bd.dpd_sep = 0 THEN 'Standard'
            WHEN bd.dpd_sep <= 30 THEN 'SMA-0'
            WHEN bd.dpd_sep <= 60 THEN 'SMA-1'
            WHEN bd.dpd_sep <= 90 THEN 'SMA-2'
            ELSE 'NPA'
        END AS loan_class_sep,
        CASE
            WHEN bd.dpd_oct = 0 THEN 'Standard'
            WHEN bd.dpd_oct <= 30 THEN 'SMA-0'
            WHEN bd.dpd_oct <= 60 THEN 'SMA-1'
            WHEN bd.dpd_oct <= 90 THEN 'SMA-2'
            ELSE 'NPA'
        END AS loan_class_oct
    FROM base_dpd bd
),
brw_npa_flags AS (
    SELECT
        borrower_id,
        MAX(CASE WHEN dpd_sep > 90 THEN 1 ELSE 0 END) AS is_brw_npa_sep,
        MAX(CASE WHEN dpd_oct > 90 THEN 1 ELSE 0 END) AS is_brw_npa_oct
    FROM loan_classes
    GROUP BY borrower_id
)
SELECT
    lc.*,
    CASE
        WHEN lc.due_by_sep = 0 THEN 'NOT_YET_DUE'
        WHEN bnf.is_brw_npa_sep = 1 THEN 'NPA'
        ELSE lc.loan_class_sep
    END AS borrower_class_sep,
    CASE
        WHEN bnf.is_brw_npa_oct = 1 THEN 'NPA'
        ELSE lc.loan_class_oct
    END AS borrower_class_oct
FROM loan_classes lc
JOIN brw_npa_flags bnf ON lc.borrower_id = bnf.borrower_id;

ALTER TABLE stage2_loan_classification ADD PRIMARY KEY (loan_id);
CREATE INDEX idx_s2_brw ON stage2_loan_classification (borrower_id);
CREATE INDEX idx_s2_branch ON stage2_loan_classification (current_branch_ifsc);
CREATE INDEX idx_s2_cls ON stage2_loan_classification (borrower_class_oct);


-- ----------------------------------------------------------------------------
-- 2.2 NPA Reconciliation Bridge (Finance -> True RBI -> Risk)
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS stage2_npa_reconciliation_bridge;
CREATE TABLE stage2_npa_reconciliation_bridge (
    step_order       INT           PRIMARY KEY,
    step_code        VARCHAR(40)   NOT NULL,
    step_label       VARCHAR(120)  NOT NULL,
    step_type        VARCHAR(20)   NOT NULL,
    loan_count       INT           NOT NULL,
    rupee_delta      DECIMAL(16,2) NOT NULL,
    cumulative_npa   DECIMAL(16,2) NOT NULL,
    cumulative_pct   DECIMAL(6,4)  NOT NULL
) ENGINE=InnoDB;

INSERT INTO stage2_npa_reconciliation_bridge
WITH totals AS (
    SELECT
        SUM(outstanding_principal) AS total_book,
        SUM(CASE WHEN finance_class_oct = 'NPA' THEN outstanding_principal ELSE 0 END) AS fin_npa,
        SUM(CASE WHEN finance_class_oct = 'NPA' AND borrower_class_oct <> 'NPA' THEN 1 ELSE 0 END) AS s1_cnt,
        -SUM(CASE WHEN finance_class_oct = 'NPA' AND borrower_class_oct <> 'NPA' THEN outstanding_principal ELSE 0 END) AS s1_amt,
        SUM(CASE WHEN finance_class_oct <> 'NPA' AND loan_class_oct = 'NPA' THEN 1 ELSE 0 END) AS s2_cnt,
        SUM(CASE WHEN finance_class_oct <> 'NPA' AND loan_class_oct = 'NPA' THEN outstanding_principal ELSE 0 END) AS s2_amt,
        SUM(CASE WHEN finance_class_oct <> 'NPA' AND loan_class_oct <> 'NPA' AND borrower_class_oct = 'NPA' THEN 1 ELSE 0 END) AS s3_cnt,
        SUM(CASE WHEN finance_class_oct <> 'NPA' AND loan_class_oct <> 'NPA' AND borrower_class_oct = 'NPA' THEN outstanding_principal ELSE 0 END) AS s3_amt,
        SUM(CASE WHEN borrower_class_oct = 'NPA' THEN outstanding_principal ELSE 0 END) AS true_npa,
        SUM(CASE WHEN borrower_class_oct <> 'NPA' AND risk_class_oct = 'NPA' AND ABS(dpd_oct - risk_dpd_oct) > 1 AND risk_dpd_oct > 90 THEN 1 ELSE 0 END) AS s4_cnt,
        SUM(CASE WHEN borrower_class_oct <> 'NPA' AND risk_class_oct = 'NPA' AND ABS(dpd_oct - risk_dpd_oct) > 1 AND risk_dpd_oct > 90 THEN outstanding_principal ELSE 0 END) AS s4_amt,
        SUM(CASE WHEN borrower_class_oct <> 'NPA' AND risk_class_oct = 'NPA' AND NOT (ABS(dpd_oct - risk_dpd_oct) > 1 AND risk_dpd_oct > 90)
                  AND NOT EXISTS (SELECT 1 FROM borrower_identity_refusals ref WHERE ref.refusal_reason = 'REFUSED_VENDOR_NAME_ONLY' AND (ref.customer_id_1 = customer_id OR ref.customer_id_2 = customer_id))
                 THEN 1 ELSE 0 END) AS s5_cnt,
        SUM(CASE WHEN borrower_class_oct <> 'NPA' AND risk_class_oct = 'NPA' AND NOT (ABS(dpd_oct - risk_dpd_oct) > 1 AND risk_dpd_oct > 90)
                  AND NOT EXISTS (SELECT 1 FROM borrower_identity_refusals ref WHERE ref.refusal_reason = 'REFUSED_VENDOR_NAME_ONLY' AND (ref.customer_id_1 = customer_id OR ref.customer_id_2 = customer_id))
                 THEN outstanding_principal ELSE 0 END) AS s5_amt,
        SUM(CASE WHEN borrower_class_oct <> 'NPA' AND risk_class_oct = 'NPA' AND NOT (ABS(dpd_oct - risk_dpd_oct) > 1 AND risk_dpd_oct > 90)
                  AND EXISTS (SELECT 1 FROM borrower_identity_refusals ref WHERE ref.refusal_reason = 'REFUSED_VENDOR_NAME_ONLY' AND (ref.customer_id_1 = customer_id OR ref.customer_id_2 = customer_id))
                 THEN 1 ELSE 0 END) AS s6_cnt,
        SUM(CASE WHEN borrower_class_oct <> 'NPA' AND risk_class_oct = 'NPA' AND NOT (ABS(dpd_oct - risk_dpd_oct) > 1 AND risk_dpd_oct > 90)
                  AND EXISTS (SELECT 1 FROM borrower_identity_refusals ref WHERE ref.refusal_reason = 'REFUSED_VENDOR_NAME_ONLY' AND (ref.customer_id_1 = customer_id OR ref.customer_id_2 = customer_id))
                 THEN outstanding_principal ELSE 0 END) AS s6_amt,
        SUM(CASE WHEN borrower_class_oct = 'NPA' AND risk_class_oct <> 'NPA' THEN 1 ELSE 0 END) AS s7_cnt,
        -SUM(CASE WHEN borrower_class_oct = 'NPA' AND risk_class_oct <> 'NPA' THEN outstanding_principal ELSE 0 END) AS s7_amt,
        SUM(CASE WHEN risk_class_oct = 'NPA' THEN outstanding_principal ELSE 0 END) AS risk_npa,
        SUM(CASE WHEN finance_class_oct = 'NPA' THEN 1 ELSE 0 END) AS fin_cnt,
        SUM(CASE WHEN borrower_class_oct = 'NPA' THEN 1 ELSE 0 END) AS true_cnt,
        SUM(CASE WHEN risk_class_oct = 'NPA' THEN 1 ELSE 0 END) AS risk_cnt
    FROM stage2_loan_classification
)
SELECT 1, 'FINANCE_REPORTED', 'Finance Reported (CBS Asset Class)', 'TOTAL', fin_cnt, fin_npa, fin_npa, ROUND(100*fin_npa/total_book, 4) FROM totals
UNION ALL
SELECT 2, 'FIN_STALE_CURED', '(-) Cured loans still flagged NPA in CBS', 'DELTA', s1_cnt, s1_amt, fin_npa + s1_amt, ROUND(100*(fin_npa + s1_amt)/total_book, 4) FROM totals
UNION ALL
SELECT 3, 'FIN_MISSED_DPD', '(+) Over-90 DPD loans missed by CBS', 'DELTA', s2_cnt, s2_amt, fin_npa + s1_amt + s2_amt, ROUND(100*(fin_npa + s1_amt + s2_amt)/total_book, 4) FROM totals
UNION ALL
SELECT 4, 'FIN_MISSED_BRW', '(+) RBI Borrower-Rule Contagion missed by Finance', 'DELTA', s3_cnt, s3_amt, true_npa, ROUND(100*true_npa/total_book, 4) FROM totals
UNION ALL
SELECT 5, 'TRUE_RBI_NPA', 'True Gross NPA (RBI Borrower-Wise)', 'TOTAL', true_cnt, true_npa, true_npa, ROUND(100*true_npa/total_book, 4) FROM totals
UNION ALL
SELECT 6, 'RISK_IGN_PAY_DIRECT', '(+) Risk ignored CASH/UPI/NEFT catch-up (Direct)', 'DELTA', s4_cnt, s4_amt, true_npa + s4_amt, ROUND(100*(true_npa + s4_amt)/total_book, 4) FROM totals
UNION ALL
SELECT 7, 'RISK_IGN_PAY_BRW', '(+) Risk ignored catch-up contagion on co-loans', 'DELTA', s5_cnt, s5_amt, true_npa + s4_amt + s5_amt, ROUND(100*(true_npa + s4_amt + s5_amt)/total_book, 4) FROM totals
UNION ALL
SELECT 8, 'RISK_FALSE_VENDOR', '(+) Risk trusted 15 false NAME-only vendor matches', 'DELTA', s6_cnt, s6_amt, true_npa + s4_amt + s5_amt + s6_amt, ROUND(100*(true_npa + s4_amt + s5_amt + s6_amt)/total_book, 4) FROM totals
UNION ALL
SELECT 9, 'RISK_MISSED_UNMAP', '(-) Risk missed 113 unmapped duplicate borrowers', 'DELTA', s7_cnt, s7_amt, risk_npa, ROUND(100*risk_npa/total_book, 4) FROM totals
UNION ALL
SELECT 10, 'RISK_REPORTED', 'Risk Reported (Flawed DPD & Vendor Map)', 'TOTAL', risk_cnt, risk_npa, risk_npa, ROUND(100*risk_npa/total_book, 4) FROM totals;


-- ----------------------------------------------------------------------------
-- 2.3 Book Migration (30 Sep -> 31 Oct) & Cohort/Claim Summaries
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS stage2_book_migration_sep_oct;
CREATE TABLE stage2_book_migration_sep_oct AS
SELECT
    borrower_class_sep AS sep_class,
    borrower_class_oct AS oct_class,
    COUNT(*) AS loan_count,
    SUM(outstanding_principal) AS outstanding_principal
FROM stage2_loan_classification
GROUP BY borrower_class_sep, borrower_class_oct
ORDER BY
    FIELD(borrower_class_sep, 'Standard', 'SMA-0', 'SMA-1', 'SMA-2', 'NPA', 'NOT_YET_DUE'),
    FIELD(borrower_class_oct, 'Standard', 'SMA-0', 'SMA-1', 'SMA-2', 'NPA');

DROP TABLE IF EXISTS stage2_vintage_and_claims;
CREATE TABLE stage2_vintage_and_claims AS
SELECT
    source_system,
    sourcing_channel,
    product_code,
    vintage_band,
    eom_sanction_flag,
    COUNT(*) AS loans,
    SUM(outstanding_principal) AS total_os,
    SUM(CASE WHEN borrower_class_oct = 'Standard' THEN outstanding_principal ELSE 0 END) AS std_os,
    SUM(CASE WHEN borrower_class_oct = 'SMA-0' THEN outstanding_principal ELSE 0 END) AS sma0_os,
    SUM(CASE WHEN borrower_class_oct = 'SMA-1' THEN outstanding_principal ELSE 0 END) AS sma1_os,
    SUM(CASE WHEN borrower_class_oct = 'SMA-2' THEN outstanding_principal ELSE 0 END) AS sma2_os,
    SUM(CASE WHEN borrower_class_oct = 'NPA' THEN outstanding_principal ELSE 0 END) AS npa_os,
    SUM(any_breach_flag) AS breach_loans
FROM stage2_loan_classification
GROUP BY source_system, sourcing_channel, product_code, vintage_band, eom_sanction_flag;


-- ----------------------------------------------------------------------------
-- 2.4 Branch Risk & 6-Month Collection Efficiency (May 2026 - Oct 2026)
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS stage2_branch_collection_efficiency;
CREATE TABLE stage2_branch_collection_efficiency AS
WITH valid_paid AS (
    SELECT r.loan_id, SUM(r.amount) AS total_paid
    FROM repayments r
    WHERE r.payment_status = 'SUCCESS'
      AND r.payment_date <= '2026-10-31'
      AND NOT EXISTS (
          SELECT 1 FROM repayments rev
          WHERE rev.reversal_of = r.payment_id
            AND rev.payment_status = 'REVERSED'
            AND rev.payment_date <= '2026-10-31'
      )
    GROUP BY r.loan_id
),
sched_alloc AS (
    SELECT
        e.loan_id,
        DATE_FORMAT(e.due_date, '%Y-%m') AS due_ym,
        e.emi_due,
        LEAST(e.emi_due, GREATEST(0, COALESCE(vp.total_paid, 0) - (SUM(e.emi_due) OVER (PARTITION BY e.loan_id ORDER BY e.instalment_no) - e.emi_due))) AS collected_against_due
    FROM emi_schedule e
    LEFT JOIN valid_paid vp ON e.loan_id = vp.loan_id
    WHERE e.due_date <= '2026-10-31'
),
branch_ce AS (
    SELECT
        s2.current_branch_ifsc,
        ROUND(100 * SUM(CASE WHEN sa.due_ym = '2026-05' THEN sa.collected_against_due ELSE 0 END) / NULLIF(SUM(CASE WHEN sa.due_ym = '2026-05' THEN sa.emi_due ELSE 0 END), 0), 2) AS coll_eff_may2026,
        ROUND(100 * SUM(CASE WHEN sa.due_ym = '2026-06' THEN sa.collected_against_due ELSE 0 END) / NULLIF(SUM(CASE WHEN sa.due_ym = '2026-06' THEN sa.emi_due ELSE 0 END), 0), 2) AS coll_eff_jun2026,
        ROUND(100 * SUM(CASE WHEN sa.due_ym = '2026-07' THEN sa.collected_against_due ELSE 0 END) / NULLIF(SUM(CASE WHEN sa.due_ym = '2026-07' THEN sa.emi_due ELSE 0 END), 0), 2) AS coll_eff_jul2026,
        ROUND(100 * SUM(CASE WHEN sa.due_ym = '2026-08' THEN sa.collected_against_due ELSE 0 END) / NULLIF(SUM(CASE WHEN sa.due_ym = '2026-08' THEN sa.emi_due ELSE 0 END), 0), 2) AS coll_eff_aug2026,
        ROUND(100 * SUM(CASE WHEN sa.due_ym = '2026-09' THEN sa.collected_against_due ELSE 0 END) / NULLIF(SUM(CASE WHEN sa.due_ym = '2026-09' THEN sa.emi_due ELSE 0 END), 0), 2) AS coll_eff_sep2026,
        ROUND(100 * SUM(CASE WHEN sa.due_ym = '2026-10' THEN sa.collected_against_due ELSE 0 END) / NULLIF(SUM(CASE WHEN sa.due_ym = '2026-10' THEN sa.emi_due ELSE 0 END), 0), 2) AS coll_eff_oct2026,
        ROUND(100 * SUM(CASE WHEN sa.due_ym BETWEEN '2026-05' AND '2026-10' THEN sa.collected_against_due ELSE 0 END) / NULLIF(SUM(CASE WHEN sa.due_ym BETWEEN '2026-05' AND '2026-10' THEN sa.emi_due ELSE 0 END), 0), 2) AS coll_eff_6m_overall
    FROM sched_alloc sa
    JOIN stage2_loan_classification s2 ON sa.loan_id = s2.loan_id
    WHERE sa.due_ym BETWEEN '2026-05' AND '2026-10'
    GROUP BY s2.current_branch_ifsc
),
fy27_disb AS (
    SELECT
        s2.current_branch_ifsc,
        SUM(cd.amount_clean) AS fy27_disbursed_ytd
    FROM clean_disbursements cd
    JOIN stage2_loan_classification s2 ON cd.loan_id = s2.loan_id
    WHERE cd.disbursement_date_clean BETWEEN '2026-04-01' AND '2026-10-31'
    GROUP BY s2.current_branch_ifsc
)
SELECT
    s2.current_branch_ifsc AS branch_ifsc,
    s2.current_branch_code AS branch_code,
    s2.current_branch_name AS branch_name,
    s2.branch_origin,
    s2.region_id,
    s2.region_name,
    COUNT(*) AS loans,
    SUM(s2.outstanding_principal) AS total_os,
    SUM(CASE WHEN s2.borrower_class_oct = 'Standard' THEN s2.outstanding_principal ELSE 0 END) AS std_os,
    SUM(CASE WHEN s2.borrower_class_oct = 'SMA-0' THEN s2.outstanding_principal ELSE 0 END) AS sma0_os,
    SUM(CASE WHEN s2.borrower_class_oct = 'SMA-1' THEN s2.outstanding_principal ELSE 0 END) AS sma1_os,
    SUM(CASE WHEN s2.borrower_class_oct = 'SMA-2' THEN s2.outstanding_principal ELSE 0 END) AS sma2_os,
    SUM(CASE WHEN s2.borrower_class_oct = 'NPA' THEN s2.outstanding_principal ELSE 0 END) AS npa_os,
    SUM(CASE WHEN s2.borrower_class_oct = 'NPA' AND s2.secured_flag = 'Y' THEN s2.outstanding_principal ELSE 0 END) AS npa_secured_os,
    SUM(CASE WHEN s2.borrower_class_oct = 'NPA' AND s2.secured_flag = 'N' THEN s2.outstanding_principal ELSE 0 END) AS npa_unsecured_os,
    SUM(CASE WHEN s2.borrower_class_oct <> 'NPA' THEN s2.outstanding_principal ELSE 0 END) AS non_npa_os,
    ROUND(100 * SUM(CASE WHEN s2.borrower_class_oct = 'NPA' THEN s2.outstanding_principal ELSE 0 END) / SUM(s2.outstanding_principal), 2) AS npa_pct,
    COALESCE(fd.fy27_disbursed_ytd, 0) AS fy27_disbursed_ytd,
    bce.coll_eff_may2026,
    bce.coll_eff_jun2026,
    bce.coll_eff_jul2026,
    bce.coll_eff_aug2026,
    bce.coll_eff_sep2026,
    bce.coll_eff_oct2026,
    bce.coll_eff_6m_overall,
    SUM(CASE WHEN s2.borrower_class_oct <> 'NPA' AND s2.bounces_last_3m >= 2 THEN s2.outstanding_principal ELSE 0 END) AS non_npa_2plus_bounces_os,
    SUM(s2.any_breach_flag) AS rule_breach_loans,
    SUM(s2.missing_collateral_flag) AS missing_coll_loans
FROM stage2_loan_classification s2
LEFT JOIN branch_ce bce ON s2.current_branch_ifsc = bce.current_branch_ifsc
LEFT JOIN fy27_disb fd ON s2.current_branch_ifsc = fd.current_branch_ifsc
GROUP BY s2.current_branch_ifsc, s2.current_branch_code, s2.current_branch_name, s2.branch_origin, s2.region_id, s2.region_name,
         fd.fy27_disbursed_ytd, bce.coll_eff_may2026, bce.coll_eff_jun2026, bce.coll_eff_jul2026, bce.coll_eff_aug2026, bce.coll_eff_sep2026, bce.coll_eff_oct2026, bce.coll_eff_6m_overall
ORDER BY npa_os DESC;

-- ----------------------------------------------------------------------------
-- 2.5 Early Warning Watchlist (SMA-2, 2+ Recent Bounces, Rule Breaches)
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS stage2_early_warning_watchlist;
CREATE TABLE stage2_early_warning_watchlist AS
SELECT
    loan_id,
    borrower_id,
    borrower_name,
    current_branch_ifsc,
    current_branch_code,
    current_branch_name,
    region_name,
    branch_origin,
    product_code,
    sourcing_channel,
    sanctioning_officer_id,
    officer_name,
    officer_grade,
    sanction_amount,
    outstanding_principal,
    dpd_oct,
    loan_class_oct,
    borrower_class_oct,
    bounces_last_3m,
    any_breach_flag,
    breach_reasons,
    missing_collateral_flag,
    has_shared_agent_mobile
FROM stage2_loan_classification
WHERE borrower_class_oct IN ('NPA', 'SMA-2', 'SMA-1')
   OR bounces_last_3m >= 2
   OR any_breach_flag = 1
   OR missing_collateral_flag = 1
ORDER BY FIELD(borrower_class_oct, 'SMA-2', 'NPA', 'SMA-1', 'SMA-0', 'Standard'), outstanding_principal DESC;
