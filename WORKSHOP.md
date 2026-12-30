# Azure SRE Agent | Participant workbook

Complete the [readiness checklist](AZURE.md#ready-for-the-workshop), then open your assigned agent at [sre.azure.com](https://sre.azure.com/). Use only the designated lab. Keep the agent and each response plan in **Review** mode. Only the designated operator runs Lab Operations.

## 1. Establish a baseline

Open a new thread. Replace `<lab-rg>` with the assigned resource group.

> Inspect only `<lab-rg>`. For the last 15 complete minutes, report web request count, failure rate, p95 latency, VM availability and AKS workload health. Give UTC boundaries and the source for each value. List inaccessible sources separately. Do not make changes.

Open a tool result in the thread. Compare one reported metric with Azure Monitor using the same resource, aggregation and interval. If they differ, ask the agent for its query and check the filters. Save the baseline interval and thread ID.

**Checkpoint:** Can you distinguish a healthy resource from one the agent could not read?

## 2. Run a deep investigation

The operator selects **Simulate High CPU** in Lab Operations. When the spike appears in Metrics, turn on **Deep investigation** in a new SRE Agent thread.

> Investigate the CPU change on the lab VMs. Compare increased request volume, a workload fault and operator activity. What changed first? Cite times and evidence for each conclusion. Is there measurable impact on requests? Do not change anything.

Inspect the agent's hypotheses. Compare its explanation with the Azure Activity Log and the request baseline. Ask what would disprove its leading explanation. Capture a rejected hypothesis and its evidence, then turn off deep investigation. Wait for the temporary load to end before continuing.

## 3. Configure incident response

In a shared environment, the instructor configures one plan while participants follow along. Do not create competing plans.

1. Open **Builder > Agent Canvas**. Create or inspect the lab's `amlab-app-investigator` custom agent. Use these instructions for a new agent:

   > Investigate the affected lab application. Report the UTC impact window, request volume, failure rate and dependency evidence. Separate observed changes from hypotheses. State what you cannot verify. Propose a reversible mitigation with rollback and a recovery check. Do not execute changes.

2. Open **Incidents > Triggers & response plans**. Confirm Azure Monitor is connected to the correct subscription. Identify an enabled lab alert rule. Check for existing plans that already match it.
3. Create or inspect a plan targeting that rule. The sample uses `webapp` and Sev2 for application alerts. Use the **actual** title and severity in your lab. Select the custom agent, set the plan explicitly to **Review**, preview matching incidents and confirm the saved plan is enabled.

**Checkpoint:** Predict which alert will open a thread and which agent will handle it. An empty preview may mean the rule has not fired yet. See the [official SRE Agent stage](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/docs/STAGE-SRE-AGENT.md) for platform routing and connector details.

## 4. Review an incident

The operator records the UTC start time and runs **Break Lab** once. This disrupts the lab VMs, AKS frontend and test traffic. Keep **Restore Lab** available throughout the exercise.

1. Find the fired Azure Monitor alert. Follow it into SRE Agent and record the response plan, agent and thread ID. Before adding a prompt, note what the agent found unaided.
2. Check one finding against Application Insights and another against the Activity Log or AKS events. If no automatic thread appears, use the [routing checklist](FACILITATOR.md#when-a-thread-does-not-open). Label a manually started investigation as manual.
3. Ask the agent:

   > Which symptoms have separate causes? For each proposed change, show the affected resource, evidence, required permission, expected impact and rollback. Do not execute anything.

4. Explain which proposal you would approve or reject and why. Decline unneeded writes. The designated operator uses **Restore Lab** for recovery, even if the agent cannot finish. Do not wait for an agent response to restore a degraded lab.

## 5. Verify recovery and audit the thread

Return to the incident thread after the operator restores the lab.

> Compare the original alert signals with the pre-incident baseline and the latest complete interval after restoration. Show request volume, errors, latency and workload health. Flag missing or delayed data. What still needs human attention?

Confirm fresh traffic, healthy workloads and alert resolution independently. A quiet dashboard without requests is insufficient. Check the agent's **Monitor > Logs** and consumption view for the thread. Identify at least one tool invocation and distinguish an agent recommendation from the operator's restoration.

**Deliverable:** a short incident handoff with the alert and thread IDs, UTC timeline, verified impact, supporting evidence, decision, actual operator action and recovery status. If recovery is incomplete, name the next owner and check.

## Optional: compare with Azure Copilot Observability Agent

Skip this exercise unless the [optional stage](AZURE.md#configure-the-lab) is deployed. No second fault is needed.

1. In Azure Monitor, open the Observability Agent for the lab Application Insights resource. Use the same UTC interval and failed operation from the SRE Agent investigation. If available, open the correlated issue. Keep deep investigation manual.
2. Ask which request or dependency failed first and what trace supports that conclusion. Check the operation ID in Application Insights. If no matching trace exists, record the gap.
3. Give SRE Agent the verified trace ID, time window and finding in the original thread. Ask whether that evidence changes its diagnosis or mitigation. Compare the answers and note what each agent could substantiate. This is a manual handoff.
