# Azure SRE Agent | Participant workbook

**Full Azure Monitor Lab only.** For the two shorter labs, use [Logic App](lite/README.md) or [Web App](lite/webapp/README.md) instead. This workbook uses the full lab's application, virtual machines (VMs) and Azure Kubernetes Service (AKS) cluster.

### Set up your tabs

1. Get the subscription, resource group, agent name, Control Center URL, application telemetry resource and Log Analytics workspace name from your instructor. If you are hosting, complete the [readiness checklist](AZURE.md#ready-for-the-workshop) first.
2. **Azure:** Open [portal.azure.com](https://portal.azure.com/). Search for **Resource groups**, open your group and select **Overview**. Keep this list open. Use the **Type** column to distinguish **App Service** (the website) from **App Service plan** (the compute that hosts it).
3. **Control Center:** Open the instructor's URL or select the Control Center **App Service → Overview → Browse**. Expect the **Infra Health** tab. Select **Lab Operations** and sign in if prompted. Only the designated operator runs actions.
4. **SRE Agent:** Open [sre.azure.com](https://sre.azure.com/), select the assigned agent and check **Settings → Basics → Review**. In your notes, record UTC times for each exercise. A thread is the conversation containing the agent's investigation and tool results.

**Checkpoint:** You can identify your lab group and agent. If either is missing, check the directory shown under your profile and ask the instructor. Do not create another environment.

## 1. Establish a baseline

In **SRE Agent → New chat**, replace `<lab-rg>` with the assigned group name and select **Send**. A baseline is a sample of healthy activity. The p95 latency is the time within which 95% of observed requests finished.

> Inspect only `<lab-rg>`. For the last 15 complete minutes, report web request count, failure rate, p95 latency, VM availability and AKS workload health. Give UTC boundaries and the source for each value. List inaccessible sources separately. Do not make changes.

1. Expand a tool result in the thread. Ask for the resource, metric name, aggregation (for example **Average**) and UTC interval behind one figure.
2. In the Azure tab, select the matching VM → **Monitoring → Metrics**. Select **Percentage CPU → Average**. Set the time picker to the agent's interval. Ask for the VM's average CPU for that interval if it was not included.
3. Return to the group and open the application **Log Analytics workspace → Logs**. Close the query gallery if shown. Select **KQL mode** in the top-right mode menu. KQL is Azure's log query language. Paste the following and select **Run**:

```kusto
AppRequests
| where TimeGenerated > ago(15m)
| summarize Requests=count(), Failures=countif(Success == false),
    P95ms=percentile(DurationMs, 95) by AppRoleName
```

Each row represents one application role. Save the row for the lab app, the interval and the chat link. Log ingestion can lag. If no requests appear, confirm the workspace, ask the operator to generate traffic and wait for new rows. An empty result is not a zero failure rate.

**Checkpoint:** Can you distinguish a healthy resource from one the agent could not read?

## 2. Run a deep investigation

1. **Operator:** In **Control Center → Lab Operations → Simulate High CPU**, review both VM targets, confirm the lab group and approve once. Record the start time. A submitted job is not proof that CPU rose.
2. **Participants:** Reopen **VM → Monitoring → Metrics → Percentage CPU → Average**. Set **Last 30 minutes** and a one-minute interval. Click **Refresh**. Compare the two VMs with the baseline.
3. When CPU rises, open **SRE Agent → New chat**. Select the **Deep investigation** icon next to the message box, add the VM names and UTC start time, then send the prompt. Select **Yes** on the investigation request if prompted. Do not authorize a repair.

> Investigate the CPU change on the lab VMs. Compare increased request volume, a workload fault and operator activity. What changed first? Cite times and evidence for each conclusion. Is there measurable impact on requests? Do not change anything.

4. In Azure, select the VM → **Activity log**. Set the time range to the last hour, select **Refresh** and open the Run Command operation near your recorded time. Compare its timestamp with the chart. The operation alone doesn't prove customer impact.
5. Return to the **Logs** tab and rerun the baseline query. Compare failures and p95. In SRE Agent, open the investigation results and record one explanation the agent rejected and why. Turn off **Deep investigation** before your next chat.

**Checkpoint:** The load expires after about ten minutes. Wait for CPU to return near baseline. Do not submit a second load if the first chart is slow to update. **Restore Lab** does not stop this CPU exercise.

## 3. Configure incident response

In a shared environment, the instructor configures one plan while participants follow along. Do not create competing plans.

1. In the Azure portal, search for **Monitor → Alerts → Alert rules**. Filter by the lab subscription and group. Open an enabled application rule likely to fire during **Break Lab**. Note the exact rule name, target resource and severity. An alert rule is a definition; a fired alert is an occurrence.
2. In SRE Agent, open **Build + setup → Workflows → Agent Canvas** (or **Builder → Agent Canvas**). Select `amlab-app-investigator` if present. Otherwise select **Create → Custom Agent**, enter that name and paste the following under **Instructions**:

   > Investigate the affected lab application. Report the UTC impact window, request volume, failure rate and dependency evidence. Separate observed changes from hypotheses. State what you cannot verify. Propose a reversible mitigation with rollback and a recovery check. Do not execute changes.

3. Select **Create** for a new agent. Open **Incidents → Triggers & response plans**. Check for **Azure Monitor connected**. If missing, the instructor selects **Connect an incident platform → Azure Monitor**, chooses the lab subscription and selects **Save**. Stop if access is denied.
4. Inspect existing plans for matching filters first. If none matches, select **Add an incident response plan** or **Create a response plan**. Set **Name** to `amlab-app-alerts`, **Severity** to the rule's severity, **Title contains** to the rule name and **Response subagent** to `amlab-app-investigator`. The sample commonly uses Sev2 and `webapp`; your actual rule takes precedence.
5. Set **Agent autonomy level → Review** explicitly. Select **Next → Last 7 days**, review the matches and select **Create**. The plan should show **On** and **Review**.

**Checkpoint:** Predict which alert will open a thread and which agent will handle it. An empty preview may mean the rule has not fired yet. See the [official SRE Agent stage](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/docs/STAGE-SRE-AGENT.md) for platform routing and connector details.

## 4. Review an incident

**Operator only:** In **Control Center → Lab Operations**, locate **Restore Lab** before starting. Agree on a restoration time. Select **Break Lab**, review the targets and warning, confirm the lab group and approve once. Record the UTC start time. This disrupts the lab VMs, AKS frontend and test traffic.

1. **Azure:** Search for **Monitor → Alerts** (not **Alert rules**). Select the lab subscription, group and last hour. Select **Refresh**. Open a fired alert and note its title, target, severity and start time.
2. **SRE Agent:** Select **Incidents**, find the matching title and time, and open the thread. Note which plan and agent responded and what they found without a prompt. If missing, use the [routing checklist](FACILITATOR.md#when-a-thread-does-not-open). Label a manual investigation as manual.
3. **Azure:** From the lab group, open the application's **Application Insights → Investigate → Failures**. Choose the incident interval, select a failing operation and open a sample. Compare the request time with **Resource group → Activity log**. If no failed requests are present, note that gap rather than assuming every alert affected the app.
4. Ask the agent:

   > Which symptoms have separate causes? For each proposed change, show the affected resource, evidence, required permission, expected impact and rollback. Do not execute anything.

5. Explain which proposal you would approve or reject and why. Do not approve writes in this exercise. **Operator:** at the agreed time open **Control Center → Lab Operations → Restore Lab**. Check the targets and approve the restore. Track the job until it finishes. If its state is unclear, inspect the status before retrying. Do not wait for the agent to restore a degraded lab.

## 5. Verify recovery and audit the thread

Return to the incident thread after the operator restores the lab.

> Compare the original alert signals with the pre-incident baseline and the latest complete interval after restoration. Show request volume, errors, latency and workload health. Flag missing or delayed data. What still needs human attention?

1. In **Control Center → Infra Health**, check the affected resources. In **Azure → Logs**, rerun the section 1 query. Compare complete time windows with fresh traffic. A quiet dashboard without requests is insufficient.
2. In **Monitor → Alerts**, open the original alert and look for **Monitor condition: Resolved**. Acknowledging or closing an alert does not repair a resource. Record any signal that has not recovered.
3. **L300 audit:** In **SRE Agent → Monitor → Logs**, switch to **KQL mode**. This is the agent's Application Insights, not the lab application workspace. Run:

```kusto
customEvents
| where timestamp > ago(2h) and name == "AgentToolExecution"
| project timestamp, Thread=tostring(customDimensions.ThreadId), Tool=tostring(customDimensions.ToolName)
| order by timestamp desc
```

Match the thread and time to the investigation. In **Build + setup → Monitor → Agent consumption**, find the same thread. Which tool collected evidence? Which person initiated restoration?

**Deliverable:** a short incident handoff with the alert and thread IDs, UTC timeline, verified impact, supporting evidence, decision, actual operator action and recovery status. If recovery is incomplete, name the next owner and check.

## Optional: compare with Azure Copilot Observability Agent

Skip this exercise unless the [optional stage](AZURE.md#configure-the-lab) is deployed. No second fault is needed.

1. In the Azure portal, open the lab **Application Insights → Investigate → Failures**. Select the failed operation and open a sample's transaction details. Copy its operation ID and UTC timestamp.
2. In the **Control Center**, use **Open Observability Agent** if available, or ask the instructor for the link for that Application Insights resource. Open the correlated issue or start a chat. Ask: *For this operation ID and UTC interval, which request or dependency failed first? Cite the trace.* Compare it with the transaction details. If no matching trace exists, record the gap.
3. Give SRE Agent the verified trace ID, time window and finding in the original thread. Ask whether that evidence changes its diagnosis or mitigation. Compare the answers and note what each agent could substantiate. This is a manual handoff.

**Finish:** Send the handoff to your instructor through the agreed class channel. The lab owner handles [cleanup](AZURE.md#4-production-decision-and-cleanup).
