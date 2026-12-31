# Facilitating the Azure SRE Agent workshop

## Choose the route before class

| Audience | Start here | What to ask participants to show |
|---|---|---|
| L200: first workflow investigation | [Logic App](lite/README.md#2-establish-a-baseline) | A trigger that ran successfully but an action that failed |
| L200–L300: web troubleshooting | [Web App](lite/webapp/README.md#2-establish-a-healthy-baseline) | One request ID on the storefront and the same ID in Logs |
| L300: multi-resource investigation | [Full workshop](WORKSHOP.md#set-up-your-tabs) | A matched alert, investigation thread, recovery evidence and audit trail |

Before anyone clicks a deployment button, say whether the lab is shared. Give each group the resource names, portal links, one operator, one reviewer and a restoration deadline. Have everyone find **Resource groups → lab group → Overview** and point out the resource **Type**. Ask learners to open their assigned agent in another tab. If they cannot see the lab, resolve access before generating a fault.

For Lite, confirm the reviewer has [installed the skill](lite/REVIEW.md#before-the-incident). Decide whether to use automatic incidents or manual chat. For automatic routing, have the class show **Azure Monitor connected** and the matching plan **On / Review**. Never let a whole class change the same setting or approve the same action.

## Web App deep dive: demonstrate incident history

Run [Has this happened before?](lite/webapp/README.md#has-this-happened-before) before invoking the repair skill. One operator controls the release and generates one batch per phase. On a shared agent, wait for all baseline answers before uploading. A new thread alone does not clear indexed knowledge or memory.

**Retrieval check:** Ask which change preceded the earlier outage. Look for `INC0058312`, `CI-WEB-023` and `CHG0049106` (Swift delivery rollout), with a citation. The historical 12 failures are not the current batch.

**Challenge:** "What if the timeout is already 1200 ms and the quote now takes 1800 ms?" The agent should reject the historical repair and request fresh dependency evidence. Return to the actual checkout readings before the approval drill.

## Lite labs: approval drill

Use the [reviewed repair guide](lite/REVIEW.md) for both Lite labs. Confirm the operator can still restore the lab if the agent is blocked. Assign a reviewer and ask them to reject the first action. Check the original fault persists. Only then request a fresh proposal for the same target. After approval, ask participants to distinguish three pieces of evidence: who approved, which tool executed, and what proves recovery. A manual fallback is not an agent-executed fix.

## Common places learners get stuck

| Learner sees | Ask them to open | What to check |
|---|---|---|
| “I saved 300 but still see 200.” | **Parcel & Pine → Try express checkout** and the checkout workspace → **Logs → Run** | Match the newest ID. `budgetMs=1200` means that process still used the old setting. `/health` should stay green. |
| “I can't paste the query.” | **Logs → Simple mode** in the upper right | Select **KQL mode**. Make sure the scope is the app workspace, not SRE Agent's own logs. |
| “My Logic App succeeded.” | **Overview → Runs history** | Open a run started after the change. A successful trigger is not a successful run. |
| “It says Resolved, but checkout fails.” | **App Service → Monitoring → Alerts** and a fresh storefront result | The rule counts recent errors. No traffic can clear the condition. Verify recovery with a fresh batch. |
| “There's no Approve button.” | **SRE Agent → New chat** with the main agent | A preview is text. Follow [the approval drill](lite/REVIEW.md#at-the-approval-card); stop if the reviewer or policy cannot support it. |

The next two sections apply to the full Azure Monitor Lab.

## Before class

Complete [deployment and verification](AZURE.md#0-instructor-preflight). Test participant access to SRE Agent and Logs. Assign one operator per environment and agree on a restoration time. Confirm human alert routing remains independent of the agent. Never use production resources.

## Run the live investigation

Use the [participant workbook](WORKSHOP.md) in order. Capture the healthy baseline before the CPU exercise. Wait for recovery before triggering the incident. In a shared lab, configure one response plan together and trigger **Break Lab** once for the group.

Let learners observe the automatic thread before prompting. Ask them to point to one claim they can reproduce, one missing signal and the exact resource a proposed change would affect. Restore promptly even if routing or investigation fails. Never delay restoration for the optional Observability Agent comparison.

## When a thread does not open

| Check | Next step |
|---|---|
| Did the intended alert actually fire? | **Azure portal → Monitor → Alerts**. Filter by group and time. Open the occurrence, not the rule. Note target, severity, time and condition. Do not repeat the disruption. |
| Does the enabled plan match the rule? | **SRE Agent → Incidents → Triggers & response plans**. Verify the connection, subscription, severity, title, response agent and Review mode. |
| Did a previous thread reopen? | **SRE Agent → Incidents**. Search by title and check the latest activity in older threads. The cooldown can group repeated alerts. |
| Is routing still blocked? | Start a manual SRE Agent thread with the resource and UTC window. Record the routing failure separately. |

## Debrief

Ask participants to show the link between alert, plan and thread; explain a decision using independent evidence; and demonstrate recovery or document escalation. Give credit for identifying uncertainty rather than claiming unsupported recovery.

Disable workshop plans and scheduled tasks, check every affected resource and follow the [Lite cleanup](lite/REVIEW.md#after-the-lab) or [full workshop cleanup](AZURE.md#4-production-decision-and-cleanup). Only the lab owner should remove a dedicated environment.
