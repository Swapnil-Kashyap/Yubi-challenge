# Problem 1 – High-Precision Bond Pricing Engine

**Candidate Name:** Swapnil Kashyap
**Institution & Roll Identifier:** VIT Bhopal University | <ROLL NUMBER>
**GitHub Repository Link:** <REPO URL>
**Target Commit Hash:** <SHA>

## 1. Problem Definition
Given a term sheet (issue, maturity, coupon, frequency, day count, business-day rule) and a quote (clean price or yield), produce reproducible clean/dirty price, accrued interest, yield and risk numbers. The hard part is the conventions around the discounting formula: day counts, stubs, month-end rolls, holiday-adjusted pay dates and bad input. I read "price elasticity of demand" as the **yield elasticity of price**, d ln P / d ln y, since there is no demand curve to model. That is an assumption.

## 2. Solution Approach with use case
A user drops a CSV of term sheets and quotes and runs one command.
1. Each row is validated; a bad row gets an error string and never stops the batch.
2. The coupon schedule is built backward from maturity, with a short first stub if the issue date is off-cycle.
3. A settlement-dated cash-flow table is built once per bond.
4. A yield quote is priced; a price quote is solved for yield.
5. Output: clean, dirty, accrued, yield, Macaulay/modified duration, convexity, DV01, elasticity.

Trade-offs:
- **Exact rationals for schedules, floats for the hot loop.** Day-count fractions are `Fraction`s, so the float engine and a 50-digit Decimal reference engine use identical inputs.
- **Safeguarded Newton**: fast convergence, with a bracket that guarantees it.

## 3. User Interface Design
CLI only, CSV in and out; a rejected row keeps its `bond_id` and states the reason in `error`.

## 4. System Architecture & Technical Approach
With `f` coupons per year and cash flows `CF_k` at `t_k` periods from settlement:
`Dirty(y) = Σ CF_k (1 + y/f)^(-t_k)`, `t_k = (1 - elapsed) + k`, `Clean = Dirty - Accrued`.
`elapsed` is the share of the current (quasi-)period already run, using the bond's day-count numerator.

Modules: `daycount` (30/360 US, 30E/360, ACT/360, ACT/365F, ACT/ACT ISDA and ICMA), `schedule` (backward generation, EOM, FOLLOWING / MOD FOLLOWING), `bond` (validation, exact cash flows), `pricing` (price, risk, solver, Decimal reference, zero curve and z-spread), `engine` (batch IO).

Price is strictly decreasing in yield, so the root is unique. The solver brackets it, takes Newton steps with the analytic derivative, and bisects whenever a step leaves the bracket.

## 5. Invariants, Concurrency & Edge Conditions
Tested invariants:
- Yield = coupon on a coupon date prices at exactly 100, for every frequency.
- Dirty = clean + accrued; price strictly decreasing in yield.
- Yield → price → yield round-trips to 1e-9 on 500 random bonds across all six day counts.
- Float engine agrees with the Decimal reference to under 1e-9 on 150 random cases.
- Duration, convexity and DV01 match finite differences.
- Output is byte-identical across runs; a bad row never aborts a batch.

Edge cases: settlement on a coupon date, the day before maturity, Feb-29 and month-end rolls, short stub, zero coupon, negative yield, 40-year bond at extreme prices, settlement before issue or at/after maturity, `1 + y/f ≤ 0`, malformed dates and numbers, unknown conventions.
Concurrency: stateless engine, immutable bonds, so rows can be split across processes (not benchmarked).

## 6. Empirical Benchmarks & Performance Metrics
Environment: 2 vCPU x86_64 container, CPython 3.13, single thread. Data: `make bench`, seed 7, 16,802 random bonds (2–30y, mixed frequencies and day counts, settle 2024-06-14).

| Stage | Result |
|---|---|
| Schedule + table build | ~4,800 bonds/s |
| Yield → price | ~443,000 bonds/s |
| Price → yield | ~16,400 bonds/s |
| Price → yield latency | p50 49 µs, p95 160 µs, p99 201 µs |

The 43-row sample file runs in about 12 ms; all 34 tests pass in under 1 s. 
## 7. Trade-Off Analysis & Scalability Limits
- Exact `Fraction` arithmetic costs speed: table build is the slowest stage, so it breaks first at 10× load. Proposed (not implemented): cache tables per (bond, settle), vectorize the batch solve with NumPy, or move the core to Rust.
- The solver is next; rows are independent, so multiprocessing should scale it near-linearly.
- Not supported: ex-coupon periods, long stubs, money-market yield in the last coupon period, calendars beyond weekends plus supplied holidays.

## 8. AI Assistance Audit Log
Tool: Claude (Sonnet 5.5, Anthropic) for scaffolding, code and tests.
1. **Solver overflow.** The first bracket started at `y = -f(1 - 1e-9)`; for long bonds `exp(-t·ln(1e-9))` overflowed and crashed the batch with `OverflowError`. Fix: treat overflow as +∞ in `dirty_price`, plus a regression test.
2. **Vacuous tests.** Three assertions were drafted with `... or True` and could never fail. Replaced with real checks.
3. **Bad sample data.** The first sample file had many bonds maturing before settlement, so it tested little. The generator was fixed.
