# How to run the build with Claude Opus

You are the owner. Opus builds one phase at a time from this pack. You approve between phases.

## One-time setup
1. Merge the `opus-ready` PR (or work on that branch). Install Claude Code in the repo root.
2. Put real choices in `docs/build/DECISIONS.md` for every REVIEW row you can answer (tax rates and invoice policy with your CA, hosting region, retention, messaging provider). Opus proceeds with defaults if you do not.
3. Create accounts when asked (not before): Razorpay test mode first; cloud project; error tracking.
4. Run `docs/build/schema/validate.sh` once yourself (needs PostgreSQL 15+) to see the baseline pass.

## Each phase
1. Write `APPROVED PHASES NN[,NN]` with the date in `docs/build/STATUS.md` (several at once for parallel tracks, see PLAN_2_WEEKS.md).
2. Start a fresh Claude Code session (cheap context). Prompt:
   `Read CLAUDE.md. Then do phase NN slice K from docs/build/phases/phase-NN.md. Stop after the PR and report the real verify output.`
3. Review the PR: diff, verify output, `STATUS.md` update, "NOT done" list. Merge to `main` yourself.
4. Repeat for the next slice. When all slices are done and Done-when boxes are checked with evidence, mark the phase DONE in STATUS.md.

## Saving credits
- One slice per session; clear context between slices. Opus reads only CLAUDE.md, STATUS.md, the phase file and screen digest.
- Never ask it to "read the whole repo". Never attach HTML screens; the digests exist for that.
- If a slice grows, split it; ask Opus to propose the split first.
- Ask for plans in 10 lines before coding on any slice touching money, auth or RLS.

## Pack tools
- `docs/build/tools/check_pack.py`: verifies the docs are consistent (permissions, paths, links, screens). Run after editing the pack.
- `docs/build/schema/validate.sh`: schema + isolation tests on a throwaway PostgreSQL (`SUPERUSER_URL=...`).
- OpenAPI validation: `python -m openapi_spec_validator docs/build/openapi/openapi.yaml`.

## Map
CLAUDE.md (rules) · STATUS.md (where we are) · READINESS.md · DECISIONS.md · ARCHITECTURE.md · DATABASE.md · BACKEND_LOGIC.md · QUALITY_GATES.md · SEED_DATA.md · SCAFFOLD.md · PLAN_2_WEEKS.md · runbooks/ · `../legal/` (drafts for your lawyer) · CONVENTIONS.md · BILLING.md · RBAC.md + rbac_matrix.csv · FRONTEND.md · phases/ · screens/ + SCREEN_MAP.csv · schema/ · openapi/ · security/ · `handoff/` = original specs (reference, not for routine reading).

## Things only you can do
Merchant/Razorpay account and KYC, GST/tax advice, legal review of terms/privacy notice/DPA with tenants, SMS DLT and WhatsApp sender approval, domain/DNS, cloud accounts and budget, pen test, pilot with a real property, decisions marked REVIEW.

## Parallel tracks (day 3 onward)
One worktree per track so sessions never collide:
```bash
git worktree add ../hos-hotel -b track/hotel main        # run Claude Code inside ../hos-hotel
git worktree add ../hos-restaurant -b track/restaurant main
git worktree add ../hos-backoffice -b track/backoffice main
```
Prompt per session (change phase/slice): `Read CLAUDE.md. You are the <Hotel> track. Do phase 04 slice K from docs/build/phases/phase-04.md. Touch only phase 04 files and operations (x-phase: 4). Stop after the PR and paste the real make verify output.`
Merge one PR at a time; each track rebases on `main` before opening the next PR.
