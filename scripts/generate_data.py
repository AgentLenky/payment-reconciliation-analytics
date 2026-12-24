"""Creates synthetic payment data with known, deliberately planted errors."""
import csv
import random
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

DATA_DIR = Path(__file__).resolve().parent.parent / "data"

random.seed(42)  # same data on every run
N = 1000

def money(x):
    return Decimal(x).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)

internal, psp, answers = [], [], []
event = 0

def add_event(ref, kind, gross, fee):
    global event
    event += 1
    psp.append([f"EV{event:05}", ref, kind, gross, fee, gross - fee, "USD"])

# 10 payments missing in the PSP report and 10 with an overcharged fee
picked = random.sample(range(1, N + 1), 200)
missing, overcharged = set(picked[:10]), set(picked[10:20])
refunded = set(picked[20:])

settled_total = Decimal("0")
for i in range(1, N + 1):
    ref = f"ORD{i:05}"
    amount = money(random.randint(500, 50000)) / 100
    planted = i in missing or i in overcharged
    status = "Captured" if planted or random.random() > 0.1 else "Declined"
    internal.append([f"TX{i:05}", ref, amount, "USD", status])

    if status == "Declined":
        continue
    if i in missing:
        answers.append(["Missing in PSP", ref, amount])
        continue

    fee = money(amount * Decimal("0.029") + Decimal("0.30"))
    if i in overcharged:
        fee += Decimal("0.50")
        answers.append(["Fee overcharge", ref, Decimal("0.50")])
    add_event(ref, "Settled", amount, fee)
    settled_total += amount
    if i in refunded:
        add_event(ref, "Refunded", -amount, Decimal("0"))

add_event("", "Reserve hold", -money(settled_total * Decimal("0.05")), Decimal("0"))

# the bank receives 25.00 less than the PSP report says
gap = Decimal("25.00")
payout = sum(row[5] for row in psp)
bank = [["BNK001", "2026-12-22", payout - gap, "USD"]]
answers.append(["Payout difference", "", gap])

def save(name, header, rows):
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    with open(DATA_DIR / name, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(header)
        writer.writerows(rows)

save("internal_payments.csv",
     ["transaction_id", "merchant_reference", "amount", "currency", "payment_status"], internal)
save("psp_transactions.csv",
     ["psp_event_id", "merchant_reference", "event_type", "gross_amount",
      "fee_amount", "net_amount", "currency"], psp)
save("bank_statements.csv",
     ["bank_transaction_id", "booking_date", "amount", "currency"], bank)
save("expected_exceptions.csv", ["issue", "merchant_reference", "amount"], answers)
print(f"Payments: {len(internal)}, PSP events: {len(psp)}, planted errors: {len(answers)}")
