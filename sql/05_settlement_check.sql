SELECT
    (SELECT SUM(net_amount) FROM psp_transactions) AS expected_payout,
    (SELECT SUM(amount) FROM bank_statements) AS bank_amount,
    (SELECT SUM(net_amount) FROM psp_transactions)
      - (SELECT SUM(amount) FROM bank_statements) AS difference;
