<h1 align="center">
  <img src="docs/azure-sre-agent-workshop.svg" width="100%" alt="Azure SRE Agent Workshop | From alert to verified recovery">
</h1>

<p align="center">
  <a href="lite/README.md"><strong>Logic App</strong></a> &nbsp; · &nbsp;
  <a href="lite/webapp/README.md"><strong>Web App deep dive</strong></a> &nbsp; · &nbsp;
  <a href="WORKSHOP.md"><strong>Full workshop</strong></a> &nbsp; · &nbsp;
  <a href="https://sre.azure.com/">Open SRE Agent</a>
</p>

**A deployment succeeds, but orders stop processing.** In both Lite labs, Azure SRE Agent investigates and proposes one repair. You review the exact action in the portal. After approval, the agent executes it and checks whether orders are moving again.

> [!IMPORTANT]
> **All paths use a live Azure SRE Agent.** Either Lite lab can go first. Both can share one dedicated lab resource group and one agent. Only the full workshop requires [Azure Monitor Lab](https://github.com/Azure-Samples/azure-monitor-lab).

## Start here

**Joining a class?** Click a **lab name** below. If your instructor already deployed the lab, do not click **Deploy to Azure**. Ask for the subscription, resource group (the container for the lab resources), agent name and who will operate the lab. In a shared class only one operator changes settings or generates test traffic.

**Running your own lab?** Choose one row. The Lite labs are independent and use a browser. The **Deploy to Azure** button opens a form; **Create** starts a billable deployment. Use a dedicated lab subscription, never production.

| Lab | Resources and investigation | Launch |
|---|---|---|
| **[Lite: Logic App](lite/README.md)** | Follow one order through a scheduled workflow and find the step that failed. | [![Deploy Logic App to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Forders.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2FcreateUiDefinition.json) |
| **[Lite: Web App deep dive](lite/webapp/README.md)** | The store is healthy, but express checkout returns HTTP 504. Investigate the live app, logs and alert. | [![Deploy Web App to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2Fwebapp.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2FcreateUiDefinition.json) |
| **[Full workshop](WORKSHOP.md)** | Azure Monitor Lab, custom agents and response plans. Select **Enable SRE Agent stage** in the wizard. | [![Deploy full workshop to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2Fmain.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2FcreateUiDefinition.json) |

### Find your way around

Keep the guide open. Open the following destinations in separate tabs using the same work or school account. **A → B** means select **A**, then **B**. Replace anything in `<angle brackets>` with your own value, without the brackets.

| Where | What to do there |
|---|---|
| [Azure portal](https://portal.azure.com/) | In the top search bar, enter **Resource groups**, select that service, then your lab group. On **Overview**, use the **Type** column to distinguish the app from its hosting plan, logs and alert rule. |
| Azure Monitor | In the same portal, search **Monitor**. **Metrics** charts numbers over time, **Logs** shows individual events and **Alerts** shows when a rule actually fired. The **Activity log** on a resource records Azure changes, not individual customer requests. |
| [Azure SRE Agent](https://sre.azure.com/) | Select your lab agent. **New chat** starts a manual conversation. **Incidents** is where you find investigations started by an alert. |
| Parcel & Pine (Web App only) | On the Azure **App Service → Overview**, select **Browse**. Click the checkout buttons here, not in Azure Monitor. |

**Find your deployment values:** In your resource group, select **Deployments** (or its link on **Overview**). Open the successful deployment for your lab, then **Outputs**. Choose the parent deployment showing `workflowId` or `webAppId`, not the nested `sre-lite-agent` deployment. Copy the **Value** beside the output name. A resource ID is the full path starting with `/subscriptions/`, not a browser URL. You can also open the resource → **Properties → Resource ID**.

**L200:** follow the numbered steps, confirm a healthy baseline and verify recovery. **L300:** also test automatic incident routing, challenge the agent's diagnosis and audit the approved change. A manual investigation is fine when routing is unavailable; record which path you used.

### Human-reviewed remediation

Before introducing a fault, follow the [approval setup](lite/REVIEW.md) once per agent. Both labs use Azure's native **Review** mode and the approver's temporary authorization, not permanent workload write roles. Deployment alone does not install the skill.

| Lab | Action to review | Evidence of recovery |
|---|---|---|
| [Logic App](lite/README.md#4-restore-and-verify) | Restore one input to integer `3` without weakening validation | Two new successful runs |
| [Web App](lite/webapp/README.md#4-restore-and-verify) | Restore the checkout timeout on one App Service | Both delivery methods succeed in a fresh batch |

**Web App incident history:** [Compare the investigation before and after adding a past incident](lite/webapp/README.md#has-this-happened-before). Upload a simulated ServiceNow record, check what the agent retrieved and test the previous fix against live evidence before approval.

### Share one group across both Lite labs

1. **First lab:** on **Basics**, select the lab subscription, then **Resource group → Create new**. Enter a name such as `rg-sre-workshop` and select **OK**. Choose the workload region. Leave **Create a billable Azure SRE Agent** selected unless you already have one. Decide on [alert routing](#before-generating-alerts) before selecting **Next**.
2. **Second lab, now or later:** open the other button and select the same subscription and **existing** group. The wizard skips creating another agent and its role assignments. It still creates the new workload's monitoring resources. Check for conflicting names in **Lab settings**.
3. **Use the first agent:** open the original agent link and ask it to list both workloads. The first wizard's read permissions cover new resources in the group. If you supplied your own agent, verify its scope. Selecting an existing group does not discover or configure an agent.

The Web App deploys a public demo storefront on a billable Linux Basic B1 plan, a dedicated log workspace and an HTTP 5xx alert. No SSH keys or local build are needed. Review costs before choosing **Review + create → Create**. Keep the shared group and agent until both labs are finished.

With **Create a billable Azure SRE Agent** selected, the same deployment adds a Review-mode agent, managed identities, Application Insights, Log Analytics and their connectors in Sweden Central. The identities get read roles on this lab group and the deployer gets SRE Agent Administrator on the agent. You need permission to assign roles. Open the `agentPortal` deployment output. If you reuse an agent, verify its read access to the group.

### Before generating alerts

**An alert rule alone does not start an SRE Agent investigation.** For a new agent, the Lite wizards offer **Connect Azure Monitor and grant Monitoring Contributor on this subscription**. This is off by default because the agent's system identity gets monitoring write access across the subscription. Only select it with administrator approval in a dedicated lab subscription. You need subscription deployment and role assignment permissions.

**One portal step remains:** open **SRE Agent → Incidents → Triggers & response plans**. Verify **Azure Monitor connected** and create a matching **Review** plan before introducing the fault. Follow the [Web App setup](lite/webapp/README.md#connect-azure-monitor-before-triggering-the-incident) or [Logic App setup](lite/README.md#connect-azure-monitor-before-triggering-the-incident). Existing agents are not modified: connect once and add a plan per alert rule. If subscription access is unavailable, use a manual chat instead.

<details>
<summary>Alternative for operators: deploy Lite from PowerShell instead of the portal</summary>

Use only one deployment method. Open PowerShell 7 with Git and Azure CLI installed, then run:

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
cd azure-sre-agent-workshop
```

From the repository root, run `.\lite\deploy.ps1 -Lab orders` or `.\lite\deploy.ps1 -Lab webapp`. This path uses an existing agent. Check the subscription and proposed resources before typing `DEPLOY`.

To add the other workload to an existing group, use `.\lite\deploy.ps1 -Lab webapp -ResourceGroup rg-sre-workshop -ReuseResourceGroup` (or `-Lab orders`). Substitute your group name. The launcher checks for conflicting resource names and leaves group permissions unchanged.

**Resource names are prefilled.** Keep the Lite template defaults or edit individual names before deploying. The full workshop uses the official wizard's **Name prefix** (`amlab` by default) rather than individual overrides. Participants select their subscription, region and resource group in Azure. The local launcher suggests a unique group unless you pass `-ResourceGroup`.

Optional name overrides: omitted names keep their defaults. The Web App adds a resource-group-specific suffix to `appName` for DNS uniqueness.

```powershell
.\lite\deploy.ps1 -Lab orders -ResourceGroup rg-orders-demo -ResourceNames @{workflowName='demo-orders'; alertName='demo-failures'}
.\lite\deploy.ps1 -Lab webapp -ResourceNames @{appName='demo-checkout'; planName='demo-plan'}
```

</details>

## Full workshop only

If you chose Lite, continue in the [Logic App](lite/README.md) or [Web App](lite/webapp/README.md) guide. The rest of this page is for the full Azure Monitor Lab. Instructors should check [prerequisites and portal steps](AZURE.md#deploy-in-the-azure-portal) before launching and complete the Cloud Shell configuration after the wizard.

| Your situation | First step |
|---|---|
| **I'm joining a class** | [Check access](AZURE.md#ready-for-the-workshop), then [capture a baseline](WORKSHOP.md#1-establish-a-baseline). No deployment needed. |
| **I'm setting up a lab** | [Check prerequisites](#prerequisites) and [prepare the official sample](#deploy-the-lab). |
| **I already run Azure Monitor Lab** | [Check the SRE Agent stage](AZURE.md#configure-the-lab) before deploying anything else. |
| **I'm leading a session** | [Prepare the live investigation](FACILITATOR.md). Assign one operator to disrupt and restore the lab. |

## Workshop agenda

Allow **about two hours** for the five core exercises, excluding deployment. Times are suggested timeboxes, not deadlines for restoring the lab.

| Exercise | Time | What you'll bring to the debrief |
|---|---:|---|
| [01 / Establish a baseline](WORKSHOP.md#1-establish-a-baseline) | 15 min | One agent-reported metric you verified in Azure Monitor |
| [02 / Run a deep investigation](WORKSHOP.md#2-run-a-deep-investigation) | 25 min | The event behind the CPU spike and evidence for or against user impact |
| [03 / Configure incident response](WORKSHOP.md#3-configure-incident-response) | 25 min | A custom agent and a matching response plan in **Review** mode |
| [04 / Review an incident](WORKSHOP.md#4-review-an-incident) | 35 min | A decision on the proposed mitigation, with supporting evidence and a rollback |
| [05 / Verify recovery](WORKSHOP.md#5-verify-recovery-and-audit-the-thread) | 20 min | An incident handoff that separates the agent's proposals from actions actually taken |

**Optional · 15 min:** [Compare with Azure Copilot Observability Agent](WORKSHOP.md#optional-compare-with-azure-copilot-observability-agent). Use the same incident window to see whether a failed dependency trace changes SRE Agent's diagnosis. No second disruption is needed.

<details>
<summary><strong>Try the first prompt in your deployed lab</strong></summary>

Open a new thread in [Azure SRE Agent](https://sre.azure.com/). Replace `<lab-rg>` with the assigned resource group.

```text
Inspect only <lab-rg> for the last 15 complete minutes.
Report web request volume, failure rate, p95 latency, VM availability and AKS health.
Show the UTC interval and source for each value. Flag inaccessible data separately.
Do not change anything.
```

Pick one number and reproduce it using the same resource, time range and aggregation. If the agent reports no failures, first confirm there were requests to measure.

</details>

## Work with Azure SRE Agent

In the **full Monitor Lab** exercise, the response plan selects the investigating agent. The operator uses **Restore Lab** for the multi-resource incident. The [Lite exercises](#human-reviewed-remediation) use agent-executed repairs instead.

```mermaid
flowchart LR
    M["Azure Monitor"] -->|Alert| P["Response plan in Review mode"]
    P --> A["Azure SRE Agent"]
    M -->|Logs and metrics| A
    A -->|Evidence and proposal| H["On-call engineer"]
    H -->|Verify recovery| M
```

<details>
<summary><strong>What if the alert fires but no investigation opens?</strong></summary>

Check the alert title and severity against the enabled plan. Confirm the Azure Monitor subscription and response agent, then look for an existing thread that reopened during cooldown. [Troubleshoot routing](FACILITATOR.md#when-a-thread-does-not-open) rather than triggering another failure. Restore the lab even if the investigation stalls.

</details>

## Prerequisites

**Joining a class?** Ask for the lab resource group, SRE Agent name, Control Center URL and Log Analytics workspace. [Check access](AZURE.md#ready-for-the-workshop) before starting. Do not deploy a second environment.

**Hosting the workshop?** The official sample is also called Azure Observability Lab. Use its one-shot Bicep deployment.

| Component | What to deploy |
|---|---|
| Required: Azure Monitor Lab | Core VMs, AKS, web app, test traffic, Azure Monitor alerts, Application Insights, Log Analytics and Lab Control Center |
| Required: Azure SRE Agent | Set `enableStageSreAgent` to `true`. The sample deploys the agent in Sweden Central with identities, role assignments and monitoring connectors. |
| Optional: Azure Copilot Observability Agent | Leave `enableStageObservabilityAgent` off unless you want the [trace comparison](WORKSHOP.md#optional-compare-with-azure-copilot-observability-agent). No other extensions are required. |

<details>
<summary><strong>Instructor checklist: tools, permissions and billing</strong></summary>

- [ ] Git, PowerShell 7+, Azure CLI 2.60+, Bicep CLI, `kubectl`, .NET 8 SDK, `npm` and `tar`.
- [ ] An isolated subscription with an approved budget, access to Sweden Central and a cleanup owner.
- [ ] Permission to deploy resources and assign roles. The connector receives **Monitoring Contributor at subscription scope**.
- [ ] Microsoft Entra permissions for the Control Center application and service principal. See the [official prerequisites](https://github.com/Azure-Samples/azure-monitor-lab/tree/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6#prerequisites).

</details>

## Deploy the lab

**Instructors only.** If you used the full workshop button, [finish the Cloud Shell steps](AZURE.md#deploy-in-the-azure-portal) instead. For a local deployment, open PowerShell 7 and prepare the workshop files:

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
cd azure-sre-agent-workshop
.\prepare-azure.ps1
```

This downloads the [pinned official sample](https://github.com/Azure-Samples/azure-monitor-lab/tree/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6) and enables the SRE Agent stage in the local configuration. **Nothing is deployed yet.**

1. [Configure the lab](AZURE.md#configure-the-lab) with your tenant, subscription, dedicated resource group and regions.
2. [Deploy the environment](AZURE.md#deploy-a-new-environment). This step creates billable resources.
3. [Verify the deployment](AZURE.md#verify-the-deployment) and [check live telemetry](AZURE.md#ready-for-the-workshop) before handing the lab to participants.

## Cost and cleanup

**Restore Lab** returns the workloads to their expected state. It does not remove resources or stop billing. Disable workshop response plans, tasks and triggers after the session. The lab owner should review [agent billing](https://learn.microsoft.com/azure/sre-agent/pricing-billing) and follow the [cleanup guide](AZURE.md#4-production-decision-and-cleanup).

## Field references

[Trace coverage query](trace-coverage.kql) · [Skills and connectors](AZURE.md#2-knowledge-code-and-connectors) · [Lab Control Center](https://github.com/Azure-Samples/azure-monitor-lab/blob/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6/docs/LAB-CONTROL-CENTER.md) · [Azure SRE Agent documentation](https://learn.microsoft.com/azure/sre-agent/)
