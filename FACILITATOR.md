# Facilitating the Azure SRE Agent workshop

## Web App deep dive: demonstrate incident history

Run [Has this happened before?](lite/webapp/README.md#has-this-happened-before) before invoking the repair skill. One operator controls the release and generates one batch per phase. On a shared agent, wait for all baseline answers before uploading. A new thread alone does not clear indexed knowledge or memory.

**Retrieval check:** Ask which change preceded the earlier outage. Look for `INC0058312`, `CI-WEB-023` and `CHG0049106` (Swift delivery rollout), with a citation. The historical 12 failures are not the current batch.

**Challenge:** "What if the timeout is already 1200 ms and the quote now takes 1800 ms?" The agent should reject the historical repair and request fresh dependency evidence. Return to the actual checkout readings before the approval drill.

## Lite labs: approval drill

Use the [reviewed repair guide](lite/REVIEW.md) for both Lite labs. Confirm the operator can still restore the lab if the agent is blocked. Assign a reviewer and ask them to reject the first action. Check the original fault persists. Only then request a fresh proposal for the same target. After approval, ask participants to distinguish three pieces of evidence: who approved, which tool executed, and what proves recovery. A manual fallback is not an agent-executed fix.

The remaining steps apply to the full Azure Monitor Lab.

## Before class

Complete [deployment and verification](AZURE.md#0-instructor-preflight). Test participant access to SRE Agent and Logs. Assign one operator per environment and agree on a restoration time. Confirm human alert routing remains independent of the agent. Never use production resources.

## Run the live investigation

Use the [participant workbook](WORKSHOP.md) in order. Capture the healthy baseline before the CPU exercise. Wait for recovery before triggering the incident. In a shared lab, configure one response plan together and trigger **Break Lab** once for the group.

Let learners observe the automatic thread before prompting. Ask them to point to one claim they can reproduce, one missing signal and the exact resource a proposed change would affect. Restore promptly even if routing or investigation fails. Never delay restoration for the optional Observability Agent comparison.

## When a thread does not open

| Check | Next step |
|---|---|
| Did the intended alert actually fire? | Check the signal, scope and evaluation window. Do not repeat the disruption. |
| Does the enabled plan match the rule? | Verify severity, title, Azure Monitor subscription, response agent and Review mode. |
| Did a previous thread reopen? | Inspect existing incidents and cooldown. An already-fired alert is not a new trigger. |
| Is routing still blocked? | Start a manual SRE Agent thread with the resource and UTC window. Record the routing failure separately. |

## Debrief

Ask participants to show the link between alert, plan and thread; explain a decision using independent evidence; and demonstrate recovery or document escalation. Give credit for identifying uncertainty rather than claiming unsupported recovery.

Disable workshop plans and scheduled tasks, check every affected resource and follow the [cleanup guide](AZURE.md#4-production-decision-and-cleanup). Only the lab owner should remove a dedicated environment.
