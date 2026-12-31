# Azure SRE Agent | Live workshop

**Full workshop only:** deploy the official [Azure-Samples/azure-monitor-lab](https://github.com/Azure-Samples/azure-monitor-lab) with the **Azure SRE Agent stage**. After setup, follow the [participant workbook](WORKSHOP.md). For [Lite](lite/README.md) or the [Web App deep dive](lite/webapp/README.md), skip this guide.

**Participants:** if an instructor provides the lab, skip deployment and go to [Ready for the workshop](#ready-for-the-workshop). Only the designated operator should run Lab Operations.

**Instructors:** choose one route. For the browser route, complete [Deploy in the Azure portal](#deploy-in-the-azure-portal), including the Cloud Shell step, then skip to the checklist. For local PowerShell, start at [Prepare the official sample](#prepare-the-official-sample). If the environment already exists, [verify it](#ready-for-the-workshop) rather than creating a second copy.

## 0. Instructor preflight

Use an isolated, disposable subscription with an approved budget, region and end date. The deployment includes compute, monitoring, data ingestion and an agent. Stopping compute does not end all charges. Check [current agent billing](https://learn.microsoft.com/azure/sre-agent/pricing-billing) and the Azure pricing calculator before committing. Prefer a shared instructor-operated sandbox if you cannot isolate subscriptions. Do not ask attendees to grant themselves broad roles.

Check the [deployment tools and permissions](README.md#prerequisites) first. Confirm **Sweden Central** is allowed for the agent, even if the workloads run elsewhere. The deployment needs permission to create resources and assign roles at subscription scope. The connector identity receives Monitoring Contributor on the subscription, separate from the agent's workload read permissions.

### Deploy in the Azure portal

Use this path **or** the scripted deployment below, not both. First confirm Network Watcher is available in your chosen region using the [official portal prerequisites](https://github.com/Azure-Samples/azure-monitor-lab/tree/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6#option-1-deploy-to-azure-portal-no-local-setup).

[![Deploy full workshop to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2Fmain.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2FcreateUiDefinition.json)

1. Click **Deploy to Azure**. On **Basics**, select the approved subscription. Select **Resource group → Create new** and use a dedicated name. Pick the region you checked for Network Watcher. Note the group and name prefix (default `amlab`). Enter a lab alert address and the requested administrator details. Never put passwords in workshop notes.
2. Review **Workloads** and **Monitoring & cost**. Under **Optional stages**, check **Enable SRE Agent stage (incident investigation)**. It defaults to off. The Observability Agent is a different stage; leave it off unless teaching the optional comparison.
3. Select **Review + create**, verify the subscription, resources and charges, then **Create**. Wait for success. If a deployment fails, open **Deployment details** and select the failed operation. Check what already exists before retrying.
4. Find the subscription ID in **Azure portal → Subscriptions → your subscription → Overview**. Find the tenant ID under **Microsoft Entra ID → Overview**. These IDs identify the subscription and directory; neither is the group name.
5. Open [Cloud Shell](https://shell.azure.com/) or click the **`>_`** icon in the Azure portal header. Choose **PowerShell**, not Bash. Select the same subscription if prompted. Run this block once in a directory that does not already contain `azure-monitor-workshop`. The script finishes configuring the deployed lab.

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

**Checkpoint:** the setup script reports the agent and access checks. If validation fails, stop and resolve the reported prerequisite. Continue with [the readiness checklist](#ready-for-the-workshop), not the local deployment below. For cleanup, use `$group` instead of `$c.resourceGroup`.

### Prepare the official sample

**Local deployment only.** Open PowerShell 7 and [clone the workshop](README.md#deploy-the-lab) if necessary. Run the following from the folder containing `prepare-azure.ps1`. If you already ran the helper, skip the first line. This step prepares local files; it does not deploy resources. The helper will not overwrite an existing checkout.

```powershell
.\prepare-azure.ps1
Set-Location .\azure-monitor-lab
git rev-parse HEAD
Get-Content .\docs\STAGE-SRE-AGENT.md
```

### Configure the lab

In the downloaded `azure-monitor-lab` folder, open `lab.config.json` in a text editor (on Windows, `notepad .\lab.config.json`). Edit the generated file, not the `.example` file. Save it locally. Never commit it or share it with attendees.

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

| Open | Check before proceeding |
|---|---|
| [Azure portal](https://portal.azure.com/) → search **Resource groups** → lab group → **Overview** | Find the two virtual machines, Kubernetes service, application **App Service**, **Application Insights** and **Log Analytics workspace**. Record the application workspace name, not the agent's own log destination. |
| Control Center **App Service → Overview → Browse** | **Infra Health** opens. Select **Lab Operations → Sign In** with the approved operator account. If the lab is stopped, the operator reviews and approves **Start Lab** and waits for completion. [See the sample's screenshots](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/docs/LAB-CONTROL-CENTER.md). |
| Control Center → **Customer app** | Browse a few pages. If traffic is missing, the operator can use **Lab Operations → Generate Customer Traffic**, review the target and approve a small run once. |
| Application **Log Analytics workspace → Logs** | Close the query gallery, choose **KQL mode** at the top right, paste `AppRequests \| where TimeGenerated > ago(30m) \| take 5` and select **Run**. Expect recent requests. If empty, verify the workspace and wait for ingestion. |
| [SRE Agent](https://sre.azure.com/) → lab agent → **Settings → Basics** | Check **Review**. Under **Build + setup → Monitor → Agent consumption**, check the active usage limit. |
| SRE Agent → **Builder → Connectors** | Verify Application Insights and Log Analytics. Separately check **Incidents → Triggers & response plans → Azure Monitor connected**. If absent, follow the [response plan steps](WORKSHOP.md#3-configure-incident-response). |

**Handoff:** Give learners the group name, Control Center URL, agent name, application workspace and Application Insights names. Name the operator and restoration deadline. Start the [participant workbook](WORKSHOP.md#1-establish-a-baseline). Do not run **Break Lab** before the response plan is **On** and **Review**.

## 1. Access, telemetry and investigations

**Instructor notes for the workbook.** Sections 1–3 below are teaching notes, not an instruction to repeat the live faults. Run each fault once from the [workbook](WORKSHOP.md).

1. Draw the path from an alert to a person and to the agent. Record what the signed-in operator, connector and action identity can each do. Ask the agent to list only lab resources and unreadable data sources without changing anything. Compare to the Azure resource inventory.
2. Ask SRE Agent to identify a request that calls a dependency. Open [trace-coverage.kql](trace-coverage.kql) → **Raw** and copy it. In the application **Log Analytics workspace → Logs → KQL mode**, paste it and select **Run**. `WithoutDirectChild` counts requests with no directly linked dependency record. That can be normal, or due to sampling or intermediary spans. The query excludes the newest five minutes. Check traffic and scope before interpreting empty results.
3. The instructor starts **Simulate High CPU** in Lab Operations. Ask for three explanations and the earliest supporting evidence for each. Compare CPU time with the Azure Activity Log and actual customer symptoms. Wait for the self-expiring load to finish. A platform metric alone cannot justify a customer impact claim.

## 2. Knowledge, code and connectors

**L300 extension:** In SRE Agent → **New chat**, ask *Who owns this service and what is its usual request volume?* Save the response. Go to **Build + setup → Workflows → Agent Canvas → Create → Skill**. Name it `lab-service-context`. Enter the lab owner, baseline request rate, escalation contact and an instruction to separate facts from assumptions. Select **Create**, open a new chat and repeat the question. Grade citations, not response length. The following connectors are optional.

**GitHub:** With instructor consent, open **Builder → Code Access → Add repository → GitHub**. Follow the [connection guide](https://learn.microsoft.com/azure/sre-agent/github-connector) for read-only access to the approved sample repository. After sync, ask how `scripts/break-the-lab.ps1` changes the demo frontend. Compare with the [pinned script](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/scripts/break-the-lab.ps1). If the deployed revision is unknown, say so. Draft a correction and test, not a live change.

**Microsoft Learn:** If permitted, open **Builder → Connectors** and add an [MCP connector](https://learn.microsoft.com/azure/sre-agent/mcp-connectors). MCP lets the agent use external tools. Enter `https://learn.microsoft.com/api/mcp`. Under **Select tools**, keep only documentation lookup, then **Done**. In **New chat**, ask for the distinction between a response plan and an approval. Check the citation and tool result. If unavailable, skip this extension.

## 3. Live incident, guardrails and escalation

1. In the isolated agent, match a real lab alert's severity and title in a Review response plan. Compare the preview against the intended resource. Keep human routing independent. Verify a harmless proposal can be declined; verify the resource is unchanged. Test a policy using a benign lab tag proposal, not production actions.
2. The designated operator records UTC time and runs **Break Lab** once. This disrupts lab VMs, the AKS frontend and synthetic traffic. Observe the alert and thread. If no thread opens, inspect alert state, filter, cooldown, connector and scope. Do not repeatedly inject. Open a manual thread if necessary and identify it as manual.
3. Ask: *Quantify impact per component. Cite two independent signals, report the timeline and any missing data, and propose the smallest reversible response. Change nothing.* Do not accept a single explanation just because alerts arrived together.
4. The operator runs **Restore Lab** even if investigation fails. Check VM state, frontend, error rate and fresh requests against baseline. Restore Lab does not undo arbitrary changes. If still degraded, escalate to the instructor. Complete the [agent-assisted incident handoff](WORKSHOP.md#5-verify-recovery-and-audit-the-thread).
5. **Optional:** In SRE Agent → **Automation → Create → Scheduled task**, name it `lab-health`, choose **Review** and enter *Report the lab resource group's current health. Make no changes.* Check the time zone and schedule before saving. Select the task name to review its execution history. Disable it after one run and confirm it is off.

## 4. Production decision and cleanup

In SRE Agent → **Operations hub → [Incident Analytics](https://learn.microsoft.com/azure/sre-agent/track-incident-value)**, filter by response plan and interval. Record sample size, escalations, median mitigation time and reviewer quality if available. In **Build + setup → Monitor → Agent consumption**, find the investigation thread. Record its active Azure Agent Units (AAU) separately from fixed cost. No matching thread means unknown usage, not zero. A single run is not an ROI claim.

Review one SRE Agent instruction change against the recorded incident in a new thread. Compare evidence, escalation and the proposed action before and after the change. Keep the previous version if the new instructions lead to unsupported actions. Name the human fallback if the agent or its budget is unavailable.

1. **Owner only:** Under **Incidents → Triggers & response plans**, disable the workshop plans. Under **Automation**, verify test tasks and triggers are off. Remove only temporary integrations, skills and permissions created for this session.
2. In Azure → **Resource groups → lab group → Overview**, review every resource. Have the administrator review the lab identity's **Monitoring Contributor** grant under **Subscriptions → lab subscription → Access control (IAM) → Role assignments**. Group deletion does not remove subscription-level assignments.
3. If keeping the environment, document its billing owner and expiry. Otherwise, only after verifying the entire group is disposable, return to the sample folder in the original PowerShell session. For the portal route run `.\scripts\teardown.ps1 -ResourceGroup $group`; for the local route run `.\scripts\teardown.ps1 -ResourceGroup $c.resourceGroup`. Confirm the exact group at the prompt. Do not opt into deleting shared Network Watcher resources.
4. Refresh **Resource groups** and confirm removal. Check **Cost Management → Cost analysis** for residual charges after billing data refreshes.
