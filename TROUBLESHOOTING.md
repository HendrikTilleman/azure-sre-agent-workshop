# Troubleshoot an Azure SRE Agent investigation

> Companion to the [web course](https://hendriktilleman.github.io/azure-sre-agent-workshop/). Start there.

## When a thread does not open

1. In **Azure portal → Monitor → Alerts**, filter by group and UTC interval. Open the occurrence, not the rule. Confirm the target, title, severity and monitor condition. Do not repeat the disruption.
2. In **SRE Agent → Incidents → Triggers & response plans**, check the subscription, Azure Monitor incident connection, enabled plan, severity, title, subagent and **Review** mode. Log Analytics access alone does not route incidents.
3. In **Incidents**, search for the title and check previous threads. A cooldown can group repeated firings. An already-fired alert is not a new trigger.
4. If still blocked, open **New chat → Deep investigation** and supply the exact resource and UTC window. Record this as a manual investigation. Restore your environment on time even if routing fails.

## When the signals disagree

| Symptom | Next check |
|---|---|
| Checkout still returns 200 | Select **Try express checkout** and match the newest ID in the [checkout workspace](lite/webapp/README.md#check-the-running-app). A runtime budget of 1200 ms means the change has not reached that process yet. |
| Logs are empty | Select the application workspace, not the agent's audit logs. Switch to **KQL mode**, check traffic, scope and time range, then allow for ingestion. |
| Trigger history looks healthy | In **Logic App → Overview → Runs history**, open a new run and inspect the first failed action. |
| The alert resolved but checkout still fails | Inactivity can clear the metric window. Verify new requests on both routes. |
| A historical ticket appears to match | Ask what to do if the timeout is already 1200 ms and quotes now need 1800 ms. The old repair cannot fix that. Return to actual telemetry before requesting a change. |
| No approval card appears | Check the main agent, [skill and tool policy](lite/REVIEW.md#before-the-incident). A text proposal is not an authorization request. Never weaken a policy. |
| The tool timed out | Reconcile tool status, Activity log and current state. Do not repeat a write or use a fallback until you know that nothing is pending. |

Keep the decision, actual action and recovery evidence separate. Follow the [small lab cleanup](lite/REVIEW.md#after-the-lab) or [Azure Observability Lab cleanup](AZURE.md#4-production-decision-and-cleanup).
