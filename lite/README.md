# SRE Agent Lite | Why did order processing stop?

One Consumption Logic App processes a sample order every minute. One Azure Monitor rule watches for failed runs. You investigate a real failure with Azure SRE Agent, decide on a rollback and prove recovery. No Azure Monitor Lab download, VM, AKS, app build or external data source.

**Joining a session?** Ask for the workflow resource ID and agent name. Go straight to [the investigation](#2-establish-a-baseline). The operator introduces the fault. SRE Agent performs the repair after human review.

## 1. Prepare the lab

[![Deploy Logic App to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Forders.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2FcreateUiDefinition.json)

Choose a region supporting Consumption Logic Apps. For a new group, the wizard defaults to creating a billable SRE Agent in Sweden Central. If you started with the Web App, [select its existing lab group](../README.md#share-one-group-across-both-lite-labs) to add only the workflow and alert.

For a new agent, **Basics → Connect Azure Monitor and grant Monitoring Contributor on this subscription** configures incident ingestion. Only select this with administrator approval in a dedicated subscription. It requires subscription deployment and role assignment permissions and is off by default. Check names and costs before selecting **Review + create → Create**. The workflow runs every minute until disabled or deleted. Follow `incidentSetup` in **Deployment → Outputs** before introducing the fault.

Keep or edit the defaults for `workflowName` (`sre-lite-orders`), `alertName` (`sre-lite-orders-failed`) and `baselineDeploymentName` (`orders-baseline`). If you change names, substitute them in the prompts and alert filter below.

After deployment, open PowerShell from the workshop clone, select the subscription with `az account set --subscription <subscription-id>` and set `$rg` to the deployed group name. Set `$workflowName` to the **workflowName** deployment output, then skip to [check agent access](#check-agent-access).

### Manual deployment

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

### Check agent access

Keep this session open. Open the `agentPortal` deployment output or your existing [SRE Agent](https://sre.azure.com/). Confirm read access to this lab group and **Review** mode. If you reused an agent without granting access, ask the scope owner. Automatic incident routing is separate.

Read the actual workflow region before changing the feed. It can differ from the resource group's region.

```powershell
$workflowLocation = az resource show -g $rg --resource-type Microsoft.Logic/workflows -n $workflowName --query location -o tsv
if ($LASTEXITCODE -ne 0 -or !$workflowLocation) { throw 'Check the subscription, group and workflow name' }
```

### Connect Azure Monitor before triggering the incident

**Required for automatic investigation.** The template creates the alert rule but not the response plan. Telemetry connectors alone do not start investigations. If the subscription-level grant is unsuitable, start a manual chat instead.

1. In [SRE Agent](https://sre.azure.com/), open the lab agent → **Incidents → Triggers & response plans**. Confirm **Azure Monitor connected** for the lab subscription. If missing, select **Connect an incident platform → Azure Monitor → lab subscription → Save**. For a reused agent or missing permissions, see the [shared connection and IAM steps](webapp/README.md#connect-azure-monitor-before-triggering-the-incident). Keep an existing connection intact.
2. If needed, select **Builder → Agent Canvas → Create → Custom Agent**. Name it `orders-investigator`. Use the instructions: *Compare the last good run to the first failure. Cite the failed action and the last change. Propose a rollback without executing it.* Select **Create**.
3. Return to **Incidents → Triggers & response plans**. Check for overlapping filters, then select **Add an incident response plan** or **Create a response plan**. Name it `orders-review`, choose **Sev2 / Warning**, set **Title contains** to `sre-lite-orders-failed` or your `alertName` output, and select the lab investigator.
4. Set **Agent autonomy level → Review** explicitly. Select **Next → Last 7 days**, inspect the preview and select **Create**. An empty preview is normal for a new rule. Confirm **On** and **Review** before changing the feed.

## 2. Establish a baseline

Complete the [one-time skill and approval setup](REVIEW.md#before-the-incident). Save the healthy definition and the workflow resource ID. You need the **workflow** ID, not the alert, deployment or agent ID.

In Azure, open `sre-lite-orders` and wait for two successful runs in **Run history**. In a new SRE Agent thread, replace `<group>` with the printed group name:

> Inspect only `sre-lite-orders` in `<group>`. What starts this workflow? Show the latest successful runs and explain the alert threshold and time window. Cite evidence and identify any unavailable data. Make no changes.

Check one timestamp against Run history. If the agent cannot see the resource, verify scope and role propagation before proceeding.

## 3. Introduce the change

The operator records UTC time and deploys a new feed version. This updates only the workshop workflow, leaving the alert intact.

```powershell
az deployment group create -g $rg -n orders-release -f .\lite\orders.bicep --parameters "workflowName=$workflowName" "location=$workflowLocation" feedVersion=v2 --query properties.provisioningState
```

Wait for a **Failed** run. In **Monitor > Alerts**, check for `sre-lite-orders-failed`. Metric ingestion and rule evaluation can take several minutes. If using a response plan, inspect the investigation before adding a prompt. Otherwise open a new thread and select **Deep investigation**:

> Investigate failed runs of `sre-lite-orders` in `<group>`. Compare the last success and first failure. Test whether the trigger stopped, an action failed, or a deployment changed the input. Cite the workflow definition, metric or run evidence and UTC times. Propose the smallest reversible correction. Do not execute it.

If run details are unavailable, give the agent the failed action's error text from Run history, not signed links. Note which findings required your help. Compare its diagnosis with the Activity Log. A successful deployment does not guarantee successful workflow runs.

<details>
<summary><strong>Instructor checkpoint: reveal after diagnosis</strong></summary>

The recurrence still fires. `Read_order` produces a string (`"three"`) rather than the integer `3`. `Validate_order` rejects the new payload. Reverting the feed restores the contract without weakening validation. The [RunsFailed metric](https://learn.microsoft.com/azure/azure-monitor/reference/supported-metrics/microsoft-logic-workflows-metrics) counts failed runs, not lost customer orders.

</details>

## 4. Restore and verify

In the interactive Review thread, replace `<workflowId>` with the full resource ID. Include the investigation evidence if you changed threads.

> Use reviewed-repair for `<workflowId>`. Check the current definition against the failed run and healthy baseline. Show the exact correction, what must stay unchanged and how you will verify it. Preview only.

**Review reference, not a terminal step.** Compare the proposal with `reviewCommand` in the deployment outputs or this command:

```text
az resource update --ids "<workflowId>" --api-version 2019-05-01 --set properties.definition.actions.Read_order.inputs.quantity=3 --output none
```

Reject a string `"3"`, `--force-string`, schema changes, disabling the alert or a redeployment of the group. Follow the [deny, then approve exercise](REVIEW.md#at-the-approval-card). After the approved call, ask:

> Read back the value and type of quantity. Confirm validation is still enabled and show two successful runs that started after the change, with timestamps and run IDs. Report alert status separately.

Verify in Run history and Azure Monitor. The stateful alert can stay fired until failures age out of its five-minute window and healthy evaluations complete. Missing metrics alone are not proof of recovery. Compare the tool result with the workflow write in the Activity Log.

<details>
<summary>Operator fallback only if the agent cannot complete the repair</summary>

First cancel pending proposals and confirm the workflow is still broken, no repair is in flight and no unrelated changes would be overwritten. Only the operator may restore the workshop baseline:

```powershell
az deployment group create -g $rg -n orders-rollback -f .\lite\orders.bicep --parameters "workflowName=$workflowName" "location=$workflowLocation" feedVersion=v1 --query properties.provisioningState
```

Repeat the verification above. Record this as a manual rollback.

</details>

## 5. Clean up

Disable the orders response plan. **Keeping the Web App or adding it later?** Keep the group, agent, monitoring resources and permissions. Disable or remove only the orders workflow and its alert. The agent can still incur charges.

Delete the entire group only after both labs are finished and you have verified that everything in `$rg` is disposable. Before deleting the agent, have the administrator remove any lab-only Monitoring Contributor assignment at subscription scope when no remaining lab needs it. Group deletion does not remove subscription-scoped grants.

An agent in a separate group remains billable. Keep shared agents intact. If the agent was created solely for this session, ask its owner to remove it and review any remaining monitoring resources and temporary permissions. See [agent billing](https://learn.microsoft.com/azure/sre-agent/pricing-billing).
