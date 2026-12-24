# QUALITY GATES (what "done" and "releasable" mean)

A slice is DONE only when: `make verify` green with output pasted; all its Done-when boxes ticked with evidence; no new `x-contract-status: loose`; STATUS.md updated.
A phase is DONE only when every slice is done and the owner signs off after trying the Playwright journey by hand.

Hard thresholds (CI fails below):
- Unit coverage: kernel 95% lines (money/tax/idempotency 100% branches), modules 85%, web components 70%.
- Mutation testing (Stryker) on `packages/kernel` money/tax/rounding and refund/invoice services: score >= 80%.
- Integration: tenant-IDOR generator, authz matrix, forbidden-fields, idempotency, concurrency suites all green (SECURITY_TESTS.md).
- Performance (staging, synthetic data of 1 busy property): availability search p95 < 400 ms; create order p95 < 300 ms; KDS event to screen < 2 s; invoice finalize p95 < 500 ms; web first load < 200 KB JS gz.
- Security: 0 high/critical in dependency audit; ZAP baseline 0 high; gitleaks clean.
- Accessibility: axe-core 0 serious/critical on every shipped screen.
- Reliability: no flaky tests allowed on main (quarantine = incident).

"Zero bugs" is not measurable; these gates are. Remaining risk after gates: unknown unknowns, real-world payment/bank behaviours, legal/tax interpretation. That is why a staged pilot (test-mode gateway or cash-only, one property, owner watching) comes before live money.
