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
