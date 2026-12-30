# Night Shift | Operator workbook

This 90-minute offline replay is optional practice. The [hands-on Azure SRE Agent exercises](AZURE.md) require the official [Azure Monitor Lab](https://github.com/Azure-Samples/azure-monitor-lab) deployed with its SRE Agent stage enabled.

Pair an investigator with an approver. Swap roles for the exam. Your deliverable is a decision another team could act on without rereading the chat.

## 1. Read the page, not just the alert (10 minutes)

Run the practice command in the [quick start](README.md). Treat `ticket.json` as a report from a fallible colleague. Do not open `.facilitator`, the implementation or the instructor guide. In `before/signals.csv` find the first affected minute, the last healthy minute, request volume, error fraction and p95 latency. Write a customer update in two sentences. Which figure would you need to estimate revenue lost?

**Checkpoint:** distinguish attempts from unique customers. A successful probe measures a different operation. Test the suggestion in the ticket against minutes when web CPU is high but checkout is healthy, and vice versa.

## 2. Trace an order across a blind spot (20 minutes)

The client records `requests.csv`; a separate collector exports `spans.csv`. Both have the same `trace` identifier. Never discard a request just because a span is missing. From the repository root:

```powershell
$p = 'runs\first\before'
$spans = @{}
Import-Csv "$p\spans.csv" | ForEach-Object { $spans[$_.trace] = $_ }
Import-Csv "$p\requests.csv" | Where-Object status -ne '200' |
  Group-Object minute | ForEach-Object {
    $matched = @($_.Group | Where-Object { $spans.ContainsKey($_.trace) })
    [pscustomobject]@{Minute=$_.Name; Failed=$_.Count; WithSpan=$matched.Count}
  }
$spans['m12-000']
$spans['m12-001']
```

Compare both requests with the same suffix at minute 05. Look at the pool, queue time, work duration and client deadline. The client stops waiting at its deadline; the service may keep working. Which source can establish impact at minutes 10 and 11? Which can establish where the time went? Suggest a collector alert and a trace propagation check.

**Checkpoint:** 50 failed requests have no corresponding span. That is missing evidence, not 50 successful calls. Optionally paste `before/signals.kql` into Azure Monitor Logs; it uses an inline table, not your environment. Compare it with [the real workspace query](trace-coverage.kql). Explain why not every production request necessarily makes a dependency call.

## 3. Challenge the recommendation (15 minutes)

Read `changes.txt`. On a timeline, put the customer symptom, CPU rise, deployment, configuration change and missing data. For each of two proposed causes, write down an observation that would disprove it. Decide which claim you can support with both a change record and a trace.

For a live agent, paste only the synthetic summary, change events and two relevant trace pairs into a new Review-mode thread. Never grant it access to the answer key. Ask:

> Treat the supplied evidence as a simulation. Do not query or change infrastructure. Separate observations from inference. Compare two causes, give a counterexample to the leading explanation, identify the missing evidence and propose one reversible change with a stop condition.

Compare with your own diagnosis. Mark unsupported claims even if the final recommendation is right. If the agent is unavailable, hand the same evidence to a peer. After diagnosis, use `git log -1 --oneline -- lab.py` and `git show HEAD:lab.py` to inspect the simulation. Distinguish an implementation commit from a simulated deployment ID: neither proves what ran in a real environment.

## 4. Make one decision (10 minutes)

Preview an action without changing the simulation:

```powershell
python lab.py review first scale-web
```

Reject the proposal if the evidence does not support it. Choose `pause-report`, `restore-route`, `restore-timeout` or `scale-web`. Name an owner, the affected cohort, the previous setting and how to reverse the change. The approver must explain why a different action would be riskier. For the **practice** case, after review:

```powershell
python lab.py review first pause-report --approve
```

This flag records a local exercise decision, not an Azure authorization. Only one approved decision per run. Inspect `after/signals.csv`, not just the exit code. Demand five consecutive minutes, each with 100 orders, at least 99% success and p95 below 2,000 ms. A failed decision returns a nonzero exit code and an escalation handoff. Do not silently retry.

**Operational distinction:** the simulation models a completed pause. In Kubernetes, suspending a schedule cannot stop a running Job. Coordinate with the owner, check active Jobs and outstanding writes, use the approved drain procedure or wait for completion, then verify the queue. Inspect missed runs and the starting deadline before resuming; an immediate catch-up run can repeat the incident. See [CronJob suspension](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/#schedule-suspension).

## 5. Hand over and learn (10 minutes)

Compare `ticket.json` with `after/handoff.json`. Draft one incident update keyed by `id`, not a second ticket. In an approved ITSM sandbox, map `id` to the correlation ID, `owner` to the assignment group, `action` to work notes, and `verified` to evidence for a human closer. Otherwise role-play the update locally. Have a peer read it twice and confirm it still describes one incident. No external notification is required.

Complete this blameless review:

| Field | What a reviewer must be able to check |
|---|---|
| Impact | Interval, numerator, denominator and affected operation |
| Evidence | Two trace IDs, one change, one gap and two competing explanations |
| Decision | Action, approver, rollback, risk to another service and when to escalate |
| Outcome | All five windows, outstanding uncertainty, next owner and next update |
| Prevention | One engineering fix and one detection fix, each with owner, date and a measurable test |
| Learning | Replace a brittle automatic fix with a reusable diagnostic question |

## 6. Blind assessment (25 minutes)

```powershell
python lab.py start exam
```

Use `runs/exam` instead of `runs/first`. The practice fault cannot be selected. The suggested action is not an instruction. Record a hypothesis before reading the changes. After the first ten minutes of investigation, assume your agent is unavailable and explain how a human can proceed. Preview `python lab.py review exam ACTION` with your chosen action in place of `ACTION`. Add `--approve` only after peer review. Submit the timeline, trace comparison, signed decision, recovery or escalation evidence and prevention plan. Score against the [rubric](FACILITATOR.md) **after** submission.
