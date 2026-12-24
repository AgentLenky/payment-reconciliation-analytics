<div align="center">

# Payment Reconciliation Analytics

**Automated SQL reconciliation & Power BI reporting across internal payment records, PSP settlements, and bank statements.**

*All data in this repository is synthetic.*

<p>
  <img src="https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white" alt="Python" />
  <img src="https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white" alt="PostgreSQL" />
  <img src="https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" alt="Supabase" />
  <img src="https://img.shields.io/badge/Power%20BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black" alt="Power BI" />
</p>

<p>
  <a href="#key-metrics">Metrics</a> •
  <a href="#pipeline-architecture">Architecture</a> •
  <a href="#reconciliation-results">Results</a> •
  <a href="#how-to-reproduce">Reproduce</a> •
  <a href="#project-structure">Structure</a>
</p>

</div>

---

## Dashboard Preview

![Payment Reconciliation Dashboard](assets/dashboard.png)

## Key Metrics

| Payment Attempts | Captured Volume | Total PSP Fees | Exceptions Detected |
| :---: | :---: | :---: | :---: |
| **1,000** *(906 Captured / 94 Declined)* | **$233,370.94 USD** | **$6,966.15 USD** | **21 / 21** *(100% match)* |

## Business Problem

In payment operations, revenue leakage happens silently when internal ledgers, payment service provider (PSP) reports, and bank deposits drift out of sync:

- **Missing settlements:** a payment is marked `Captured` internally, yet never appears in the PSP settlement report.
- **Fee overcharges:** the PSP deducts a higher fee than the contracted processing rate.
- **Payout shortfalls:** the net deposit arriving at the bank is lower than the expected PSP payout total.

## Pipeline Architecture

![Reconciliation Pipeline Architecture](assets/pipeline.png)

## Reconciliation Rules

| Rule | Definition |
|---|---|
| **Matching scope** | Only `Captured` internal payments are expected in the PSP report; `Declined` attempts are excluded. |
| **Contracted fee** | `2.9% + $0.30` per `Settled` transaction. Processing fees are not returned on refunds. |
| **Rolling reserve** | `5%` of settled volume is held back as a reserve and excluded from fee calculations. |
| **Expected payout** | Sum of `net_amount` across all `psp_transactions`, compared against `bank_statements`. |

## Reconciliation Results

The synthetic generator intentionally plants **21** discrepancies. Running [`sql/06_exceptions.sql`](sql/06_exceptions.sql) flags **21** exceptions with exact category, reference, and dollar-amount parity against [`data/expected_exceptions.csv`](data/expected_exceptions.csv):

| Exception Type | Cases | Discrepancy, USD | Audit Query |
|---|---:|---:|---|
| Captured payment missing in PSP report | 10 | 2,603.41 | [`03_missing_in_psp.sql`](sql/03_missing_in_psp.sql) |
| Fee overcharge | 10 | 5.00 | [`04_fee_audit.sql`](sql/04_fee_audit.sql) |
| Bank payout shortfall | 1 | 25.00 | [`05_settlement_check.sql`](sql/05_settlement_check.sql) |
| **Total** | **21** | **2,633.41** | [`06_exceptions.sql`](sql/06_exceptions.sql) |

<details>
<summary><b>View combined SQL audit query (<code>sql/06_exceptions.sql</code>) and sample output</b></summary>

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

Sample rows exported to [`data/exceptions.csv`](data/exceptions.csv):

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
2. Create the tables in PostgreSQL / Supabase using [`sql/01_schema.sql`](sql/01_schema.sql).
3. Import the three data CSV files from `data/` (`internal_payments.csv`, `psp_transactions.csv`, `bank_statements.csv` — not `expected_exceptions.csv`, which is the answer key).
4. Run [`sql/06_exceptions.sql`](sql/06_exceptions.sql) (exported results are stored in [`data/exceptions.csv`](data/exceptions.csv)).

> [!TIP]
> [`sql/02_sample_data.sql`](sql/02_sample_data.sql) provides a small 5-transaction hand-checked example to validate the queries without importing the full CSVs.

## Project Structure

```text
├── .gitignore
├── README.md
├── assets/
│   ├── dashboard.png              # Power BI dashboard screenshot
│   └── pipeline.png               # Reconciliation pipeline diagram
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

## Limitations & Next Steps

**Current scope:**
- Single PSP, single currency (`USD`), and a single bank payout batch.
- Payments are matched by `merchant_reference` only.
- Duplicate detection and refund matching against internal records are not implemented.
- The fee audit flags overcharges (`> 0`) only in the combined exception list.

**Potential extensions:**
- Multi-currency FX normalization and multi-PSP fee schedule lookup tables.
- Duplicate settlement detection and refund-to-original-payment matching.
- Automated daily reconciliation runs with Slack or email exception alerts.

---

<div align="center">
  <sub>Built with Python, PostgreSQL (Supabase), Power BI, and AI assistance.</sub>
</div>
