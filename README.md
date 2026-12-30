# Azure SRE Agent Workshop

An Azure Monitor alert fires. Which response plan picks it up? What evidence does Azure SRE Agent collect before you say anything? Would you approve its proposed fix?

Follow a live investigation in [Azure SRE Agent](https://sre.azure.com/), from the first alert through recovery. You'll configure the agent, challenge its diagnosis and audit what it actually did.

> [!IMPORTANT]
> **All hands-on exercises require the official [Azure Monitor Lab](https://github.com/Azure-Samples/azure-monitor-lab) with the Azure SRE Agent stage deployed.** The core lab alone is not enough. Azure Copilot Observability Agent is optional.

**[Start the workshop](WORKSHOP.md)** · **[Deploy the lab](AZURE.md#0-instructor-preflight)** · **[Instructor guide](FACILITATOR.md)**

## Prerequisites

**Joining a class?** Ask for the lab resource group, SRE Agent name, Control Center URL and Log Analytics workspace. [Check access](AZURE.md#ready-for-the-workshop) before starting. Do not deploy a second environment.

**Hosting the workshop?** The official sample is also called Azure Observability Lab. Use its one-shot Bicep deployment.

| Component | What to deploy |
|---|---|
| Required: Azure Monitor Lab | Core VMs, AKS, web app, test traffic, Azure Monitor alerts, Application Insights, Log Analytics and Lab Control Center |
| Required: Azure SRE Agent | Set `enableStageSreAgent` to `true`. The sample deploys the agent in Sweden Central with identities, role assignments and monitoring connectors. |
| Optional: Azure Copilot Observability Agent | Leave `enableStageObservabilityAgent` off unless you want the [trace comparison](WORKSHOP.md#optional-compare-with-azure-copilot-observability-agent). No other extensions are required. |

<details>
<summary><strong>Instructor setup: tools, permissions and preparation</strong></summary>

Use Git, PowerShell 7+, Azure CLI 2.60+, Bicep CLI, `kubectl`, .NET 8 SDK, `npm` and `tar`. Use an isolated subscription with an approved budget. The operator needs resource deployment and role assignment permissions, plus Microsoft Entra permissions for the Control Center. The connector receives subscription-level Monitoring Contributor.

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
cd azure-sre-agent-workshop
.\prepare-azure.ps1
```

This downloads the [pinned official sample](https://github.com/Azure-Samples/azure-monitor-lab/tree/6be48cb3f7e4a49aee65cb08318b02abdc83a7a6) and enables the SRE Agent stage in the local configuration. **Nothing is deployed yet.** Follow [configuration, deployment and verification](AZURE.md#configure-the-lab) before class. Azure charges apply once deployed.

</details>

## Work with Azure SRE Agent

```mermaid
flowchart LR
    M["Azure Monitor"] -->|Alert| P["Response plan in Review mode"]
    P --> A["Azure SRE Agent"]
    M -->|Logs and metrics| A
    A -->|Evidence and proposal| H["On-call engineer"]
    H -->|Verify recovery| M
```

| Live exercise | What you'll demonstrate |
|---|---|
| [01 / Establish a baseline](WORKSHOP.md#1-establish-a-baseline) | Check the agent's access and independently verify one measurement. |
| [02 / Run a deep investigation](WORKSHOP.md#2-run-a-deep-investigation) | Trace a VM CPU spike to an operation and distinguish load from user impact. |
| [03 / Configure incident response](WORKSHOP.md#3-configure-incident-response) | Give a custom agent instructions and route a matching alert to it. |
| [04 / Review an incident](WORKSHOP.md#4-review-an-incident) | Inspect the automatic investigation and decide whether the proposed action is justified. |
| [05 / Verify recovery](WORKSHOP.md#5-verify-recovery-and-audit-the-thread) | Check the original signals and distinguish proposed actions from executed ones. |

After the session, [disable the workshop automation and clean up](AZURE.md#4-production-decision-and-cleanup). Stopping compute alone does not stop all charges.
