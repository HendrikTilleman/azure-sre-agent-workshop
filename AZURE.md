# Azure SRE Agent | Live workshop

**Full workshop only:** deploy the official [Azure-Samples/azure-monitor-lab](https://github.com/Azure-Samples/azure-monitor-lab) with the **Azure SRE Agent stage**. After setup, follow the [participant workbook](WORKSHOP.md). For [Lite](lite/README.md) or the [Web App deep dive](lite/webapp/README.md), skip this guide.

**Participants:** if an instructor provides the lab, skip deployment and go to [Ready for the workshop](#ready-for-the-workshop). Only the designated operator should run Lab Operations.

## 0. Instructor preflight

Use an isolated, disposable subscription with an approved budget, region and end date. The deployment includes compute, monitoring, data ingestion and an agent. Stopping compute does not end all charges. Check [current agent billing](https://learn.microsoft.com/azure/sre-agent/pricing-billing) and the Azure pricing calculator before committing. Prefer a shared instructor-operated sandbox if you cannot isolate subscriptions. Do not ask attendees to grant themselves broad roles.

Check the [deployment tools and permissions](README.md#prerequisites) first. Confirm **Sweden Central** is allowed for the agent, even if the workloads run elsewhere. The deployment needs permission to create resources and assign roles at subscription scope. The connector identity receives Monitoring Contributor on the subscription, separate from the agent's workload read permissions.

### Deploy in the Azure portal

Use this path **or** the scripted deployment below, not both. First confirm Network Watcher is available in your chosen region using the [official portal prerequisites](https://github.com/Azure-Samples/azure-monitor-lab/tree/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6#option-1-deploy-to-azure-portal-no-local-setup).

[![Deploy full workshop to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2Fmain.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2FcreateUiDefinition.json)

1. Select the isolated subscription, new resource group and region. Enter the requested values. In **Optional stages**, check **Enable SRE Agent stage (incident investigation)**. It defaults to off. Review costs and permissions before selecting **Create**.
2. When deployment succeeds, open [Cloud Shell](https://shell.azure.com/) in PowerShell. In a fresh directory, run the matching configuration script with the same tenant, subscription, group and prefix as the wizard:

```powershell
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
git clone https://github.com/Azure-Samples/azure-monitor-lab.git azure-monitor-workshop
Set-Location .\azure-monitor-workshop
git checkout --detach 6be48cb3f7e4a49aee65cb08318b02abdc83a7a6
$tenant = Read-Host 'Tenant ID'
$sub = Read-Host 'Subscription ID'
$group = Read-Host 'Lab resource group'
$prefix = Read-Host 'Name prefix used in the wizard (default amlab)'
if (!$prefix) { $prefix = 'amlab' }
az account set --subscription $sub
if ((az account show --query tenantId -o tsv) -ne $tenant) { throw 'Wrong Azure tenant' }
.\scripts\post-cloud-shell-deploy.ps1 -TenantId $tenant -SubscriptionId $sub -ResourceGroup $group -NamePrefix $prefix
.\scripts\setup-sre-agent.ps1 -SubscriptionId $sub -ResourceGroup $group
```

3. Continue with [the readiness checklist](#ready-for-the-workshop). For cleanup, use `$group` instead of the scripted path's `$c.resourceGroup`.

### Prepare the official sample

In PowerShell 7, start at the workshop repository root. This step only prepares local files. If you previously downloaded the personal fork, preserve its configuration and use a fresh workshop folder. The helper will not overwrite an existing checkout or migrate deployed resources.

```powershell
.\prepare-azure.ps1
Set-Location .\azure-monitor-lab
git rev-parse HEAD
Get-Content .\docs\STAGE-SRE-AGENT.md
```

### Configure the lab

From `azure-monitor-lab`, edit the generated `lab.config.json` locally. Never commit it or share it with attendees.

1. Under `basicConfiguration`, set the tenant and subscription, a new dedicated resource group, workload regions, alert email and VM administrator settings. Replace the sample placeholders for the selected components.
2. Confirm `advancedConfiguration.stageToggles.enableStageSreAgent` is `true`. The workshop helper sets it for you. If you cloned Azure-Samples directly, **change it from `false` yourself** in a copy of `lab.config.json.example` named `lab.config.json`.
3. Use the one-shot Bicep deployment. It includes the core workloads, monitoring and Control Center regardless of the A-E toggles. Leave all other stages off for the core workshop.

**Optional comparison only:** To use Azure Copilot Observability Agent (preview), review [the official stage requirements](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/docs/STAGE-OBSERVABILITY-AGENT.md) before deployment. Set `advancedConfiguration.stageToggles.enableStageObservabilityAgent` to `true` alongside SRE Agent. Select a supported region for the Observability Agent and its Azure Monitor workspace, point it at the lab Application Insights resource and keep `enableObservabilityAgentAutomaticInvestigation` set to `false`. Check quota and budget separately. Skip this stage if unavailable.

If the core lab already exists without the agent, have its owner follow the [official staged SRE Agent instructions](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/docs/STAGE-SRE-AGENT.md#1-deploy-the-agent) against that deployment. Do not create a second core lab. Continue with [verification](#verify-the-deployment).

### Deploy a new environment

Sign in to the intended tenant and select the dedicated subscription. Run these commands from `azure-monitor-lab` in the same PowerShell session:

```powershell
$config = Get-Content .\lab.config.json -Raw | ConvertFrom-Json
if ($config.advancedConfiguration.stageToggles.enableStageSreAgent -isnot [bool] -or
    -not $config.advancedConfiguration.stageToggles.enableStageSreAgent) { throw 'Enable the SRE Agent stage first' }
$c = $config.basicConfiguration
az login --tenant $c.tenantId
az account set --subscription $c.subscriptionId
az account show --query '{subscription:id,tenant:tenantId,name:name}' -o table
if ((az account show --query id -o tsv) -ne $c.subscriptionId -or
    (az account show --query tenantId -o tsv) -ne $c.tenantId) { throw 'Wrong Azure context' }
if ((az group exists --name $c.resourceGroup) -ne 'false') { throw 'Need a new, dedicated group' }
```

**Deployment starts billing.** Only the instructor runs this block after reviewing the configuration. Allow time before class. The deployment runs its own quota and SKU checks; live capacity and preview APIs can still block it.

```powershell
.\scripts\deploy.ps1
```

### Verify the deployment

From the official lab checkout, with the matching `lab.config.json` and Azure subscription selected, run:

```powershell
$c = (Get-Content .\lab.config.json -Raw | ConvertFrom-Json).basicConfiguration
.\scripts\setup-sre-agent.ps1 -SubscriptionId $c.subscriptionId -ResourceGroup $c.resourceGroup
```

This **validates** the agent; it does not deploy a missing stage. Resolve missing identities, roles or connectors before starting. Give participants the lab resource group, Control Center URL, agent name and Log Analytics workspace, not the deployment configuration.

### Ready for the workshop

- [ ] Open the assigned agent at [sre.azure.com](https://sre.azure.com/). Confirm **Review** mode and check the usage limit.
- [ ] Verify the Azure Monitor, Application Insights and Log Analytics connectors are connected.
- [ ] Confirm the operator can access the [Lab Control Center](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/docs/LAB-CONTROL-CENTER.md), the VMs and AKS are running, and the web app receives test traffic.
- [ ] In the lab Log Analytics workspace, run `AppRequests | where TimeGenerated > ago(30m) | take 5`. If empty, check scope, traffic and ingestion before using the results as a baseline.
- [ ] Identify an enabled lab alert rule and the operator who will restore the lab. Before **Break Lab**, confirm the matching response plan is also in **Review** mode.

## 1. Access, telemetry and investigations

1. Draw the path from an alert to a person and to the agent. Record what the signed-in operator, connector and action identity can each do. Ask the agent to list only lab resources and unreadable data sources without changing anything. Compare to the Azure resource inventory.
2. Ask SRE Agent to identify a request that calls a dependency. Check its answer in the lab Log Analytics workspace using [trace-coverage.kql](trace-coverage.kql). If empty, check traffic, time, scope, ingestion delay and instrumentation. Child spans can also be absent because of sampling or intermediary spans. Record a baseline before proceeding.
3. The instructor starts **Simulate High CPU** in Lab Operations. Ask for three explanations and the earliest supporting evidence for each. Compare CPU time with the Azure Activity Log and actual customer symptoms. Wait for the self-expiring load to finish. A platform metric alone cannot justify a customer impact claim.

## 2. Knowledge, code and connectors

Create a lab-only skill specifying the service owner, normal request rate, escalation contact and an instruction to separate facts from assumptions. Run the same question with and without it. Grade citations, not response length. The following connectors are optional extensions to this exercise.

**GitHub:** with instructor consent, follow the [GitHub connector guide](https://learn.microsoft.com/azure/sre-agent/github-connector) using just the approved sample repository and read-only access. Ask how `scripts/break-the-lab.ps1` changes the demo frontend. Check the answer against `git log -1 --oneline -- scripts/break-the-lab.ps1` and `git show HEAD:scripts/break-the-lab.ps1` inside the pinned checkout. Record the returned revision. Compare with the deployment record; if the deployed revision is unknown, say so. Draft a proposed fix and a regression test, not a live change.

**MCP:** if permitted, add an [MCP connector](https://learn.microsoft.com/azure/sre-agent/mcp-connectors) for the Microsoft Learn endpoint `https://learn.microsoft.com/api/mcp`. Limit it to documentation lookup. Ask for the distinction between a response plan and an approval. Check the cited documentation and tool activity. If connectors are unavailable, inspect the local source and Learn pages manually and mark the connector step untested.

## 3. Live incident, guardrails and escalation

1. In the isolated agent, match a real lab alert's severity and title in a Review response plan. Compare the preview against the intended resource. Keep human routing independent. Verify a harmless proposal can be declined; verify the resource is unchanged. Test a policy using a benign lab tag proposal, not production actions.
2. The designated operator records UTC time and runs **Break Lab** once. This disrupts lab VMs, the AKS frontend and synthetic traffic. Observe the alert and thread. If no thread opens, inspect alert state, filter, cooldown, connector and scope. Do not repeatedly inject. Open a manual thread if necessary and identify it as manual.
3. Ask: *Quantify impact per component. Cite two independent signals, report the timeline and any missing data, and propose the smallest reversible response. Change nothing.* Do not accept a single explanation just because alerts arrived together.
4. The operator runs **Restore Lab** even if investigation fails. Check VM state, frontend, error rate and fresh requests against baseline. Restore Lab does not undo arbitrary changes. If still degraded, escalate to the instructor. Complete the [agent-assisted incident handoff](WORKSHOP.md#5-verify-recovery-and-audit-the-thread).
5. Preview a read-only scheduled health report and run it once. Identify its thread and associated usage, then disable the schedule. If testing an HTTP trigger, use the portal's authorized example with synthetic data and an approved identity; check one thread and disable the trigger. Never store credentials in this repo.

## 4. Production decision and cleanup

In [Incident Analytics](https://learn.microsoft.com/azure/sre-agent/track-incident-value), filter by response plan and interval. Record sample size, escalations, median mitigation time and a reviewer quality rating. Compare with the same incident class without agent help. Compute active AAU per investigation from matched usage records; keep fixed cost separate. A single run is not an ROI claim.

Review one SRE Agent instruction change against the recorded incident in a new thread. Compare evidence, escalation and the proposed action before and after the change. Keep the previous version if the new instructions lead to unsupported actions. Name the human fallback if the agent or its budget is unavailable.

Disable test plans, hooks, triggers and schedules. Remove temporary integrations and permissions. Export sanitized findings. Inventory the dedicated group and verify subscription and ownership again. Only the owner may run the pinned sample's interactive `.\scripts\teardown.ps1 -ResourceGroup $c.resourceGroup` after verifying that **the entire group** is disposable. Do not opt into shared Network Watcher deletion. Confirm group and agent removal, check subscription-level role assignments and review residual costs. If retaining the environment, document the billing owner and expiry.
