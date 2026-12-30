<h1 align="center">
  <img src="docs/azure-sre-agent-workshop.svg" width="100%" alt="Azure SRE Agent Workshop | From alert to verified recovery">
</h1>

<p align="center">
  <a href="lite/README.md"><strong>Start Lite</strong></a> &nbsp; · &nbsp;
  <a href="lite/vm/README.md"><strong>VM deep dive</strong></a> &nbsp; · &nbsp;
  <a href="WORKSHOP.md"><strong>Full workshop</strong></a> &nbsp; · &nbsp;
  <a href="https://sre.azure.com/">Open SRE Agent</a>
</p>

**A deployment succeeds, but orders stop processing.** Ask Azure SRE Agent to investigate a real Azure workload, check the evidence behind its diagnosis and verify recovery after a controlled rollback.

> [!IMPORTANT]
> **All paths use a live Azure SRE Agent.** For Lite, reuse a lab agent or [create one](https://learn.microsoft.com/azure/sre-agent/create-and-set-up). Only the full workshop requires [Azure Monitor Lab](https://github.com/Azure-Samples/azure-monitor-lab) with its SRE Agent stage. Azure charges apply.

## Start here

Choose one exercise. The two Lite labs are independent and do not require the full sample, AKS or a Control Center.

| Lab | What you deploy alongside SRE Agent | What you demonstrate |
|---|---|---|
| **[Lite: start here](lite/README.md)** | One Consumption Logic App and one metric alert | Deployment correlation, root cause, rollback and optional automatic incident routing |
| **[Lite: VM deep dive](lite/vm/README.md)** | One Ubuntu VM with its disk and network | Why the service can be active while work stalls. Correlate platform metrics with operator-provided guest evidence. |
| **[Full workshop](WORKSHOP.md)** | Azure Monitor Lab with the SRE Agent stage | Multi-resource investigation, custom agents, response plans and optional Observability Agent comparison |

For Lite, clone the workshop and follow **only** the selected lab guide. Do not run `prepare-azure.ps1`.

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
cd azure-sre-agent-workshop
```

**Full workshop only:** the remaining setup, agenda and Control Center instructions apply to Azure Monitor Lab.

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

The response plan selects the investigating agent. **You review the proposal.** The designated lab operator restores the environment, and the group checks the original signals for recovery.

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

**Instructors only.** In PowerShell 7, prepare the workshop files:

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
