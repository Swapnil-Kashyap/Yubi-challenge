# Yubi Challenge – Problem 1: Bond Pricing Engine

Deterministic bond pricer: day counts, coupon schedules, price ⇄ yield, risk measures, zero-curve z-spread.
Runtime has **no third-party dependencies**; only test tooling is pinned in `requirements.txt`.

## Run (one command, ~5 s)
```
make run
```
This creates a venv, installs the pinned test deps, runs the 34 tests, then prices `data/sample_bonds.csv` into `out/results.csv`.
Docker alternative: `make docker`.

Other commands: `make test`, `make bench`, or directly
`PYTHONPATH=src python -m bondpricer run --input my_bonds.csv --output out.csv`.

## Input columns
`bond_id, issue, maturity, coupon, freq, day_count, bdc, settle, quote_type, quote`
- dates ISO `YYYY-MM-DD`, `coupon` as decimal (`0.0725`)
- `day_count`: `30/360US, 30E/360, ACT/360, ACT/365F, ACT/ACTISDA, ACT/ACTICMA`
- `bdc`: `NONE, FOLLOWING, MODFOLLOWING`; `quote_type`: `yield` or `price` (clean)

## Execution flow
CSV row → validate → `Bond` (schedule) → `CashflowTable(settle)` → price or solve yield → risk → CSV.
A malformed row is reported in the `error` column and does not stop the batch.

## Layout
`src/bondpricer/` engine · `tests/` unit, edge-case and invariant tests · `SUBMISSION.md` write-up
