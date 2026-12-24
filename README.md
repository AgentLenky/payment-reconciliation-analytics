# Payment Reconciliation Analytics

Finds money problems between a company's internal payment records, a payment provider (PSP) report and a bank statement. **All data is synthetic.**

![Dashboard](assets/dashboard.png)

## Business problem
A payment marked as successful internally may be missing from the provider report, the provider may charge a higher fee than agreed, and the bank may receive less than expected.

## Results
The data generator plants 21 errors on purpose. The SQL checks returned 21 exceptions with matching counts per type.

| Check | Cases | Amount, USD |
|---|---|---|
| Captured payment missing in PSP report | 10 | 2,603.41 |
| Fee overcharge | 10 | 5.00 |
| Bank payout shortfall | 1 | 25.00 |

The dataset has 1,000 payment attempts, about 233K USD captured and 6.97K USD in PSP fees.

## Rules
- Only captured payments are expected in the PSP report. Declined payments are excluded.
- Expected fee: 2.9% + 0.30 USD per settled payment. Fees are not returned on refunds.
- Reserve: 5% of settled volume, held back from the payout and not treated as a fee.
- Expected payout: sum of net amounts in the PSP report, compared with the bank statement.

## Tools
Python (data generation), PostgreSQL on Supabase (reconciliation), Power BI (dashboard). Built with AI assistance.

## How to reproduce
1. Run `python scripts/generate_data.py` to generate the synthetic datasets in `data/`.
2. Create the tables with `sql/01_schema.sql`.
3. Import the three data CSV files from `data/` (`internal_payments.csv`, `psp_transactions.csv`, `bank_statements.csv` — not `expected_exceptions.csv`, which is the answer key).
4. Run the reconciliation queries in `sql/` (`03_missing_in_psp.sql`, `04_fee_audit.sql`, `05_settlement_check.sql`). Combined exported results are saved in `data/exceptions.csv`.

`sql/02_sample_data.sql` is a small hand-checked example to use instead of the CSV files.

## Project structure
```text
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
    ├── 00_captured_total.sql
    ├── 01_schema.sql
    ├── 02_sample_data.sql
    ├── 03_missing_in_psp.sql
    ├── 04_fee_audit.sql
    ├── 05_settlement_check.sql
    └── supabase_exports/          # Raw Supabase sample table row exports
```

## Limitations
One PSP, one currency and a single bank payout. Payments are matched by order reference only. Duplicate detection and refund matching against internal records are not implemented. The fee check flags overcharges only in the exception list.
