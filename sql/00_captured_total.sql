SELECT SUM(amount) FROM internal_payments
WHERE payment_status = 'Captured';
