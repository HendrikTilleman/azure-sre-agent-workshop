# SRE Agent Lite | Why did order processing stop?

One Consumption Logic App processes a sample order every minute. One Azure Monitor rule watches for failed runs. You investigate a real failure with Azure SRE Agent, decide on a rollback and prove recovery. No Azure Monitor Lab download, VM, AKS, app build or external data source.

**Joining a session?** Ask for the resource group and agent name. Go straight to [the investigation](#2-establish-a-baseline). Only the operator deploys or changes the workflow.

## 1. Prepare the lab

Open [orders.json](orders.json) and select **Download raw file**. The template includes the Logic App and alert. Use an existing SRE Agent or [create one separately](https://learn.microsoft.com/azure/sre-agent/create-and-set-up).

[![Deploy now: Azure portal](../docs/deploy-now.svg)](https://portal.azure.com/#create/Microsoft.Template)

In Azure, choose **Build your own template in the editor → Load file → orders.json → Save**. Select your lab subscription and a new group in a region supporting Consumption Logic Apps. Review costs and select **Review + create → Create**. The workflow runs every minute until disabled or deleted.

Keep or edit the defaults for `workflowName` (`sre-lite-orders`), `alertName` (`sre-lite-orders-failed`) and `baselineDeploymentName` (`orders-baseline`). If you change names, substitute them in the prompts and alert filter below.

After deployment, open PowerShell from the workshop clone, select the subscription with `az account set --subscription <subscription-id>` and set `$rg` to the deployed group name. Set `$workflowName` to the **workflowName** deployment output, then skip to [check agent access](#check-agent-access).

### Manual deployment

Use an isolated Azure subscription and an existing lab SRE Agent, or [create an agent in the portal](https://learn.microsoft.com/azure/sre-agent/create-and-set-up). Keep the agent separate from the disposable workload group. **The template creates only the workflow and alert.** Agent setup, permissions and billing are separate. The workflow runs continuously until disabled or removed.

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

### Check agent access

Keep this session open. In [SRE Agent](https://sre.azure.com/), verify that the agent can read **only this lab group** for the exercise. If you skipped the optional Reader assignment in the launcher, have the scope owner grant access. Use **Review** mode. Automatic incident routing is separate.

<details>
<summary><strong>Optional: start the investigation automatically from the alert</strong></summary>

Before changing the feed, use an approved [Azure Monitor incident connection](https://learn.microsoft.com/azure/sre-agent/azure-monitor-alerts) in a dedicated subscription. It needs **Monitoring Contributor at subscription scope** for the connector identity. If that scope is unsuitable, skip this step and start a thread manually. Do not replace an existing incident connection.

In **Incidents > Triggers & response plans**, check for overlapping plans. Create one plan for Sev2, title contains `sre-lite-orders-failed`, and explicitly set **Review**. For a custom investigator, give it this instruction: *Compare the last good run to the first failure. Cite the failed action and the last change. Propose a rollback without executing it.* Select it as the response agent. Confirm the plan is active before continuing.

</details>

## 2. Establish a baseline

In Azure, open `sre-lite-orders` and wait for two successful runs in **Run history**. In a new SRE Agent thread, replace `<group>` with the printed group name:

> Inspect only `sre-lite-orders` in `<group>`. What starts this workflow? Show the latest successful runs and explain the alert threshold and time window. Cite evidence and identify any unavailable data. Make no changes.

Check one timestamp against Run history. If the agent cannot see the resource, verify scope and role propagation before proceeding.

## 3. Introduce the change

The operator records UTC time and deploys a new feed version. This updates only the workshop workflow, leaving the alert intact.

```powershell
az deployment group create -g $rg -n orders-release -f .\lite\orders.bicep --parameters "workflowName=$workflowName" feedVersion=v2 --query properties.provisioningState
```

Wait for a **Failed** run. In **Monitor > Alerts**, check for `sre-lite-orders-failed`. Metric ingestion and rule evaluation can take several minutes. If using a response plan, inspect the investigation before adding a prompt. Otherwise open a new thread and select **Deep investigation**:

> Investigate failed runs of `sre-lite-orders` in `<group>`. Compare the last success and first failure. Test whether the trigger stopped, an action failed, or a deployment changed the input. Cite the workflow definition, metric or run evidence and UTC times. Propose the smallest reversible correction. Do not execute it.

If run details are unavailable, give the agent the failed action's error text from Run history, not signed links. Note which findings required your help. Compare its diagnosis with the Activity Log. A successful deployment does not guarantee successful workflow runs.

<details>
<summary><strong>Instructor checkpoint: reveal after diagnosis</strong></summary>

The recurrence still fires. `Read_order` produces a string (`"three"`) rather than the integer `3`. `Validate_order` rejects the new payload. Reverting the feed restores the contract without weakening validation. The [RunsFailed metric](https://learn.microsoft.com/azure/azure-monitor/reference/supported-metrics/microsoft-logic-workflows-metrics) counts failed runs, not lost customer orders.

</details>

## 4. Restore and verify

Review the proposed change with the group. Do not approve unrelated writes. The operator restores the previous feed even if the investigation stalls:

```powershell
az deployment group create -g $rg -n orders-rollback -f .\lite\orders.bicep --parameters "workflowName=$workflowName" feedVersion=v1 --query properties.provisioningState
```

> Check the runs after the rollback. Show two fresh successful runs and compare RunsSucceeded and RunsFailed with the incident window. Is the alert resolved? Separate actions you suggested from actions the operator took.

Verify in Run history and Azure Monitor. The stateful alert can stay fired until failures age out of its five-minute window and healthy evaluations complete. Missing metrics alone are not proof of recovery. Review tool calls and usage in the agent thread. Record the cause, supporting evidence, rollback owner and recovery timestamps.

## 5. Clean up

Disable any lab response plan. Remove the temporary group scope from the agent. In the Azure portal, verify the subscription and exact `$rg` name, then delete **only** the disposable group containing the workflow and alert. Confirm removal. If keeping the group, disable the recurrence by disabling the Logic App and turn off the alert.

An agent in a separate group remains billable. Keep shared agents intact. If the agent was created solely for this session, ask its owner to remove it and review any remaining monitoring resources and temporary permissions. See [agent billing](https://learn.microsoft.com/azure/sre-agent/pricing-billing).
