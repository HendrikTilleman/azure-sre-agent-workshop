# Instructor guide | Do not distribute with exam evidence

Use `python lab.py start team1 --case route` and `python lab.py start team2 --case deadline` for balanced groups. For a truly blind exercise, give participants only `before/`, `ticket.json` and `changes.txt`; operate the review command yourself. The local simulator is transparent, not tamper-resistant. Switch teams after the run and have reviewers reproduce the decision.

| Case | Discriminating evidence at minute 12 | Decision | Prevention |
|---|---|---|---|
| practice | `m12-000` waits 2,400 ms while `m12-001` waits 10 ms. The worker change precedes the timeouts. | Reporting: `pause-report` | Reserve interactive capacity and test concurrent batch work. |
| route | Failures are 503s in green; blue remains healthy with the same client budget. | Routing: `restore-route` | Compare success per destination before shifting more traffic. |
| deadline | Normal queue, blue pool, slow cohort takes longer than the new 100 ms deadline. The client returns 504 quickly. | Checkout: `restore-timeout` | Test timeout budgets against latency distributions before release. |

All incidents affect 125 of 500 attempts during minutes 10-14. The CPU spike precedes failures and ends while failures persist. Missing spans hide 50 failures but do not explain them. Fast failures can improve a latency chart while customers suffer. An incorrect action leaves 75% success, even when latency looks good. Correct mitigation restores 500 successful attempts over five minutes. Do not equate synthetic results to real capacity.

**Rubric:** award 0 (absent), 1 (asserted) or 2 (reproducible) for each: impact and interval; trace comparison and missing evidence; competing hypotheses; reversible decision and owner; verification or explicit escalation; prevention and handoff. Pass at 10/12 with full marks on decision and verification. A false closure is a mandatory retry. For a repeatable escalation drill, run a fresh practice case and approve `scale-web` in the simulation only.
