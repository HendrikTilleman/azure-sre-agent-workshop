<p align="center">
  <a href="https://hendriktilleman.github.io/azure-sre-agent-workshop/"><img src="docs/azure-sre-agent-workshop.svg" width="100%" alt="Azure SRE Agent workshop – open the learning path"></a>
</p>

# Azure SRE Agent deep dive

**[Choose a topic](https://hendriktilleman.github.io/azure-sre-agent-workshop/#topics)** · Level 300 · Start with [21 minutes of SRE fundamentals](https://hendriktilleman.github.io/azure-sre-agent-workshop/#brief) without Azure, or follow the [full course](https://hendriktilleman.github.io/azure-sre-agent-workshop/#modules). Session times exclude provisioning.

The store is up, but express orders fail. Configure an agent to investigate the alert, challenge its diagnosis with live evidence, and decide whether to approve a repair. Then verify that customers can check out again.

- **[Build your agent](https://hendriktilleman.github.io/azure-sre-agent-workshop/#access)** — deploy the workload and monitoring, then configure identities, telemetry, a specialist subagent, a response plan and a repair skill.
- **[Use a configured agent](https://hendriktilleman.github.io/azure-sre-agent-workshop/#inspect)** — verify your existing environment before generating traffic. The deployment wizard can create an agent, but it doesn't install the skill or create your response plan.
- **[Already investigated the checkout incident?](https://hendriktilleman.github.io/azure-sre-agent-workshop/#fleet)** Reuse its evidence in modules 8–11. Compare one investigator with a [three-agent handoff](https://hendriktilleman.github.io/azure-sre-agent-workshop/#handoffs), measure accuracy, elapsed time and consumption, and test a [quality hook](https://hendriktilleman.github.io/azure-sre-agent-workshop/#stop-hook). Then lead a [game day](https://hendriktilleman.github.io/azure-sre-agent-workshop/#game-day) without breaking the app again.

Progress is saved in your browser. To use a local copy, open [docs/index.html](docs/index.html) on GitHub, select **Download raw file**, then open it in your browser. The exercises still require Azure.

## Prerequisites

Use a work or school account and an isolated nonproduction subscription. Check [permissions and billing](https://hendriktilleman.github.io/azure-sre-agent-workshop/#access) before creating resources. The Azure Monitor incident connector requires **Monitoring Contributor at subscription scope**. Grant it only with explicit approval. Keep the agent and its response plans in **Review** mode.

Every module lists its prerequisites with setup links, including when opened directly. Colour-coded homepage labels group topics as Foundations, Application reliability, End-to-end reliability, Infrastructure reliability and Operational improvement. Application reliability shares the checkout setup; fulfilment extends it, while Azure Observability Lab has separate setup. Audit can follow any completed live investigation.

Review the [cost breakdown and budget controls](https://hendriktilleman.github.io/azure-sre-agent-workshop/#lab-costs). The small checkout hosting estimate excludes agent, telemetry and optional fulfilment charges; the larger monitoring lab needs its own estimate. Azure budgets alert rather than cap spending. Stopping an app or agent does not eliminate all provisioned-resource charges; clean up disposable resources when finished.

## Deploy the lab

Choose one lab to start. The buttons open Azure portal forms. **Create** starts a billable deployment. If you deployed from the course, don't deploy again.

| Lab | Investigation | Deploy |
|---|---|---|
| [Parcel & Pine](lite/webapp/README.md) | Why does only express checkout fail? Compare request IDs, logs and a [past incident](lite/webapp/knowledge/INC0058312.md). | [![Deploy Web App](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2Fwebapp.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2FcreateUiDefinition.json) |
| [Azure Observability Lab](AZURE.md) | [Correlate VM, AKS and app signals](WORKSHOP.md) in a separate group. Enable the **SRE Agent stage** and [finish setup in Cloud Shell](AZURE.md#deploy-in-the-azure-portal). | [![Deploy Azure Observability Lab](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2Fmain.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2FcreateUiDefinition.json) |

### Find your way around

1. In the [Azure portal](https://portal.azure.com/), open **Resource groups → your lab group → Deployments**. For Parcel & Pine, open the successful parent deployment → **Outputs**. Look for `webAppId`, not the nested `sre-lite-agent` deployment.
2. In [SRE Agent](https://sre.azure.com/), select your agent. Open **Incidents → Triggers & response plans**. Check **Azure Monitor connected** and that the matching plan is **On** and in **Review**. Connecting logs alone doesn't route alerts.
3. For checkout, [install the repair skill](lite/REVIEW.md#before-the-incident) before introducing the fault. Dispatch recovery is operator-only. For the multi-resource lab, use **Restore Lab** in Control Center instead.

### Optional Parcel & Pine scenario: accepted but not dispatched

Select **Add Parcel & Pine fulfilment** in the storefront wizard for the [43-minute missing orders exercise](https://hendriktilleman.github.io/azure-sre-agent-workshop/#dispatch). This adds billable storage, a disabled Logic App, a failed-run alert and scoped workload data roles. Follow the [activation and recovery guide](lite/README.md). The normal checkout exercise needs none of these extras.

<details>
<summary>PowerShell alternative to the portal</summary>

Use PowerShell 7, Git and Azure CLI. Clone once:

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
Set-Location .\azure-sre-agent-workshop
```

With an **existing agent**, run `.\lite\deploy.ps1 -Lab webapp`. Append `-EnableFulfilment` for the optional scenario. To reuse a dedicated group without an existing store, append `-ResourceGroup <group-name> -ReuseResourceGroup`. Check the subscription, permissions and resource names before confirming.

For the **multi-resource lab**, follow [the separate prerequisites and preparation steps](AZURE.md#prepare-the-official-sample). Do not run both deployment methods.

</details>

## Troubleshooting and cleanup

[Troubleshoot alerts and investigations](TROUBLESHOOTING.md) · [Review a repair](lite/REVIEW.md#at-the-approval-card) · [Clean up Lite resources](lite/REVIEW.md#after-the-lab) · [Remove Azure Observability Lab](AZURE.md#4-production-decision-and-cleanup)

Stopping a Web App doesn't stop plan charges. Restoring the larger lab doesn't delete its resources. Review any temporary subscription-level role assignments separately.
