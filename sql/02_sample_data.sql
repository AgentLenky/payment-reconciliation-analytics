INSERT INTO internal_payments
    (transaction_id, merchant_reference, amount, currency, payment_status)
VALUES
    ('TX001', 'A', 100, 'USD', 'Captured'),
    ('TX002', 'B',  50, 'USD', 'Captured'),
    ('TX003', 'C',  80, 'USD', 'Declined'),
    ('TX004', 'D', 200, 'USD', 'Captured'),
    ('TX005', 'E',  60, 'USD', 'Captured');

INSERT INTO psp_transactions VALUES
    ('EV001', 'A',  'Settled',       100.00, 3.20,   96.80, 'USD'),
    ('EV002', 'B',  'Settled',        50.00, 1.75,   48.25, 'USD'),
    ('EV003', 'D',  'Settled',       200.00, 6.70,  193.30, 'USD'),
    ('EV004', 'D',  'Refunded',     -200.00, 0,    -200.00, 'USD'),
    ('EV005', NULL, 'Reserve hold',  -17.50, 0,     -17.50, 'USD');

INSERT INTO bank_statements VALUES
    ('BNK001', '2026-12-22', 115.85, 'USD');
