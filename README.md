# Payment Reconciliation Analytics

![Python](https://img.shields.io/badge/Python-3776AB?style=flat-square&logo=python&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL%20%2F%20Supabase-3ECF8E?style=flat-square&logo=postgresql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-F2C811?style=flat-square&logo=powerbi&logoColor=black)

End-to-end payment reconciliation project that detects discrepancies across internal payment records, payment service provider (PSP) reports, and bank statements. **All data is synthetic.**

![Payment Reconciliation Dashboard](assets/dashboard.png)

## Key Metrics

| Metric | Value |
|---|---|
| Payment attempts | 1,000 (906 Captured, 94 Declined) |
| Captured volume | $233,370.94 USD |
| PSP events | 1,060 |
| Total PSP fees | $6,966.15 USD |
| Planted vs. detected exceptions | 21 / 21 (100% match) |

## Business Problem

In payment operations, financial leakage happens silently when systems drift out of sync:
- **Missing settlements:** a payment is marked `Captured` internally, but never appears in the PSP settlement report.
- **Fee overcharges:** the PSP charges more than the contracted processing rate.
- **Payout shortfalls:** the net amount deposited to the bank is lower than the PSP report total.

## Pipeline Architecture

```mermaid
flowchart LR
    A["scripts/generate_data.py<br/>(1,000 attempts, 21 planted errors)"] --> B["data/*.csv<br/>(Internal, PSP, Bank, Answer Key)"]
    B --> C["PostgreSQL / Supabase<br/>(sql/01_schema.sql)"]
    C --> D["SQL Audits<br/>(sql/03 - sql/06)"]
    D --> E["data/exceptions.csv<br/>(21 detected exceptions)"]
    C --> F["Power BI<br/>(powerbi/payment_analytics.pbix)"]
    E --> F
```

## Reconciliation Rules

- **Scope:** Only `Captured` payments are expected in the PSP report; `Declined` attempts are excluded.
- **Expected fee:** `2.9% + $0.30` per settled payment. Processing fees are not refunded on refunds.
- **Rolling reserve:** `5%` of settled volume, held back from payout and not treated as a fee.
- **Expected bank payout:** Sum of `net_amount` across all PSP events, reconciled against `bank_statements`.

## Reconciliation Results

The data generator plants **21** deliberate discrepancies. Running [`sql/06_exceptions.sql`](sql/06_exceptions.sql) returns **21** exceptions with exact category and amount matches against [`data/expected_exceptions.csv`](data/expected_exceptions.csv):

| Check | Cases | Discrepancy, USD | SQL Script |
|---|---:|---:|---|
| Captured payment missing in PSP report | 10 | 2,603.41 | [`03_missing_in_psp.sql`](sql/03_missing_in_psp.sql) |
| Fee overcharge | 10 | 5.00 | [`04_fee_audit.sql`](sql/04_fee_audit.sql) |
| Bank payout shortfall | 1 | 25.00 | [`05_settlement_check.sql`](sql/05_settlement_check.sql) |
| **Total** | **21** | **2,633.41** | [`06_exceptions.sql`](sql/06_exceptions.sql) |

<details>
<summary>View combined exception query (<code>sql/06_exceptions.sql</code>) and sample output</summary>

```sql
SELECT
    'Missing in PSP' AS issue,
    i.merchant_reference,
    i.amount
FROM internal_payments i
LEFT JOIN psp_transactions p
    ON i.merchant_reference = p.merchant_reference
   AND p.event_type = 'Settled'
WHERE i.payment_status = 'Captured'
  AND p.psp_event_id IS NULL

UNION ALL

SELECT
    'Fee overcharge' AS issue,
    merchant_reference,
    fee_amount - ROUND(gross_amount * 0.029 + 0.30, 2) AS amount
FROM psp_transactions
WHERE event_type = 'Settled'
  AND fee_amount - ROUND(gross_amount * 0.029 + 0.30, 2) > 0

UNION ALL

SELECT
    'Payout difference' AS issue,
    NULL::TEXT AS merchant_reference,
    diff AS amount
FROM (
    SELECT
        (SELECT SUM(net_amount) FROM psp_transactions)
      - (SELECT SUM(amount) FROM bank_statements) AS diff
) payout
WHERE diff <> 0;
```

Sample rows from [`data/exceptions.csv`](data/exceptions.csv):

```csv
issue,merchant_reference,amount
Missing in PSP,ORD00655,270.04
Missing in PSP,ORD00251,79.96
Fee overcharge,ORD00031,0.50
Fee overcharge,ORD00033,0.50
Payout difference,null,25.00
```

</details>

## How to Reproduce

1. Run `cd data`, then `python ../scripts/generate_data.py`.
2. Create the tables in PostgreSQL / Supabase with [`sql/01_schema.sql`](sql/01_schema.sql).
3. Import the three data CSV files from `data/` (`internal_payments.csv`, `psp_transactions.csv`, `bank_statements.csv` — not `expected_exceptions.csv`, which is the answer key).
4. Run [`sql/06_exceptions.sql`](sql/06_exceptions.sql) (exported results are saved in [`data/exceptions.csv`](data/exceptions.csv)).

> [!TIP]
> [`sql/02_sample_data.sql`](sql/02_sample_data.sql) provides a small 5-transaction hand-checked example to test the logic without importing the full CSV files.

## Project Structure

```text
├── .gitignore
├── README.md
├── assets/
│   └── dashboard.png              # Power BI dashboard screenshot
├── data/
│   ├── bank_statements.csv        # Generated bank statement data
│   ├── exceptions.csv             # Exported SQL reconciliation exceptions
│   ├── expected_exceptions.csv    # Expected answer key from generator
│   ├── internal_payments.csv      # Generated internal payment records
│   └── psp_transactions.csv       # Generated PSP settlement/refund events
├── powerbi/
│   └── payment_analytics.pbix     # Power BI workbook
├── scripts/
│   └── generate_data.py           # Synthetic dataset generator
└── sql/
    ├── 00_captured_total.sql      # Captured volume sanity check
    ├── 01_schema.sql              # Table DDL and constraints
    ├── 02_sample_data.sql         # Minimal hand-checked sample dataset
    ├── 03_missing_in_psp.sql      # Captured payments absent from PSP report
    ├── 04_fee_audit.sql           # Fee formula validation
    ├── 05_settlement_check.sql    # PSP net payout vs. bank statement check
    ├── 06_exceptions.sql          # Combined exception report query
    └── supabase_exports/          # Raw Supabase sample table row exports
```

## Tools

- **Python:** synthetic dataset generation with deterministic seeding and `Decimal` precision
- **PostgreSQL (Supabase):** schema constraints, relational joins, and reconciliation queries
- **Power BI:** executive overview dashboard and exception drill-down

*Built with AI assistance.*

## Limitations & Next Steps

**Current scope:**
- Single PSP, single currency (`USD`), and a single bank payout.
- Payments are matched by `merchant_reference` only.
- Duplicate detection and refund matching against internal records are not implemented.
- The fee audit flags overcharges (`> 0`) only in the combined exception list.

**Potential extensions:**
- Multi-currency FX normalization and multi-PSP fee schedule lookup tables.
- Duplicate settlement detection and refund-to-original-payment matching.
- Scheduled daily reconciliation runs with automated Slack/email exception alerts.
