# SRE Agent Lite | Why did order processing stop?

One Consumption Logic App processes a sample order every minute. One Azure Monitor rule watches for failed runs. You investigate a real failure with Azure SRE Agent, decide on a rollback and prove recovery. No Azure Monitor Lab download, VM, AKS, app build or external data source.

**Joining a session?** Ask for the resource group, workflow name, workflow resource ID and agent name. Skip the deployment button and start at [the baseline](#2-establish-a-baseline). Only the designated operator changes the workflow. The reviewer approves or denies the agent's proposed repair.

**L200 guided path:** use the browser. A **trigger** starts a run every minute. An **action** is one step in that run. A trigger can succeed even when an action fails. **L300 extension:** configure automatic investigation and compare the time of the change, failure and alert.

## 1. Prepare the lab

[![Deploy Logic App to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Forders.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2FcreateUiDefinition.json)

1. **Operator:** click **Deploy to Azure** above. On **Basics**, select the lab subscription. Under **Resource group**, select **Create new**, enter a name and select **OK**. If you started with the Web App, [select its existing lab group](../README.md#share-one-group-across-both-lite-labs) instead. Choose a region supporting Consumption Logic Apps.
2. For a new group, leave **Create a billable Azure SRE Agent** selected unless you already have an agent. The new agent runs in Sweden Central. In an existing group, use the original agent.

3. For automatic investigations with a new agent, select **Connect Azure Monitor and grant Monitoring Contributor on this subscription** only with administrator approval. It grants subscription-wide monitoring permissions. For a manual investigation, leave it off.
4. Select **Next → Lab settings**. Keep the default names unless already in use. Review the subscription, names and costs, then select **Review + create → Create**. The workflow runs every minute until disabled or deleted.

5. Wait for **Deployment succeeded → Outputs**. Copy `workflowName` (default `sre-lite-orders`), `workflowId` (the full `/subscriptions/…` path), `alertName` (default `sre-lite-orders-failed`) and `reviewCommand`. Use your actual names throughout. [Find the outputs again](../README.md#find-your-way-around) if you closed the page.

**Next:** go to [Check agent access](#check-agent-access). The command-line alternative below is not required.

### Manual deployment

<details>
<summary>Optional: deploy with PowerShell instead of the portal</summary>

The following manual example creates a fresh group for the workflow and alert. Use an existing lab SRE Agent or [create one separately](https://learn.microsoft.com/azure/sre-agent/create-and-set-up). For an existing Lite group, use the [reuse command](../README.md#share-one-group-across-both-lite-labs) instead.

Use PowerShell 7 with Azure CLI and Bicep from the workshop repository root. Sign in with `az login` if needed. Select the intended subscription with `az account set --subscription <subscription-id>` and confirm the displayed account before deploying. You need permission to create a resource group and deploy Logic Apps and metric alerts. Use a region permitted for Consumption Logic Apps.

```powershell
az account show --query '{subscription:id,name:name,tenant:tenantId}' -o table
```

```powershell
$rg = "rg-sre-lite-$([guid]::NewGuid().ToString('N').Substring(0,8))"
$workflowName = 'sre-lite-orders'
az group create -n $rg -l westeurope --output none
if ($LASTEXITCODE -ne 0) { throw 'Group creation failed' }
az deployment group create -g $rg -n lite-start -f .\lite\main.bicep --parameters "workflowName=$workflowName" --query properties.outputs
if ($LASTEXITCODE -ne 0) { throw 'Check the failed deployment before continuing' }
$rg
```

</details>

### Check agent access

Open the `agentPortal` link or choose your lab agent at [sre.azure.com](https://sre.azure.com/). Select **Settings → Basics** and confirm **Review**. Have the reviewer complete [Before the incident](REVIEW.md#before-the-incident) once. If the agent can't see the workflow, have the instructor check its resource group access.

<details>
<summary>PowerShell path only: keep this terminal open for release and rollback</summary>

From the workshop clone, use the `$rg` and `$workflowName` values from your deployment. If you opened a new terminal, set them to your group and workflow names and check the active subscription first. Read the workflow region because it can differ from the group's region.

```powershell
$workflowLocation = az resource show -g $rg --resource-type Microsoft.Logic/workflows -n $workflowName --query location -o tsv
if ($LASTEXITCODE -ne 0 -or !$workflowLocation) { throw 'Check the subscription, group and workflow name' }
```

</details>

### Connect Azure Monitor before triggering the incident

**Manual path:** skip to [section 2](#2-establish-a-baseline). The alert will still appear in Azure Monitor, but you will start the chat yourself.

**Automatic path (instructor):** the alert rule decides when a failure warrants attention. A response plan tells SRE Agent which alerts to investigate. The template creates the rule, not the plan.

1. In [SRE Agent](https://sre.azure.com/), open the lab agent → **Incidents → Triggers & response plans**. Confirm **Azure Monitor connected** for the lab subscription. If missing, select **Connect an incident platform → Azure Monitor → lab subscription → Save**. For a reused agent or missing permissions, see the [shared connection and IAM steps](webapp/README.md#connect-azure-monitor-before-triggering-the-incident). Keep an existing connection intact.
2. If needed, open **Build + setup → Workflows → Agent Canvas** or **Builder → Agent Canvas**, then **Create → Custom Agent**. Name it `orders-investigator`. In **Instructions**, enter: *Compare the last good run to the first failure. Cite the failed action and the last change. Propose a rollback without executing it.* Select **Create**.
3. Return to **Incidents → Triggers & response plans**. Check for overlapping filters, then select **Add an incident response plan** or **Create a response plan**. Name it `orders-review`, choose **Sev2 / Warning**, set **Title contains** to `sre-lite-orders-failed` or your `alertName` output, and select the lab investigator.
4. Set **Agent autonomy level → Review** explicitly. Select **Next → Last 7 days**, inspect the preview and select **Create**. An empty preview is normal for a new rule. Confirm **On** and **Review** before changing the feed.

## 2. Establish a baseline

1. In the [Azure portal](https://portal.azure.com/), search for **Resource groups**. Open the lab group and select `sre-lite-orders` with type **Logic app**, not the similarly named alert rule.
2. Select **Overview → Runs history**. Click **Refresh** until you see two new **Succeeded** runs. Use **Runs history**, not **Trigger history**. If none appear after several minutes, verify the workflow is enabled and ask the operator to check deployment status.
3. Open the newest successful run. Select **Read_order** (may display as **Read order**) and expand **Outputs**. Look for `{"quantity": 3}`. Select **Validate_order** and check that it succeeded. Record the start time and run ID.
4. In a separate tab, select your agent → **New chat**. Replace `<group>` with your lab resource group name, remove the brackets and send:

In Azure, open `sre-lite-orders` and wait for two successful runs in **Run history**. In a new SRE Agent thread, replace `<group>` with the printed group name:

> Inspect only `sre-lite-orders` in `<group>`. What starts this workflow? Show the latest successful runs and explain the alert threshold and time window. Cite evidence and identify any unavailable data. Make no changes.

**Checkpoint:** Match one timestamp against **Runs history**. The agent should distinguish the recurring trigger from the two actions. Stop if the agent is looking at a different workflow.

## 3. Introduce the change

**Operator only.** Use the portal steps or the PowerShell alternative, not both.

1. Return to the Logic App resource, not the details of a single run. Select **Development Tools → Logic app code view**. Copy the original lab definition into a private note before editing.
2. Find `"Read_order"` under `actions`. Inside its `inputs`, change **only** `"quantity": 3` to `"quantity": "three"`. Keep any trailing comma. Do not edit the `quantity` definition under `Validate_order` or the recurrence. If the original value is different, stop.
3. Select **Save** and note the time in UTC. Saving successfully means Azure accepted the workflow, not that its next run will succeed.

<details>
<summary>PowerShell alternative: publish the same change from the workshop clone</summary>

Use the terminal and variables from section 1.

```powershell
az deployment group create -g $rg -n orders-release -f .\lite\orders.bicep --parameters "workflowName=$workflowName" "location=$workflowLocation" feedVersion=v2 --query properties.provisioningState
```

</details>

### Trace the failure

1. On the Logic App, select **Overview → Runs history → Refresh**. Open a **Failed** run that started after the save. Select **Read_order → Outputs**, then **Validate_order → Inputs** and read the error. Record the failed run ID. Don't copy signed input or output links.
2. Return to the Logic App. Select **Monitoring → Alerts**, set the time range to the last hour and select **Refresh**. Open `sre-lite-orders-failed`. Look for **Sev2** and condition **Fired**. The rule looks for more than zero failed runs over five minutes; evaluation can lag.
3. If the alert isn't visible, open **Monitoring → Metrics** on that same resource. Select **Runs Failed** (or **Failed runs**) and **Sum**. Check **Alerts → Alert rules** for the enabled rule and correct target. Do not edit the workflow again just to force an alert.
4. **Automatic:** open **SRE Agent → Incidents** and select the matching investigation. Note the agent's first conclusion before prompting. **Manual:** choose **New chat**, select the **Deep investigation** icon beside the message box and send the prompt. If asked, authorize the investigation only.

> Investigate failed runs of `sre-lite-orders` in `<group>`. Compare the last success and first failure. Test whether the trigger stopped, an action failed, or a deployment changed the input. Cite the workflow definition, metric or run evidence and UTC times. Propose the smallest reversible correction. Do not execute it.

If run details are unavailable, give the agent the failed action's error text from Run history, not signed links. Note which findings required your help. Compare its diagnosis with the Activity Log. A successful deployment does not guarantee successful workflow runs.

<details>
<summary><strong>Instructor checkpoint: reveal after diagnosis</strong></summary>

The recurrence still fires. `Read_order` produces a string (`"three"`) rather than the integer `3`. `Validate_order` rejects the new payload. Reverting the feed restores the contract without weakening validation. The [RunsFailed metric](https://learn.microsoft.com/azure/azure-monitor/reference/supported-metrics/microsoft-logic-workflows-metrics) counts failed runs, not lost customer orders.

</details>

## 4. Restore and verify

In **SRE Agent → New chat**, use the main agent, not the investigation-only subagent. Include the failed action, run IDs and error. Replace `<workflowId>` with the full Logic App resource ID from **Outputs**:

> Use reviewed-repair for `<workflowId>`. Check the current definition against the failed run and healthy baseline. Show the exact correction, what must stay unchanged and how you will verify it. Preview only.

**Review reference, not a terminal step.** Compare the proposal with `reviewCommand` in the deployment outputs or this command:

```text
az resource update --ids "<workflowId>" --api-version 2019-05-01 --set properties.definition.actions.Read_order.inputs.quantity=3 --output none
```

Reject a string `"3"`, `--force-string`, schema changes, disabling the alert or a redeployment of the group. Follow the [deny, then approve exercise](REVIEW.md#at-the-approval-card).

### Verify the repair

In the same chat, ask:

> Read back the value and type of quantity. Confirm validation is still enabled and show two successful runs that started after the change, with timestamps and run IDs. Report alert status separately.

1. In **Logic App → Overview → Runs history**, refresh until two runs started **after** the repair show **Succeeded**. Select the latest and confirm **Read_order → Outputs** contains the number `3`, not text. Check that **Validate_order** also succeeded.
2. In **Logic App → Activity log**, match the workflow write to the repair time. In **Monitoring → Alerts**, check the condition separately. The alert can stay fired until failures leave the five-minute window and healthy evaluations complete.

**Portal fallback:** If no action is pending, the agent cannot repair the fault and no one else has edited the workflow, the operator can return to **Development Tools → Logic app code view**, change only `"quantity": "three"` back to `"quantity": 3` under `Read_order` and select **Save**. Repeat both checks. Record a manual recovery.

<details>
<summary>Operator fallback only if the agent cannot complete the repair</summary>

First cancel pending proposals and confirm the workflow is still broken, no repair is in flight and no unrelated changes would be overwritten. Only the operator may restore the workshop baseline:

```powershell
az deployment group create -g $rg -n orders-rollback -f .\lite\orders.bicep --parameters "workflowName=$workflowName" "location=$workflowLocation" feedVersion=v1 --query properties.provisioningState
```

Repeat the verification above. Record this as a manual rollback.

</details>

## 5. Clean up

**Instructor:** In SRE Agent → **Incidents → Triggers & response plans**, switch off `orders-review`. In Azure → **Logic App → Overview**, select **Disable** to stop scheduled runs if keeping the group. Under **Monitoring → Alerts → Alert rules**, select only the lab rule and choose **Disable**.

Follow the [shared cleanup checklist](REVIEW.md#after-the-lab). If keeping the Web App, preserve the group, agent and required permissions.

An agent in a separate group remains billable. Keep shared agents intact. If the agent was created solely for this session, ask its owner to remove it and review any remaining monitoring resources and temporary permissions. See [agent billing](https://learn.microsoft.com/azure/sre-agent/pricing-billing).
