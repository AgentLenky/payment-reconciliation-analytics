SELECT i.merchant_reference, i.amount
FROM internal_payments i
LEFT JOIN psp_transactions p
    ON i.merchant_reference = p.merchant_reference
   AND p.event_type = 'Settled'
WHERE i.payment_status = 'Captured'
  AND p.psp_event_id IS NULL;
