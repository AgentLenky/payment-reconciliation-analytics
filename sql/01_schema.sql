CREATE TABLE internal_payments (
    transaction_id     TEXT PRIMARY KEY,
    merchant_reference TEXT NOT NULL,
    amount             NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    currency           CHAR(3) NOT NULL CHECK (currency IN ('USD','EUR','UAH')),
    payment_status     TEXT NOT NULL CHECK (payment_status IN ('Authorized','Captured','Declined','Pending')),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE psp_transactions (
    psp_event_id       TEXT PRIMARY KEY,
    merchant_reference TEXT,
    event_type         TEXT NOT NULL CHECK (event_type IN ('Settled','Refunded','Reserve hold')),
    gross_amount       NUMERIC(12,2) NOT NULL,
    fee_amount         NUMERIC(12,2) NOT NULL DEFAULT 0,
    net_amount         NUMERIC(12,2) NOT NULL,
    currency           CHAR(3) NOT NULL
);

CREATE TABLE bank_statements (
    bank_transaction_id TEXT PRIMARY KEY,
    booking_date        DATE NOT NULL,
    amount              NUMERIC(12,2) NOT NULL,
    currency            CHAR(3) NOT NULL
);

ALTER TABLE internal_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE psp_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE bank_statements ENABLE ROW LEVEL SECURITY;
