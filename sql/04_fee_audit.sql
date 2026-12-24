SELECT
    merchant_reference,
    fee_amount,
    ROUND(gross_amount * 0.029 + 0.30, 2) AS expected_fee,
    fee_amount - ROUND(gross_amount * 0.029 + 0.30, 2) AS difference
FROM psp_transactions
WHERE event_type = 'Settled'
  AND fee_amount - ROUND(gross_amount * 0.029 + 0.30, 2) <> 0;
