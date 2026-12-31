[![Azure SRE Agent hands-on workshop](docs/azure-sre-agent-workshop.svg)](https://hendriktilleman.github.io/azure-sre-agent-workshop/)

# Azure SRE Agent workshop

A self-paced, hands-on L300 course on investigating, safely repairing and verifying Azure incidents with Azure SRE Agent.

## [Start the course →](https://hendriktilleman.github.io/azure-sre-agent-workshop/)

**The web course is the place to begin.** It contains the lessons, step-by-step exercises, prerequisites and lab costs. This repository holds the lab code behind it.

| Topic | What you do |
|---|---|
| [Foundations](https://hendriktilleman.github.io/azure-sre-agent-workshop/#brief) | Learn SRE fundamentals. No Azure needed. |
| [Application reliability](https://hendriktilleman.github.io/azure-sre-agent-workshop/#access) | Investigate and repair a failing checkout. |
| [End-to-end reliability](https://hendriktilleman.github.io/azure-sre-agent-workshop/#dispatch) | Trace orders that never ship. |
| [Infrastructure reliability](https://hendriktilleman.github.io/azure-sre-agent-workshop/#infra) | Investigate across several Azure services. |
| [Operational improvement](https://hendriktilleman.github.io/azure-sre-agent-workshop/#trace) | Audit the agent's work and improve it. |

## Deploy the lab

Read [what you need](https://hendriktilleman.github.io/azure-sre-agent-workshop/#access) and [what it costs](https://hendriktilleman.github.io/azure-sre-agent-workshop/#lab-costs) first. Then follow the course, which tells you when to deploy.

**Parcel & Pine** (checkout application)

[![Deploy Parcel and Pine to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2Fwebapp.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2FcreateUiDefinition.json)

For the end-to-end exercise, select **Add Parcel & Pine fulfilment** in the wizard.

**Azure Observability Lab** (infrastructure), built by the [Azure Observability Lab team](https://github.com/Azure-Samples/azure-monitor-lab)

[![Deploy the Azure Observability Lab to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2Fmain.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure-Samples%2Fazure-monitor-lab%2F6be48cb3f7e4a49aee65cb08318b02abdc83a7a6%2Finfra%2FcreateUiDefinition.json)

Enable **SRE Agent stage**, then complete the [Cloud Shell finishing step](AZURE.md#deploy-in-the-azure-portal).

<details>
<summary>Deploy Parcel & Pine with PowerShell and an existing agent</summary>

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
cd azure-sre-agent-workshop
.\lite\deploy.ps1 -Lab webapp
```

Add `-EnableFulfilment` for the end-to-end exercise. To reuse a resource group, add `-ResourceGroup <name> -ReuseResourceGroup`.

</details>

## Find your way around

- **Deployment outputs:** Azure portal → your resource group → **Deployments** → the parent deployment → **Outputs**.
- **Incident setup:** [SRE Agent](https://sre.azure.com/) → **Incidents** → connect Azure Monitor and keep the response plan in **Review** mode.
- **Before you break anything:** install the [repair skill](lite/REVIEW.md#before-the-incident).

## Companion files

| File | Use it for |
|---|---|
| [Checkout lab notes](lite/webapp/README.md) | Running and breaking the app |
| [Fulfilment notes](lite/README.md) | Missing orders and recovery |
| [Repair review](lite/REVIEW.md) | Approving a change |
| [Azure lab guide](AZURE.md) | Preparing the infrastructure lab |
| [Investigation exercises](WORKSHOP.md) | Multi-resource scenarios |
| [Troubleshooting](TROUBLESHOOTING.md) | Stuck investigations |

## Clean up

Azure resources cost money while they exist. When you finish, follow [cleanup in the course](https://hendriktilleman.github.io/azure-sre-agent-workshop/#cleanup).
