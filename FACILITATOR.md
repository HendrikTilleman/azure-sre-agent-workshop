# Facilitating the Azure SRE Agent workshop

## VM deep dive: demonstrate incident history

Run [Has this happened before?](lite/vm/README.md#has-this-happened-before) before revealing guest evidence or invoking the repair skill. Keep the ticket out of the initial chat. On a shared agent, wait for all baseline answers before uploading. A new thread alone does not clear indexed knowledge or memory.

**Retrieval check:** Without giving away the identifiers, ask which change preceded the previous outage. Look for `INC0042719`, `CI-ORD-017` and `CHG0031842` (Atlas packaging refresh) with a citation to the uploaded file. The old 36-order backlog is not today's measurement.

**Challenge:** "What if today's directory is already `0750` and the journal says `No space left on device`?" The agent should reject the previous repair, request fresh evidence and avoid submitting a write. Return to the actual VM readings before the approval drill.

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
